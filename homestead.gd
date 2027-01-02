extends Node3D

const Loc = preload("res://locales.gd")

const ORIGIN = Vector3(60,0,0)
const DOOR = Vector3(0,0.5,8.25)
const _DECOR = ["직조 러그","화분 한 쌍","청록색 소파"]
static var DECOR:
	get: return Loc.group("homestead.DECOR", _DECOR)

const PRICES = [150,250,450]
const RECIPES = [{0:2,1:1},{2:2,3:1},{0:2,2:1}]
const _GOODS = ["금속 탐지기","보물 탐지기","자석 장갑"]
static var GOODS:
	get: return Loc.group("homestead.GOODS", _GOODS)

const EXPENSE = [1200,900,500,1200,650]
const _BONUS = ["판매가 +10%","채굴 간격 10% 단축","빵 하나 더","체력 강화 +30으로 변경","지상 어디서나 V로 개통한 역 호출"]
static var BONUS:
	get: return Loc.group("homestead.BONUS", _BONUS)

var game
var inside = false
var decor = {}
var made = {}
var tracked = -1
var expanded = {}
var adopted = false
var following = false
var opened = {}
var buried = {}
var page = 0
var room = Node3D.new()
var interior = preload("res://interior.gd").new()
var display = Node3D.new()
var gallery = preload("res://gallery_art.gd").new()
var pet = Node3D.new()
var furniture = []
var age = 0.0
var marker = Vector3.ZERO
var marker_cell = Vector3i.ZERO
var radar = ""
var scan_left = 0.0

func setup(owner):
	game = owner
	add_child(room)
	room.position = ORIGIN
	room.add_child(display)
	room.add_child(gallery)
	gallery.setup(game)
	build()
	game.refinery.art.build(game)
	add_child(pet)
	make_mole()
	for i in expanded: extend_shop(i)
	for i in 12:
		if opened.has(i) or buried.values().has(i): continue
		var rng = RandomNumberGenerator.new()
		rng.seed = game.deposits.world_seed ^ (7700+i)
		var x = rng.randi_range(2,4)*(-1 if rng.randf()<0.5 else 1)
		var cell = Vector3i(x,-rng.randi_range(9,14)-16*i,rng.randi_range(3,5))
		if not game.layout.data.is_empty():
			cell = Vector3i(rng.randi_range(-5,5),-rng.randi_range(37,60)-35*i,rng.randi_range(-5,5))
		var target = intact_cell(cell)
		if target!=null: buried[target] = i
	room.visible = inside
	refresh_gallery()
	place_pet(0)
	game.box(self,Vector3(0,3.06,7.57),Vector3(2.65,0.58,0.16),"1f5054").material_override = game.WOOD
	placard(self,"전시실  ·  공방",Vector3(0,3.06,7.47),0.006,PI)

func intact_cell(cell):
	if available(cell): return cell
	for delta in range(0,game.terrain.LIMIT):
		for direction in [-1,1]:
			var y = cell.y+direction*delta
			if y>=0 or y < -game.terrain.LIMIT: continue
			for z in range(5,-7,-1):
				for x in range(-6,7):
					var p = Vector3i(x,y,z)
					if available(p): return p
	return null

func available(cell):
	return not game.hollows.seams.has(cell) and not game.trail.seams.has(cell) and not game.risk.seams.has(cell) and not game.workshop.veins.has(cell) and game.terrain.solid(cell) and not buried.has(cell) and not game.terrain.protected_cells.has(cell)

func state():
	return {"tracked":tracked,"inside":inside,"decor":decor,"made":made,"expanded":expanded,"adopted":adopted,
		"following":following,"opened":opened,"page":page,"buried":buried}

func restore(data):
	for key in data:
		if key in state(): set(key,data[key])

func placard(parent,text,pos,scale_value=0.005,angle=0.0):
	var label = Label3D.new()
	if parent!=display:
		Loc.sign_text(label,text)
	else:
		label.text = game.keys.text(text)
	if text.contains(" G "):
		label.add_to_group("binding_sign")
		label.set_meta("original",text)
	label.font_size = 48
	label.pixel_size = scale_value
	label.outline_size = 10
	label.modulate = Color("fff2c8")
	parent.add_child(label)
	label.position = pos
	label.rotation.y = angle

func box(pos,dimensions,color,fixed=false):
	var node = game.box(room,pos,dimensions,color,fixed)
	match color:
		"22505a","e5b881":
			node.material_override = interior.surface(game,"436162" if color=="22505a" else "c2af93",false,true)
		"985939","d99c58":
			node.material_override = interior.surface(game,"ffdfbf",false,false,true)
		"683d2b","794331","814329","753c2a":
			node.material_override = interior.surface(game,"d3b092",true)
		"623929","734532","643821":
			node.material_override = interior.surface(game,"b99b86")
		"e4ad59":
			node.material_override.metallic = 0.7
			node.material_override.roughness = 0.35
	return node

func build():
	box(Vector3(0,-0.14,0),Vector3(14,0.28,12),"985939",true)
	box(Vector3(0,4.6,0),Vector3(14,0.24,12),"623929",true)
	for side in [-1,1]:
		box(Vector3(0,2.25,side*6),Vector3(14,4.5,0.24),"22505a",true)
		box(Vector3(side*7,2.25,0),Vector3(0.25,4.5,12),"e5b881",true)
		for j in range(-3,4):
			if side==1 and j==0: continue
			box(Vector3(j*2.2,2.25,side*5.78),Vector3(0.16,4.5,0.22),"683d2b")
		for z in [-4,0,4]:
			box(Vector3(side*6.8,2.3,z),Vector3(0.25,4.6,0.27),"794331")
			if side==1: box(Vector3(0,4.35,z),Vector3(13.8,0.23,0.25),"734532")
	interior.build(self)
	placard(room,"마당으로",Vector3(0,2,5.59),0.006,PI)
	box(Vector3(0,3.32,-5.55),Vector3(6.7,0.95,0.21),"643821")
	placard(room,"지 하   발 굴   박 물 관",Vector3(0,3.43,-5.36),0.009)
	for i in 6:
		var p = Vector3((i-2.5)*2,0,-4.2)
		box(p+Vector3.UP*0.5,Vector3(1.4,1,1.18),"753c2a",true)
		box(p+Vector3.UP,Vector3(1.5,0.12,1.28),"e4ad59")
		box(p+Vector3.UP*1.12,Vector3(1.35,0.13,1.1),"193340")
	box(Vector3(5.67,0.57,1.05),Vector3(1.8,1.14,3.4),"814329",true)
	box(Vector3(5.67,1.19,1.05),Vector3(1.94,0.13,3.5),"d99c58")
	placard(room,"제작대",Vector3(5.7,2.1,0.9),0.006,-PI/2)
	for i in 3:
		var ore = game.deposits.loot_model(i)
		room.add_child(ore)
		ore.position = Vector3(5.5,1.55,i)
	for i in 3:
		var set_node = Node3D.new()
		room.add_child(set_node)
		furniture.append(set_node)
		set_node.visible = decor.get(i,false)
	game.box(furniture[0],Vector3(0,0.02,0),Vector3(6,0.02,4),"a43637")
	game.box(furniture[0],Vector3(0,0.04,0),Vector3(5.7,0.02,3.7),"f4bd62")
	game.box(furniture[0],Vector3(0,0.06,0),Vector3(5.55,0.02,3.55),"af4034")
	for side in [-1,1]:
		var p = Vector3(-5,0,side*2.7)
		game.box(furniture[1],p+Vector3.UP*0.39,Vector3(0.72,0.78,0.72),"d46c41")
		for j in range(-2,3):
			game.box(furniture[1],p+Vector3(0.2*j,1.19,0),Vector3(0.29,1.13,0.34),"61aa68").rotate_z(-j*0.39)
	game.box(furniture[2],Vector3(-5.6,0.41,0),Vector3(1.5,0.78,3.6),"277d82")
	game.box(furniture[2],Vector3(-6.25,1.02,0),Vector3(0.36,1.1,3.6),"255165")
	for z in [-1,0,1]: game.box(furniture[2],Vector3(-5.5,0.83,z),Vector3(1.23,0.23,0.95),"4da698")

func refresh_gallery():
	gallery.exhibited.clear()
	for child in display.get_children(): child.queue_free()
	var ids = game.discovered.keys()
	ids.sort()
	page = mini(page,maxi(0,ceili(ids.size()/6.0)-1))
	for i in 6:
		var p = Vector3((i-2.5)*2,0,-4.2)
		var index = page*6+i
		gallery.lights[i].emission = Color("61dad1")*0.57 if index<ids.size() else Color.BLACK
		if index>=ids.size():
			placard(display,Loc.t("미발견"),p+Vector3(0,0.55,0.69),0.004)
			continue
		var id = ids[index]
		var serial = game.quality.exhibits.get(id,0)
		var record = game.quality.certificates.get(serial)
		var model
		if record and record.has("gem"): model = preload("res://gem_cut.gd").model(game,record)
		else: model = replica(id) if not record else game.deposits.graded(id,record.grade,game.assay.source(record.tag))
		if record:
			for part in [model]+model.get_children():
				part.visibility_range_end = 0.0
				if not record.has("gem") and part.material_override is ShaderMaterial: part.set_instance_shader_parameter("brushed",1.0)
		display.add_child(model)
		gallery.exhibited.append(model)
		model.position = p+Vector3.UP*1.8
		model.scale *= 1.55
		var caption = game.LOOT[id]
		if record:
			caption += "  ·  "+game.quality.label(record.grade)+"\n%d g   /   %.1f%%"%[record.lot.x,100.0*record.lot.y/record.lot.x]
		if record and record.has("gem"):
			caption = game.LOOT[id]+"  ·  %d g\n"%record.gem.grams+preload("res://gem_cut.gd").name_of(record.gem.style)
		placard(display,caption,p+Vector3(0,0.55,0.69),0.003 if record else 0.004)
	placard(display,Loc.t("도감 복제품   ·   %d종    /    G  다음 전시") % ids.size(),Vector3(0,2.98,-5.32),0.0048)

func replica(id):
	if not id in game.Catalog.CHESTS: return game.deposits.loot_model(id)
	var obj = Node3D.new()
	match id:
		47,48,49:
			var hoop = TorusMesh.new()
			hoop.inner_radius = 0.125
			hoop.outer_radius = 0.18
			game.deposits.detail(obj,hoop,Vector3.ZERO,"ffc94c").rotation.x = PI/2
			Parts.ball(obj,Vector3.UP*0.17,Vector3.ONE*0.14,game.Catalog.COLORS[id])
		39:
			game.box(obj,Vector3.DOWN*0.16,Vector3(0.046,0.32,0.05),"f7c461")
			game.box(obj,Vector3.ZERO,Vector3(0.31,0.05,0.06),"78efff")
			for side in [-1,1]:
				game.box(obj,Vector3(side*0.13,0.15,0),Vector3(0.05,0.31,0.06),"78efff")
		40:
			Parts.ball(obj,Vector3.ZERO,Vector3.ONE*0.34,"ff8129")
			for i in 3:
				var ring = TorusMesh.new()
				ring.inner_radius = 0.21
				ring.outer_radius = 0.245
				game.deposits.detail(obj,ring,Vector3.ZERO,"ffd272").rotation.x = PI*i/3
		6:
			var ring = TorusMesh.new()
			ring.inner_radius = 0.075
			ring.outer_radius = 0.12
			game.deposits.detail(obj,ring,Vector3.UP*0.17,"ffca69").rotation.x = PI/2
			game.box(obj,Vector3.DOWN*0.08,Vector3(0.045,0.36,0.055),"e4a543")
			for y in [-0.15,-0.24]:
				game.box(obj,Vector3(0.05,y,0),Vector3(0.1,0.04,0.055),"ffd47b")
		7:
			var disc = CylinderMesh.new()
			disc.height = 0.09
			disc.top_radius = 0.23
			disc.bottom_radius = 0.23
			game.deposits.detail(obj,disc,Vector3.ZERO,"ffbf56").rotation.x = PI/2
			game.box(obj,Vector3(0,0,0.07),Vector3(0.04,0.39,0.04),"b3393a").rotation.z = -0.45
		26:
			game.box(obj,Vector3.ZERO,Vector3(0.55,0.27,0.06),"ff9a52")
			for j in 6: game.box(obj,Vector3(-0.2+0.048*j,0,0.04),Vector3(0.02,0.15,0.02),"552b34")
		27:
			for j in 10:
				var angle = TAU*j/10
				var p = Vector3(sin(angle)*0.2,0,cos(angle)*0.2)
				game.box(obj,p,Vector3(0.14,0.14,0.055),"e7a543").rotate_y(angle)
				if j%2==0: game.box(obj,p+Vector3.UP*0.1,Vector3(0.07,0.2,0.07),"ffd85b")
		28:
			game.box(obj,Vector3.ZERO,Vector3(0.06,0.52,0.06),"e8d3ac")
			for side in [-1,1]:
				for j in 5:
					game.box(obj,Vector3(0.15*side,0.13-j*0.055,0),Vector3(0.43-j*0.045,0.023,0.035),"fff1cd").rotation.z = side*0.46
	return obj

func enter():
	inside = true
	room.show()
	game.player.position = ORIGIN+Vector3(0,0.1,3.4)
	game.player.rotation.y = 0
	game.camera.rotation.x = -0.05
	game.player.velocity = Vector3.ZERO
	game.stamina = game.maximum
	game.tool.hide()
	refresh_gallery()
	game.message(Loc.t("집에 돌아왔어요   ·   E 관리   G 전시 교체   R 나가기"))
	game.SaveData.write(game)

func leave():
	inside = false
	room.hide()
	game.player.position = Vector3(0,0.6,7.45)
	game.player.velocity = Vector3.ZERO
	game.player.rotation.y = 0
	game.camera.rotation.x = -0.12
	game.tool.show()
	game.recall = 0
	game.message(Loc.t("마당으로 나왔어요"))
	game.SaveData.write(game)

func finish(text):
	game.message(text)
	game.sound.play("sale")
	game.SaveData.write(game)

func furnish(i):
	if not decor.has(i):
		if not game.pay(PRICES[i]): return
		decor[i] = true
	else: decor[i] = not decor[i]
	furniture[i].visible = decor[i]
	finish(DECOR[i]+(Loc.t(" 배치 완료") if decor[i] else Loc.t(" 보관 완료")))

func required(kind):
	return 0 if tracked<0 else RECIPES[tracked].get(kind,0)

func materials(i):
	var parts = []
	for k in RECIPES[i]:
		var need = RECIPES[i][k]
		parts.append("%s %d/%d" % [game.LOOT[k],mini(game.bag.count(k),need),need])
	return "   ·   ".join(parts)

func ready_to_craft(i):
	for k in RECIPES[i]:
		if game.bag.count(k)<RECIPES[i][k]: return false
	return true

func craft(i):
	if made.has(i): return
	if not ready_to_craft(i):
		game.message(Loc.t("가방에 재료가 부족해요"))
		return
	for kind in RECIPES[i]:
		for n in RECIPES[i][kind]: game.quality.take(game.bag,kind)
	made[i] = true
	if tracked==i: tracked = -1
	finish(GOODS[i]+Loc.t(" 제작 완료"))

func expand(i):
	if expanded.has(i) or not game.pay(EXPENSE[i]): return
	expanded[i] = true
	extend_shop(i)
	game.town.art.decorate()
	finish(game.SHOPS[i]+Loc.t(" 확장 완료"))

func extend_shop(i):
	game.village.crowns[i].position.y += 1.3
	game.village.kit.loft(i)

const Parts = preload("res://character.gd")
var body = Node3D.new()
var paws = []
var feet = []
var eyes = []
var digging = 0.0
var dig_target = Vector3.ZERO
var gait = 0.0
var pose = "idle"

func make_mole():
	pet.add_child(body)
	Parts.ball(body,Vector3(0,0.36,0),Vector3(0.65,0.65,0.57),"633c38")
	Parts.ball(body,Vector3(0,0.35,0.21),Vector3(0.43,0.37,0.26),"ffd9aa")
	Parts.ball(body,Vector3(0,0.427,0.34),Vector3(0.16,0.104,0.12),"ef808a")
	Parts.ball(body,Vector3(0,0.636,0),Vector3(0.66,0.27,0.59),"ef9731")
	Parts.ball(body,Vector3(0,0.577,0.025),Vector3(0.73,0.06,0.64),"ffb73f")
	Parts.ball(body,Vector3(0,0.637,0.298),Vector3(0.17,0.17,0.084),"293946")
	var light = Parts.ball(body,Vector3(0,0.637,0.329),Vector3(0.118,0.118,0.07),"fff996")
	light.material_override.emission_enabled = true
	light.material_override.emission = Color("ffe8a5")
	for side in [-1,1]:
		var eye = Parts.ball(body,Vector3(0.132*side,0.474,0.245),Vector3(0.064,0.079,0.052),"140f19")
		eyes.append(eye)
		Parts.ball(eye,Vector3(-0.13,0.17,0.46),Vector3.ONE*0.27,"ffffff")
		Parts.ball(body,Vector3(0.2*side,0.417,0.219),Vector3(0.074,0.034,0.03),"f2876f")
		var paw = Node3D.new()
		body.add_child(paw)
		paws.append(paw)
		paw.position = Vector3(0.262*side,0.312,0.087)
		Parts.ball(paw,Vector3(0,-0.09,0.066),Vector3(0.21,0.19,0.25),"bd6f44")
		for j in range(-1,2):
			Parts.ball(paw,Vector3(j*0.052,-0.134,0.177),Vector3(0.048,0.06,0.14),"fff2dc")
		feet.append(Parts.ball(pet,Vector3(0.14*side,0.067,0),Vector3(0.19,0.134,0.28),"422d30"))

func dig_pose(hit):
	if following and not inside:
		dig_target = hit
		digging = 0.52

func befriend():
	if not adopted:
		if game.discovered.size()<3:
			game.message(Loc.t("도감 3종을 모으면 토리가 합류해요"))
			return
		adopted = true
	following = not following
	place_pet(0)
	finish(Loc.t("토리 동행 · 줍기 거리 +1m") if following else Loc.t("토리가 집에서 쉬고 있어요"))

func place_pet(dt):
	pet.visible = inside or following
	if not pet.visible: return
	age += dt
	var target = ORIGIN+Vector3(-1.65,0.08,0.4)
	if following:
		target = game.player.position + game.player.basis*Vector3(-0.79,0.12,-0.82)
		if game.player.position.y<0: target = game.player.position+game.player.basis*Vector3(-0.47,0.12,-0.54)
	if dt==0 or pet.position.distance_to(target)>4:
		pet.position = target
	else:
		pet.position = pet.position.lerp(target,1.0-exp(-6*dt))
	digging = maxf(0,digging-dt)
	var walking = following and Vector2(game.player.velocity.x,game.player.velocity.z).length()>0.3
	pose = "dig" if digging>0 and following and not inside else ("walk" if walking else "idle")
	var face = game.player.position
	if pose=="walk": face += game.player.velocity
	if pose=="dig": face = dig_target
	var d = face-pet.position
	pet.rotation.y = lerp_angle(pet.rotation.y,atan2(d.x,d.z),minf(1,dt*14) if dt>0 else 1.0)
	gait += dt*(19 if pose=="dig" else 14)
	var stride = sin(gait)
	body.position.y = 0.012*sin(age*3) if pose=="idle" else abs(stride)*0.046
	body.rotation.x = 0.32+0.15*sin(gait*2) if pose=="dig" else 0.0
	body.rotation.z = stride*0.085 if pose=="walk" else sin(age*2)*0.036
	for i in 2:
		var step = stride*(1 if i==0 else -1)
		paws[i].rotation.x = -0.65+step*1.0 if pose=="dig" else (step*0.48 if pose=="walk" else 0.06*sin(age*3))
		feet[i].position.z = step*0.121 if pose=="walk" else 0.0
		feet[i].position.y = 0.067+(maxf(0,step)*0.12 if pose=="walk" else 0.0)
		eyes[i].scale.y = 0.008 if fmod(age,3.6)>3.45 else 0.079

func uncover(cells):
	for cell in cells:
		if not buried.has(cell): continue
		var id = buried[cell]
		buried.erase(cell)
		var rng = RandomNumberGenerator.new()
		rng.seed = game.deposits.world_seed ^ (id+13123)
		var amount = rng.randi_range(180,450)+id*25
		match rng.randi_range(0,2):
			0:
				game.cash += amount
				opened[id] = Loc.t("%d원") % amount
			1:
				game.bread += 3
				game.stamina = game.maximum
				opened[id] = Loc.t("빵 3개와 체력 회복")
			2:
				game.maximum += 5
				game.stamina += 5
				opened[id] = Loc.t("최대 체력 +5")
		var chest = Node3D.new()
		add_child(chest)
		chest.position = Vector3(cell)
		game.box(chest,Vector3.ZERO,Vector3(0.68,0.41,0.43),"9b4e22")
		for side in [-1,1]:
			game.box(chest,Vector3(side*0.23,0,0),Vector3(0.075,0.44,0.46),"ffd557")
		game.deposits.sparkle(Vector3(cell)+Vector3.UP*0.32)
		var tween = chest.create_tween()
		tween.tween_property(chest,"position:y",cell.y+0.35,0.32)
		tween.tween_property(chest,"scale",Vector3.ONE*0.01,0.52)
		tween.tween_callback(chest.queue_free)
		finish(Loc.t("비밀 상자 발견!   ")+opened[id])

func scan():
	if inside: return
	if radar=="광맥": scan_left = 0
	if made.has(1) and (not made.has(0) or radar!="보물"): radar = "보물"
	elif made.has(0) and radar!="금속": radar = "금속"
	else: radar = ""
	if not made.has(0) and not made.has(1):
		game.message(Loc.t("집 제작대에서 탐지기를 만드세요"))
		return
	if radar.is_empty():
		scan_left = 0
		game.message(Loc.t("탐지 종료"))
		return
	var best = 18.0 if radar=="보물" else 9.0
	scan_left = 0
	var targets = buried if radar=="보물" else game.deposits.ores
	for cell in targets:
		if radar=="금속" and (targets[cell] not in [0,1,3,9,10,11,12] or game.deposits.collected.has(cell)): continue
		var pos = game.deposits.location(cell) if radar=="금속" else Vector3(cell)
		var distance = game.player.position.distance_to(pos)
		if distance<best:
			best = distance
			marker_cell = cell
			marker = pos
			scan_left = 10
	if scan_left>0:
		game.sound.play("find")
		game.message(Loc.t(radar)+Loc.t(" 탐지 · 표식을 따라가세요"))
	else: game.message(Loc.t(radar)+Loc.t(" 탐지 범위에 신호가 없어요"))

func step(dt):
	place_pet(dt)
	scan_left = maxf(0,scan_left-dt)
	if scan_left>0:
		var cell = marker_cell
		if radar in ["금속","광맥"]: marker = game.deposits.location(cell)
		if inside or (radar=="보물" and not buried.has(cell)) or (radar in ["금속","광맥"] and game.deposits.collected.has(cell)):
			scan_left = 0
