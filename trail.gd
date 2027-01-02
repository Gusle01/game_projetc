extends Node3D

const Loc = preload("res://locales.gd")

# These bands avoid the main chambers, starter shaft and guaranteed collectibles.
const DEPTHS = [7,80,139,211,311,427]
const GEMS = [5,13,19,35,42,44]
const Offer = preload("res://shop_offer.gd")
var game
var rooms = {}
var opened = {}
var lids = {}
var seams = {}
var treasure = {}
var spent = {}
var current = {}
var last = {}
var roof = preload("res://roof_stability.gd").new()
var warning = 0.0
var target = Vector3.ZERO

func _ready():
	game = get_parent()
	process_mode = Node.PROCESS_MODE_PAUSABLE

func state():
	return {"roof":roof.state(),"rooms":rooms,"opened":opened,"spent":spent,"current":current,"last":last,"warning":warning,"target":target}

# Reinstall the same ore IDs before restoring dropped items and discovery records.
func layout(data):
	roof.restore(data.get("roof",{}))
	opened = data.get("opened",{})
	spent = data.get("spent",{})
	current = data.get("current",{})
	last = data.get("last",{})
	warning = data.get("warning",0.0)
	target = data.get("target",Vector3.ZERO)
	if data.has("rooms"):
		rooms = data.rooms
	else:
		var rng = RandomNumberGenerator.new()
		rng.seed = game.deposits.world_seed ^ 0x2207
		for i in DEPTHS.size():
			var candidates = []
			if not game.layout.data.is_empty():
				candidates = game.layout.candidates(game.layout.TREASURE[i])
			else:
				for side in [-4,4]:
					for z in [-3,0,3]:
						for offset in range(2 if i==0 else 6):
							candidates.append(Vector3i(side,1-DEPTHS[i]-offset,z))
			while not candidates.is_empty():
				var p = candidates.pop_at(rng.randi_range(0,candidates.size()-1))
				if clear(p):
					var golden = i==0 or (i>1 and rng.randf()<0.5)
					rooms[i] = [p,golden]
					break
	for i in rooms:
		var p = rooms[i][0]
		for dx in range(-2,3):
			for dz in range(-2,3):
				for dy in range(-1,4):
					var cell = p+Vector3i(dx,dy,dz)
					game.deposits.ores.erase(cell)
					if dy<0: game.terrain.protected_cells[cell] = true
					else: game.terrain.holes[cell] = true
		for j in 5:
			var cell = p+Vector3i(j-2,1+j%2,-3)
			seams[cell] = i
			game.deposits.ores[cell] = 3 if rooms[i][1] else GEMS[i]

func clear(p):
	# A room carved over the capsule would remove its cell before the player digs.
	if game.layout.data.has("capsule"):
		var delta = game.layout.data.capsule-p
		if absi(delta.x)<=2 and absi(delta.z)<=2 and delta.y>=-1 and delta.y<=3: return false
	for x in range(-2,3):
		for z in range(-3,3):
			for y in range(-1,4):
				var cell = p+Vector3i(x,y,z)
				if game.terrain.holes.has(cell) or game.deposits.collected.has(cell) or game.lodge.buried.has(cell) or game.workshop.veins.has(cell): return false
	return true

func build():
	for i in rooms:
		var room = Node3D.new()
		add_child(room)
		room.position = Vector3(rooms[i][0])+Vector3.DOWN*0.5
		var tint = "ffc147" if rooms[i][1] else "68f5ed"
		lids[i] = game.expedition.make_chest(room,Vector3(0,0.12,-0.85),opened.has(i))
		var coins = Node3D.new()
		room.add_child(coins)
		treasure[i] = coins
		coins.visible = not opened.has(i)
		for j in 9:
			var piece = game.box(coins,Vector3((j%3-1)*0.36,0.79+0.04*(j%2),-1.08+0.23*floori(j/3.0)),Vector3(0.31,0.105,0.18),"ffc345")
			piece.material_override.emission_enabled = true
			piece.material_override.emission = Color("ffb82c")*0.6
		game.box(room,Vector3(0,0.02,-0.85),Vector3(2.35,0.2,1.6),"353246")
		game.box(room,Vector3(0,0.09,-0.85),Vector3(2.18,0.1,1.5),tint)
		for side in [-1,1]:
			game.box(room,Vector3(side*1.77,1.63,-1.4),Vector3(0.29,3.28,0.32),"514051")
			for y in [0.26,2.94]:
				game.box(room,Vector3(side*1.77,y,-1.4),Vector3(0.5,0.34,0.55),tint)
			for j in 4:
				var crystal = game.box(room,Vector3(side*(1.37+j*0.18),0.23,-0.42-j*0.15),Vector3(0.22,0.62+0.22*j,0.26),tint)
				crystal.rotate_z(-side*0.39)
				crystal.material_override.emission_enabled = true
				crystal.material_override.emission = Color(tint)*0.55
		game.box(room,Vector3(0,3.2,-1.4),Vector3(4.26,0.24,0.5),"715143")
		for j in range(-3,4):
			game.box(room,Vector3(j*0.42,3.02-abs(j)*0.06,-1.1),Vector3(0.19,0.19,0.06),tint).rotate_z(PI/4)
		game.expedition.light_at(room.position+Vector3.UP*2.4,tint,2.0)

func nearby():
	for i in rooms:
		if opened.has(i): continue
		var local = game.player.position-Vector3(rooms[i][0])
		if absf(local.x)>=2.25 or absf(local.z)>=2.25 or local.y< -0.7 or local.y>=1.4: continue
		if local.distance_to(Vector3(0,0,-0.85))<2.6: return i
	return -1

func hint():
	if not game.guide.enabled: return ""
	for i in rooms:
		var p = rooms[i][0]
		var delta = game.player.to_local(Vector3(p))
		if absf(delta.y)>3.6: continue
		var name_tag = Loc.t("황금 광맥") if rooms[i][1] else game.LOOT[GEMS[i]]+Loc.t(" 광맥")
		if opened.has(i):
			if delta.length()<3.2:
				for cell in seams:
					if seams[cell]==i and game.terrain.solid(cell):
						return name_tag+Loc.t("   ·   기둥 사이 벽을 채굴하세요")
				return Loc.t("광맥 채굴 완료   ·   바닥의 광물은 F로 줍기")
			continue
		var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(delta.x,-delta.z)/(PI/4)),8)]
		return Loc.t("%s   %s   %.1fm   ·   숨겨진 보물방 %dm") % [arrow,name_tag,delta.length(),1-p.y]
	return ""

func unlock():
	var i = nearby()
	if i<0: return
	var lid = lids[i]
	opened[i] = true
	lid.get_node("Lock").hide()
	var coins = treasure[i]
	if game.tool.reduced:
		lid.rotation.x = -1.9
		coins.hide()
	else:
		lid.create_tween().tween_property(lid,"rotation:x",-1.9,0.34)
		var lift = coins.create_tween()
		lift.tween_property(coins,"position:y",0.74,0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		lift.tween_interval(0.28)
		lift.tween_callback(coins.hide)
		burst(lid.global_position+Vector3.BACK*0.6)
	var amount = 180+120*i
	begin()
	current.coins += amount
	current.chests += 1
	game.cash += amount
	game.travel.stones += 1
	game.sound.play("legend")
	game.message(Loc.t("숨겨진 보물   +%s   ·   귀환석 1개 획득") % game.hud.money(amount))
	game.SaveData.write(game)

func burst(pos):
	for j in 9:
		game.deposits.sparkle(pos+Vector3(sin(j*2.4),cos(j*2.4),0)*0.54)

func begin():
	if current.is_empty():
		current = {"depth":0.0,"count":0,"value":0,"best":-1,"coins":0,"chests":0,"water":0,"rocks":0}
	current.depth = maxf(current.depth,clampf(0.5-game.player.position.y,0,500))

func record(kind,q=0):
	begin()
	current.count += 1
	var amount = game.quality.value(kind,q)
	current.value += amount
	if current.best<0 or amount>game.quality.value(current.best,current.get("grade",0)):
		current.best = kind
		current.grade = q

func finish():
	warning = 0
	if current.is_empty(): return false
	begin()
	last = current
	current = {}
	return true

# Each 20 m band has a seeded three-layer trigger. A spent band never fires again.
func strike(removed):
	for cell in removed:
		if seams.has(cell):
			if not game.tool.reduced: burst(Vector3(cell))
			game.sound.play("rare")
			return
	if roof.remaining>0 or warning>0 or game.player.position.y>=0: return
	for cell in removed:
		var band = floori(-cell.y/20.0)
		if spent.has(band) or (band<1 and not game.layout.data.is_empty()): continue
		var seed_value = absi(hash([game.deposits.world_seed,band]))
		var start = 10+seed_value%7
		var layer = (-cell.y)%20
		if layer<start or layer>start+2: continue
		spent[band] = true
		begin()
		if (band+game.deposits.world_seed)%2==0:
			spring(Vector3(cell))
		else:
			target = game.player.position
			warning = 2.0
			game.sound.play("gravel")
		return

func spring(pos):
	current.water += 1
	var gain = minf(25,game.maximum-game.stamina)
	game.stamina += gain
	game.message(Loc.t("지하수 발견   ·   체력 +%d") % gain if gain>0 else Loc.t("지하수 발견   ·   체력이 가득 찼어요"))
	game.sound.play("find")
	if game.tool.reduced: return
	for j in 12:
		var drop = game.box(self,pos,Vector3(0.07,0.16,0.07),"61ebff")
		drop.material_override.emission_enabled = true
		drop.material_override.emission = Color("2588af")
		var arc = drop.create_tween()
		var peak = pos+Vector3(sin(j)*0.52,0.7+0.25*(j%3),cos(j)*0.52)
		arc.tween_property(drop,"position",peak,0.27).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		arc.tween_property(drop,"position",peak+Vector3.DOWN*2,0.43).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		arc.tween_callback(drop.queue_free)

func exposed():
	return game.player.position.distance_to(target)<1.6

func tick(dt):
	roof.tick(game,dt)
	if game.player.position.y< -0.5: begin()
	elif game.player.position.y>=0 and game.player.is_on_floor() and current.get("depth",0)>1 and finish():
		game.SaveData.write(game)
	if warning<=0: return
	warning = maxf(0,warning-dt)
	if warning>0: return
	begin()
	current.rocks += 1
	var top = target+Vector3.UP*2.0
	game.blasting.collapse([top,top+Vector3.LEFT*0.4,top+Vector3.RIGHT*0.4])
	if exposed():
		var damage = 3 if game.risk.gear.has(0) else 12
		if game.building.nearby(6,4): damage = ceili(damage*0.5)
		game.stamina = maxf(0,game.stamina-damage)
		if game.stamina<=0 and game.travel.underground():
			game.travel.rescue()
			return
		game.message(Loc.t("낙석에 맞았어요   ·   체력 −%d") % damage)
	else: game.message(Loc.t("낙석을 피했어요!"))

func report(m):
	var active = not current.is_empty()
	var run = current if active else last
	m.title.text = Loc.t("탐험 중간 기록") if active else Loc.t("귀환 정산")
	if run.is_empty():
		m.balance.text = Loc.t("아직 탐험 기록이 없어요")
		m.info.text = Loc.t("지하에서 R 귀환석 또는 V 승강기를 이용하세요")
		return
	m.balance.text = Loc.t("최대 깊이  %.1fm     ·     획득  %d개     ·     숨은 상자  %d개") % [run.depth,run.count,run.chests]
	var best = game.LOOT[run.best] if run.best>=0 else Loc.t("없음")
	if run.get("grade",0)>0: best = game.quality.label(run.grade)+" "+best
	var rows = [
		[Loc.t("가장 값진 발견   ·   ")+best,Loc.t("광물과 동굴 보상 합계   ·   판매 전 기본가"),game.hud.money(run.value),Loc.t("획득 가치")],
		[Loc.t("보물방 보너스"),Loc.t("낙석 %d회    ·    지하수 %d회") % [run.rocks,run.water],game.hud.money(run.coins),Loc.t("이미 지급됨")],
		[Loc.t("현재 가방   %d / %d") % [game.bag.size(),game.capacity],Loc.t("보관 %d개와 운송 창고 제외") % game.reserved_count(),game.hud.money(game.net_sale()),Loc.t("매입소 판매 예상액")]
	]
	if run.get("survey",0)>0:
		rows.insert(2,[Loc.t("위험 지역 조사"),Loc.t("누적 조사 %d / %d") % [game.risk.paid.size(),game.risk.rooms.size()],game.hud.money(run.survey),Loc.t("이미 지급됨")])
	for row in rows:
		var b = Button.new()
		m.options.add_child(b)
		b.add_theme_stylebox_override("disabled",m.style("243e49"))
		b.disabled = true
		Offer.new().summary(b,game,row[0],row[1],row[2],row[3])
	m.info.text = Loc.t("숨은 보물방 누적 %d / %d   ·   Y로 다시 보기   ·   자동 판매 없음") % [opened.size(),rooms.size()]
	if game.nearby()==0 and not game.lodge.inside:
		m.choice(Loc.t("매입소에서 판매 목록 보기   →"),m.show_page.bind(0))
