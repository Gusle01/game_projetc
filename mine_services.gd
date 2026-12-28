extends RefCounted

const Loc = preload("res://locales.gd")
const GENERATOR = 8
const PUMP = 9
const PIPE = 10
const FAN = 11
const LAMP = 12
const DRAW = {PUMP:2,FAN:1,LAMP:1}
var load_kw = 0
const SUPPLY = 8.0
const SPAN = 4.0
var power = {}
var outlets = {}
var status = {}
var links = {}
var used = {}
var revision = -1
var ventilated = false
var check_time = 0.0
var b

func clear_path(a,c,reach):
	if a.distance_squared_to(c)>reach*reach: return false
	var ray = PhysicsRayQueryParameters3D.create(a,c,1)
	return b.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func link(a,c,pipe):
	var key = [a,c,pipe]
	used[key] = true
	if links.has(key): return
	var tube = MeshInstance3D.new()
	var shape = CylinderMesh.new()
	shape.top_radius = 0.062 if pipe else 0.016
	shape.bottom_radius = shape.top_radius
	shape.radial_segments = 10
	shape.height = a.distance_to(c)
	tube.mesh = shape
	tube.material_override = StandardMaterial3D.new()
	tube.material_override.albedo_color = Color("3b96a6" if pipe else "e09a32")
	tube.material_override.metallic = 0.44
	tube.transform = Transform3D(Basis(Quaternion(Vector3.UP,(a-c).normalized())),(a+c)*0.5)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(tube)
	links[key] = tube

func rebuild():
	revision = b.game.terrain.revision
	check_time = 0
	b.refresh_time = 0
	used.clear()
	load_kw = 0
	power.clear()
	status.clear()
	outlets.clear()
	var generators = {}
	var pipes = []
	for p in b.placed:
		var item = b.placed[p]
		if item.kind<GENERATOR: continue
		if item.get("off",false):
			status[p] = "전원 꺼짐"
		elif item.kind==GENERATOR:
			if b.game.office.fuel<=0: status[p] = "연료 부족"
			else: generators[p] = b.game.office.output()
		elif item.kind==PIPE:
			pipes.append(p)
			status[p] = "펌프 미연결"
	# Drainage takes priority, then ventilation and lighting. A pump
	# without its first intake cannot reserve generator capacity.
	var queue = []
	var port = Vector3.UP*0.23
	for kind in [PUMP,FAN,LAMP]:
		for p in b.placed:
			if b.placed[p].kind!=kind or status.has(p): continue
			if kind==PUMP:
				var connected = false
				for pipe in pipes:
					if clear_path(p+port,pipe+port,SPAN):
						connected = true
						break
				if not connected:
					status[p] = "배관 필요 · 4m 이내"
					continue
			var source = null
			status[p] = "발전기 필요 · 8m 이내"
			for gen in generators:
				if not clear_path(gen+port,p+port,SUPPLY): continue
				if generators[gen]<DRAW[kind]:
					status[p] = "전력 부족"
					continue
				if source==null or p.distance_squared_to(gen)<p.distance_squared_to(source): source = gen
			if source==null: continue
			generators[source] -= DRAW[kind]
			power[p] = source
			status[p] = "가동 중"
			link(p+port,source+port,false)
			if kind==PUMP: queue.append(p)
	for gen in generators:
		power[gen] = b.game.office.output()-generators[gen]
		load_kw += power[gen]
		status[gen] = "가동 중"
	# Each pipe belongs to a single connected intake network.
	var cursor = 0
	while cursor<queue.size():
		var p = queue[cursor]
		cursor += 1
		for pipe in pipes:
			if outlets.has(pipe) or not clear_path(p+port,pipe+port,SPAN): continue
			outlets[pipe] = true
			status[pipe] = "배수 연결됨"
			queue.append(pipe)
			link(p+port,pipe+port,true)
	for key in links.keys():
		if used.has(key): continue
		links[key].queue_free()
		links.erase(key)
	for p in status:
		var on = power.has(p) or outlets.has(p)
		var node = b.models[p]
		var led = node.get_node("Indicator").material_override
		led.albedo_color = Color("65ffce" if on else "eb674a")
		led.emission = led.albedo_color*1.8
		if b.placed[p].kind==LAMP:
			node.get_node("Panel").material_override.emission_enabled = on

func label(p):
	var text = Loc.t(status.get(p,"전원 꺼짐"))
	if b.placed[p].kind==GENERATOR and power.has(p): text += "  %d/%d kW"%[power[p],b.game.office.output()]
	return text

func toggle():
	var item = b.placed[b.selected]
	item.off = not item.get("off",false)
	rebuild()
	b.game.SaveData.write(b.game)
	b.game.menu.refresh()

func placement_hint(kind,pos):
	if kind==GENERATOR: return b.generator_desc()
	var port = Vector3.UP*0.23
	if kind==PIPE:
		for p in b.placed:
			if b.placed[p].kind in [PIPE,PUMP] and clear_path(p+port,pos+port,SPAN):
				return Loc.t("배관 연결 가능")
		return Loc.t("펌프 미연결")
	var capacity = -1
	for p in power:
		if b.placed[p].kind==GENERATOR and clear_path(p+port,pos+port,SUPPLY):
			capacity = maxi(capacity,b.game.office.output()-power[p])
	if capacity<0: return Loc.t("발전기 필요 · 8m 이내")
	return Loc.t("여유 %d kW · 필요 %d kW")%[capacity,DRAW[kind]]

func tick(dt):
	var game = b.game
	game.office.consume(dt,load_kw)
	if revision!=game.terrain.revision and not status.is_empty(): rebuild()
	check_time -= dt
	if check_time<=0:
		check_time = 0.2
		ventilated = false
		for p in power:
			if b.placed[p].kind==FAN and clear_path(p+Vector3.UP,game.player.position+Vector3.UP,6.0):
				ventilated = true
				break
	if not game.tool.reduced:
		for p in power:
			if b.placed[p].kind==FAN and p.distance_squared_to(game.player.position)<225:
				b.models[p].get_node("Rotor").rotate_z(dt*7)
