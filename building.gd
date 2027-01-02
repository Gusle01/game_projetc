extends Node3D

const Loc = preload("res://locales.gd")

var services = preload("res://mine_services.gd").new()
const _NAMES = ["횃불","전등","나무 발판","보관함","표지판","간이 기지","지지대","폐목재","발전기","배수 펌프","흡입 배관","환기팬","작업등"]
static var NAMES:
	get: return Loc.group("building.NAMES", _NAMES)

const _DESC = ["따뜻한 불빛 · 5m","넓은 조명 · 9m","벽에 붙여 통로 연결","발굴품 20개 보관","메모 작성 · 지도에 표시","주변 3m에서 체력 회복","4m 이내 천장 보강 · 낙석 피해 절반","","4 kW 공급 · 반경 8m","2 kW · 배관 연결 시 배수","4m 간격 연결 · 반경 3m 흡입","1 kW · 6m 내 먼지와 포자 감소","1 kW · 13m 작업 조명"]
static var DESC:
	get: return Loc.group("building.DESC", _DESC)

const WOOD = [1,0,2,5,1,10,3,0,2,1,0,1,1]
const NEED = [{8:1},{0:3,2:1},{},{9:2},{},{9:5},{9:1},{},{0:3,9:2},{9:2},{0:1},{0:2,9:1},{0:2,2:1}]
const SIZE = [Vector3(0.32,1.5,0.32),Vector3(0.58,1.7,0.58),Vector3(1.8,0.17,1.8),Vector3(1.1,0.82,0.8),Vector3(1.57,1.6,0.2),Vector3(1.8,1.5,1.8),Vector3(1.92,2.46,0.3),Vector3(1.3,0.81,0.7),Vector3(1.2,0.95,0.82),Vector3(0.82,0.82,0.86),Vector3(0.58,0.29,0.56),Vector3(1.06,1.27,0.86),Vector3(0.86,1.89,0.48)]
var game
var art = preload("res://building_art.gd").new()
var wood = 5
var kits = {0:2}
var placed = {}
var models = {}
var lights = {}
var salvaged = {}
var selecting = -1
var preview
var ready_to_place = false
var target = null
var selected
var note_input
var glow_time = 0.0
var active_lights = []
var refresh_time = 0.0

func _ready():
	game = get_parent()
	art.game = game
	services.b = self
	process_mode = Node.PROCESS_MODE_PAUSABLE

func state():
	return {"floods":floods,"wood":wood,"kits":kits,"placed":placed,"salvaged":salvaged}

func restore(data):
	for key in state():
		if data.has(key): set(key,data[key])

func setup():
	for p in placed: spawn(p,placed[p])
	services.rebuild()
	for i in [2,3]:
		if salvaged.has(i): continue
		var p = Vector3(-2.4,game.expedition.FLOORS[i]-0.45,1.6)+game.expedition.offset(i)
		spawn(p,{"kind":7,"angle":0.0,"site":i})

func spawn(pos,item):
	var node = art.make(item)
	add_child(node)
	node.position = pos
	models[pos] = node
	var body = StaticBody3D.new()
	body.collision_layer = 17 if item.kind==2 else 16
	body.set_meta("facility",pos)
	node.add_child(body)
	var col = CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = SIZE[item.kind]
	col.position.y = SIZE[item.kind].y/2
	body.add_child(col)
	if item.kind==7: node.set_meta("site",item.site)
	if item.kind in [0,1,5,12]:
		# The fixture must not occlude its own light at the source.
		for part in node.get_children():
			if part is MeshInstance3D: part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light = OmniLight3D.new()
		node.add_child(light)
		light.position = Vector3(0,1.24,0) if item.kind!=5 else Vector3(0,0.97,1.01)
		light.light_color = Color("a9edff" if item.kind in [1,12] else "ffad61")
		light.omni_range = {0:5,1:9,5:4,12:13}[item.kind]
		if item.kind==12: light.position = Vector3(0,1.64,0.23)
		light.light_energy = {0:1.45,1:2.3,5:1.45,12:4.1}[item.kind]
		light.omni_attenuation = 0.78
		var halo = MeshInstance3D.new()
		halo.mesh = QuadMesh.new()
		halo.mesh.size = Vector2.ONE*(1.9 if item.kind==1 else 1.45)
		halo.material_override = ShaderMaterial.new()
		halo.material_override.shader = preload("res://facility_glow.gdshader")
		halo.material_override.set_shader_parameter("hue",light.light_color)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.add_child(halo)
		light.visible = false
		lights[pos] = light
		refresh_time = 0

func nearer(a,b):
	return a.distance_squared_to(game.player.position)<b.distance_squared_to(game.player.position)

func lighting(dt):
	refresh_time -= dt
	if refresh_time<=0:
		refresh_time = 0.18
		for p in active_lights:
			if lights.has(p): lights[p].hide()
		active_lights.clear()
		for p in lights:
			if placed[p].kind==12 and not services.power.has(p): continue
			if p.distance_squared_to(game.player.position)<225: active_lights.append(p)
		active_lights.sort_custom(nearer)
		active_lights.resize(mini(3,active_lights.size()))
		var sources = PackedVector4Array()
		for p in active_lights:
			var pt = lights[p].global_position
			var range_factor = -1.0 if placed[p].kind in [1,12] else 1.0
			sources.append(Vector4(pt.x,pt.y,pt.z,range_factor*lights[p].omni_range))
			lights[p].show()
			lights[p].shadow_enabled = p==active_lights[0] and game.graphics.quality>0 and not game.tool.reduced
		game.terrain.mat.set_shader_parameter("source_count",sources.size())
		if not sources.is_empty():
			sources.resize(3)
			game.terrain.mat.set_shader_parameter("sources",sources)
	glow_time += dt
	for p in active_lights:
		if placed[p].kind!=0: continue
		var wave = 0.0 if game.tool.reduced else sin(glow_time*8+p.x)*0.08+sin(glow_time*15+p.z)*0.05
		lights[p].light_energy = 1.45+wave
		var flame = models[p].get_node("Flame")
		flame.scale.y = 1.0+wave
		flame.material_override.set_shader_parameter("flicker",0.0 if game.tool.reduced else glow_time*6.0+p.x)

func nearby(kind,radius):
	for p in placed:
		if placed[p].kind==kind and p.distance_squared_to(game.player.position)<radius*radius: return true
	return false

func cost(i):
	return {5:1000,8:650,9:350,10:80,11:260,12:180}.get(i,0)

func enough(i):
	return kits.get(i,0)>0 or (wood>=WOOD[i] and game.cash>=cost(i) and game.social.enough(NEED[i]))

func wood_cost(batches):
	return game.store_cost(1,100,batches)

func buy(batches=1):
	if batches not in game.SHOP_BATCHES: return
	if game.menu.shop!=1 or not game.pay(wood_cost(batches)): return
	wood += 5*batches
	game.sound.play("sale")
	game.SaveData.write(game)
	game.menu.refresh()
	game.menu.info.text = Loc.t("목재 %d개 보유") % wood

func choose(i):
	if not enough(i) or not game.travel.underground(): return
	game.menu.dismiss()
	cancel()
	selecting = i
	preview = art.make({"kind":i,"angle":0.0},true)
	add_child(preview)
	for part in preview.get_children():
		for mesh in [part]+part.get_children():
			mesh.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mesh.material_override.emission_enabled = false
			mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update_preview()

func cancel():
	if preview:
		preview.hide()
		preview.queue_free()
		preview = null
	selecting = -1
	ready_to_place = false

func aim(mask,reach):
	var eye = game.camera.global_position
	var ray = PhysicsRayQueryParameters3D.create(eye,eye-game.camera.global_basis.z*reach,mask,[game.player.get_rid()])
	return game.get_world_3d().direct_space_state.intersect_ray(ray)

func update_preview():
	var hit = aim(1,4.7)
	var i = selecting
	var eye = game.camera.global_position
	var p = hit.position if hit else eye-game.camera.global_basis.z*2
	var normal = hit.normal if hit else Vector3.UP
	var wall = absf(normal.y)<0.55
	var yaw = roundf(game.player.rotation.y/(PI/2))*PI/2
	if i==2 and wall:
		p += Vector3(normal.x,0,normal.z).normalized()*0.82
		p.y -= 0.13
	preview.position = p
	preview.rotation.y = yaw
	ready_to_place = not hit.is_empty() and (normal.y>0.64 or (i==2 and wall)) and p.y<0 and game.travel.underground() and enough(i)
	if absf(p.x)>6.4 or absf(p.z)>6.4: ready_to_place = false
	var size3 = SIZE[i]
	var delta = (game.player.position-p).rotated(Vector3.UP,-yaw)
	if absf(delta.x)<size3.x/2+0.34 and absf(delta.z)<size3.z/2+0.34 and delta.y<size3.y and delta.y> -1.75: ready_to_place = false
	if ready_to_place:
		var test = PhysicsShapeQueryParameters3D.new()
		test.shape = BoxShape3D.new()
		test.shape.size = size3*Vector3(0.79,0.72,0.79)
		test.transform = Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*size3.y*0.55)
		test.collision_mask = 17
		ready_to_place = game.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty()
	for other in models:
		if p.distance_to(other)<0.52: ready_to_place = false
	var tint = Color("63ffc799" if ready_to_place else "ff525299")
	for part in preview.get_children():
		for mesh in [part]+part.get_children(): mesh.material_override.albedo_color = tint

func confirm():
	if selecting<0: return
	update_preview()
	if not ready_to_place:
		game.message(Loc.t("빈 바닥을 조준하세요   ·   발판은 벽에도 설치할 수 있어요"))
		return
	var p = preview.position
	var i = selecting
	if kits.get(i,0)>0: kits[i] -= 1
	else:
		game.cash -= cost(i)
		wood -= WOOD[i]
		game.social.spend(NEED[i])
	placed[p] = {"kind":i,"angle":preview.rotation.y,"note":Loc.t("광산 입구"),"items":[]}
	cancel()
	spawn(p,placed[p])
	if i>=8: services.rebuild()
	game.block_mouse = true
	game.sound.play("find")
	game.message(NAMES[i]+Loc.t(" 설치 완료   ·   E 관리"))
	game.SaveData.write(game)

func focus():
	target = null
	if selecting>=0 or game.lodge.inside or models.is_empty(): return
	var hit = aim(17,3.8)
	if hit and hit.collider.has_meta("facility"): target = hit.collider.get_meta("facility")

func prompt():
	if services.status.has(target): return NAMES[placed[target].kind]+" · "+services.label(target)
	return NAMES[placed[target].kind]+Loc.t(" 관리") if placed.has(target) else Loc.t("폐목재 회수   ·   목재 +6")

func interact():
	focus()
	if target==null: return
	selected = target
	if not placed.has(selected):
		salvaged[models[selected].get_meta("site")] = true
		wood += 6
		remove_model(selected)
		game.message(Loc.t("폐목재 회수   ·   목재 +6"))
		game.SaveData.write(game)
		return
	game.menu.show_page(game.menu.FACILITY)

func remove_model(p):
	refresh_time = 0.0
	active_lights.erase(p)
	lights.erase(p)
	models[p].queue_free()
	models.erase(p)
	placed.erase(p)
	if services.status.has(p): services.rebuild()
	target = null

func dismantle():
	if not placed.has(selected) or not placed[selected].items.is_empty(): return
	var i = placed[selected].kind
	kits[i] = kits.get(i,0)+1
	remove_model(selected)
	if i==6: game.trail.roof.recheck(game,selected)
	game.menu.dismiss()
	game.message(NAMES[i]+Loc.t(" 회수   ·   G에서 다시 설치"))
	game.SaveData.write(game)

func transfer(kind,deposit):
	var items = placed[selected].items
	if not placed[selected].has("grades"): placed[selected].grades = {}
	var grades = placed[selected].grades
	if not placed[selected].has("specimens"): placed[selected].specimens = {}
	var tags = placed[selected].specimens
	var quality = game.quality
	if deposit:
		if items.size()>=20 or game.social.free_count(kind)<=0 or kind in game.Catalog.CHESTS: return
		quality.move_one(game.bag,kind,quality.bag,quality.specimens,grades,tags)
		items.append(kind)
	else:
		if game.bag.size()>=game.capacity or not items.has(kind): return
		quality.move_one(items,kind,grades,tags,quality.bag,quality.specimens)
		game.bag.append(kind)
	game.SaveData.write(game)
	game.menu.refresh()

func write_note():
	var note = note_input.text.strip_edges()
	if note.is_empty(): return
	placed[selected].note = note
	models[selected].get_node("Note").text = note
	game.SaveData.write(game)
	game.menu.dismiss()

func generator_desc():
	return Loc.t("%d kW 공급 · 반경 8m")%game.office.output()

func manage(m):
	var item = placed[selected]
	m.title.text = NAMES[item.kind]
	m.balance.text = generator_desc() if item.kind==8 else DESC[item.kind]
	if item.kind==3:
		m.balance.text = Loc.t("가방 %d / %d     ·     보관함 %d / 20") % [game.bag.size(),game.capacity,item.items.size()]
		var scroll = ScrollContainer.new()
		scroll.custom_minimum_size.y = 305
		m.options.add_child(scroll)
		var list = VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		for deposit in [false,true]:
			var source = game.bag if deposit else item.items
			var shown = {}
			for kind in source:
				if shown.has(kind) or kind in game.Catalog.CHESTS: continue
				shown[kind] = true
				var n = game.social.free_count(kind) if deposit else source.count(kind)
				var b = m.choice((Loc.t("맡기기") if deposit else Loc.t("꺼내기"))+"    %s  × %d"%[game.LOOT[kind],n],transfer.bind(kind,deposit),list)
				b.disabled = n<=0 or (item.items.size()>=20 if deposit else game.bag.size()>=game.capacity)
		m.info.text = Loc.t("한 번에 1개 이동   ·   보관 및 목표 재료와 상자 보물 제외")
	elif item.kind==4:
		note_input = LineEdit.new()
		m.options.add_child(note_input)
		note_input.text = item.note
		note_input.max_length = 10
		note_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
		note_input.add_theme_font_size_override("font_size",24)
		note_input.text_submitted.connect(func(_s): write_note())
		m.choice(Loc.t("표지판 글 저장"),write_note)
		m.info.text = Loc.t("최대 10자   ·   지도에도 표시됩니다")
	elif item.kind>=8:
		m.info.text = services.label(selected)
		if item.kind==8: game.office.fuel_row(m,true)
		if item.kind!=10:
			m.choice(Loc.t("전원 켜기" if item.get("off",false) else "전원 끄기"),services.toggle)
	var remove = m.choice(Loc.t("철거 후 회수") if item.items.is_empty() else Loc.t("보관함을 비우면 철거할 수 있어요"),dismantle)
	remove.disabled = not item.items.is_empty()

func panel(m):
	m.title.text = Loc.t("광산 건설")
	m.balance.text = Loc.t("목재 %d개    ·    %s    ·    설치한 시설 %d개") % [wood,game.hud.money(game.cash),placed.size()]
	m.info.text = Loc.t("시설 선택 후 녹색 위치에 설치   ·   E 관리 및 철거") if game.travel.underground() else Loc.t("지하에서 설치 가능   ·   철물점에서 목재 구매")
	m.options.add_theme_constant_override("separation",1)
	m.page_count = 2
	var tabs = HBoxContainer.new()
	m.options.add_child(tabs)
	for tab in 2:
		var button = m.choice(Loc.t("기본 시설" if tab==0 else "전력 · 배수 · 환기"),m.turn_page.bind(2),tabs)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.select_tab(button,m.page==tab)
	if m.page==1: m.info.text = Loc.t("발전기 → 펌프 → 흡입 배관   ·   E 전원 관리")
	for i in (range(7) if m.page==0 else range(8,13)):
		var parts = []
		if WOOD[i]: parts.append(Loc.t("목재 %d")%WOOD[i])
		for id in NEED[i]: parts.append("%s %d/%d"%[game.LOOT[id],game.social.free_count(id),NEED[i][id]])
		if cost(i): parts.append(game.hud.money(cost(i)))
		var label = NAMES[i]+"    ·    "+(generator_desc() if i==8 else DESC[i])
		var price = Loc.t("보유 %d개")%kits[i] if kits.get(i,0)>0 else "   ".join(parts)
		var b = m.choice("",choose.bind(i))
		preload("res://shop_offer.gd").new().summary(b,game,label,price,Loc.t("설치") if enough(i) else Loc.t("재료 부족"),"")
		b.custom_minimum_size.y = 44 if m.page==0 else 59
		b.disabled = not enough(i) or not game.travel.underground()

# Water from wet cuts outlasts the cosmetic drip ripples. Only basin
# positions and depths are saved. Rebuild surfaces lazily near the player.
var floods = {}
var water_models = {}
var water_depth = 0.0
var water_clock = 0.0
var water_revision = -1
var draining = false

func inflow(point):
	for p in floods:
		if absf(point.y-p.y)<0.21 and p.distance_to(point)<1.6 and services.clear_path(p+Vector3.UP*0.24,point+Vector3.UP*0.24,1.6):
			point = p
			break
	floods[point] = minf(0.65,floods.get(point,0.0)+0.105)

func water_surface(p,depth):
	if not water_models.has(p):
		var surface = MeshInstance3D.new()
		surface.mesh = PlaneMesh.new()
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		surface.material_override = ShaderMaterial.new()
		surface.material_override.shader = preload("res://flood.gdshader")
		add_child(surface)
		water_models[p] = surface
	var mesh = water_models[p]
	mesh.position = p+Vector3.UP*depth
	var radius = 0.65+depth*2.4
	mesh.scale = Vector3(radius,1,radius)
	mesh.material_override.set_shader_parameter("still",game.tool.reduced)

func remove_water(p):
	if water_models.has(p):
		water_models[p].queue_free()
		water_models.erase(p)

func water_tick(dt):
	if floods.is_empty():
		water_depth = 0.0
		return
	water_clock += dt
	if water_clock<0.12: return
	var changed = water_revision!=game.terrain.revision
	water_revision = game.terrain.revision
	var feet = game.player.position
	water_depth = 0.0
	draining = false
	for p in floods.keys():
		if changed:
			var ground = game.atmosphere.seepage.trace(p+Vector3.UP*0.22,p+Vector3.DOWN*5)
			if not ground or ground.position.y<p.y-0.24:
				if ground and ground.collider==game.terrain and ground.normal.y>0.72:
					floods[ground.position] = minf(0.65,floods.get(ground.position,0.0)+floods[p]*0.75)
				floods.erase(p)
				remove_water(p)
				continue
		var pumped = false
		for intake in services.outlets:
			if absf(intake.y-p.y)<0.55 and services.clear_path(intake+Vector3.UP*0.23,p+Vector3.UP*0.23,3.0):
				pumped = true
				break
		# Natural drainage keeps the first expedition possible without power.
		var depth = floods[p]-water_clock*(0.095 if pumped else 0.002)
		if depth<=0.005:
			floods.erase(p)
			remove_water(p)
			continue
		floods[p] = depth
		if feet.distance_squared_to(p)>225:
			remove_water(p)
			continue
		water_surface(p,depth)
		if absf(feet.y-p.y)>0.42 or feet.distance_to(p)>0.65+depth*2.4: continue
		if depth>water_depth and services.clear_path(feet+Vector3.UP*0.28,p+Vector3.UP*0.28,2.6):
			water_depth = depth
			draining = pumped
	water_clock = 0.0

func draw_water(h):
	if water_depth<=0 and not services.ventilated: return
	var text = ""
	if water_depth>0:
		text = Loc.t("수심 %d cm")%roundi(water_depth*100)+"   ·   "+Loc.t("배수 중" if draining else "침수")
	if services.ventilated: text += ("   ·   " if text!="" else "")+Loc.t("환기 중")
	var width = h.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32
	h.draw_style_box(h.panel,Rect2(640-width/2,101,width,32))
	h.caption(656-width/2,123,text,"8ceadc" if draining or water_depth<=0 else "ffd28b",16)
