extends Node3D

const Loc = preload("res://locales.gd")
const MAX_LINES = 8
const FRONT = 1.29
var game
var art = preload("res://freight_art.gd").new()
var barrow
var arms
var pushing = false
var parked = false
var load_seen = Vector2i(-1,-1)
var lines = []
const RailPath = preload("res://rail_path.gd")
var via = null
var summary = ""
var collisions = 0
var start = null
var preview
var valid_end = false
var blocked = false
var dirty = false
var check_support = false
var preview_time = 0.0
var preview_end = null
var pin = null
var hull = BoxShape3D.new()
var rail_hull = BoxShape3D.new()

func setup(g):
	game = g
	hull.size = Vector3(0.91,0.78,1.04)
	rail_hull.size = Vector3(0.91,0.92,0.36)
	game.terrain.dug.connect(on_dig)

func on_dig(cells):
	# Physics needs a tick to replace a terrain section. Pause affected vehicles
	# until support has been rechecked, including the last frame of a delivery.
	if not parked and lines.is_empty(): return
	var area = AABB(Vector3(cells[0]),Vector3.ZERO)
	for cell in cells: area = area.expand(Vector3(cell))
	area = area.grow(1.3)
	for line in lines:
		if line.path.touches(area):
			line.pending = true
	dirty = true

func state():
	var routes = []
	for line in lines:
		routes.append([line.a,line.b,line.t,line.direction,line.load,line.via,line.speed,line.wait_time,line.path.supports])
	return {"lines":routes,"park":barrow.body.transform if parked or pushing else null}

func restore(data):
	if not data is Dictionary: return
	dirty = true
	var pose = data.get("park")
	if pose is Transform3D and pose.is_finite():
		make_barrow()
		parked = true
		barrow.body.transform = pose
		arms.rig.hide()
	if not data.get("lines") is Array: return
	for row in data.lines:
		if lines.size()>=MAX_LINES: break
		if not row is Array or row.size()<5 or not game.haul.valid(row[4]): continue
		if not row[0] is Vector3 or not row[1] is Vector3 or not row[0].is_finite() or not row[1].is_finite(): continue
		if row[3] not in [-1,0,1] or typeof(row[2]) not in [TYPE_FLOAT,TYPE_INT]: continue
		var bend = row[5] if row.size()>5 else null
		if bend!=null and (not bend is Vector3 or not bend.is_finite()): continue
		var path = RailPath.new()
		path.plan(row[0],row[1],bend)
		if not path.valid: continue
		if row.size()>8 and row[8] is PackedFloat32Array and row[8].size()==path.points.size(): path.supports = row[8]
		var line = build_line(row[0],row[1],bend,path)
		if row.size()>7 and typeof(row[6]) in [TYPE_INT,TYPE_FLOAT] and typeof(row[7]) in [TYPE_INT,TYPE_FLOAT]:
			line.speed = clampf(row[6],-6,6)
			line.wait_time = clampf(row[7],0,4)
		line.pending = true
		line.t = clampf(row[2],0,1)
		line.direction = row[3]
		line.load = row[4]
		art.fill(line.car,line.load,game.haul)
		place_car(line)

func ray(a,b):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1|16,[game.player.get_rid()]))

func clear_at(p,yaw,shape):
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*0.60)
	query.collision_mask = 1|16
	query.exclude = [game.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func footing(feet,yaw):
	var forward = -Basis(Vector3.UP,yaw).z
	var p = feet+forward*FRONT
	var floor_hit = ray(p+Vector3.UP*0.48,p-Vector3.UP*0.46)
	if not floor_hit or floor_hit.normal.y<0.74: return null
	if ray(feet+Vector3.UP*0.78,p+Vector3.UP*0.78): return null
	if not clear_at(floor_hit.position,yaw,hull): return null
	return floor_hit.position

func make_barrow():
	if barrow!=null: return
	barrow = art.vehicle(false)
	add_child(barrow.body)
	arms = art.arms(game.tool,barrow.body)
	art.fill(barrow,game.haul.cargo,game.haul)

func in_reach():
	if not parked: return true
	var eye = game.camera.global_position
	var center = barrow.body.position+Vector3.UP*0.88
	return game.player.position.distance_to(barrow.body.position)<2.5 and not ray(eye,center)

func stow_empty():
	if parked and game.haul.cargo==Vector2i.ZERO:
		parked = false
		barrow.body.hide()

func toggle():
	if pushing:
		park()
		return
	if not game.haul.available() or game.travel.climbing>=0: return
	if parked and not in_reach() and game.haul.cargo!=Vector2i.ZERO:
		game.message(Loc.t("적재한 손수레로 돌아가세요"))
		return
	var ground = footing(game.player.position,game.player.rotation.y)
	if ground==null:
		game.message(Loc.t("앞쪽에 수레를 놓을 평평한 공간이 필요해요"))
		return
	make_barrow()
	barrow.body.show()
	blocked = false
	pushing = true
	parked = false
	game.strike.cancel(game)
	game.swing = 0.0
	game.tool.hide()
	game.camera.rotation.x = -0.32
	barrow.body.transform = Transform3D(game.player.basis,ground)
	arms.rig.show()
	push_pose()

func park():
	if not pushing: return
	pushing = false
	parked = true
	arms.rig.hide()
	game.tool.visible = not game.lodge.inside
	game.tool.draw_time = 0.38
	game.block_mouse = true
	game.sound.play("thud")

func push_pose():
	var body = barrow.body
	for hand in arms.hands:
		var side = hand[4]
		var shoulder = body.to_local(game.player.to_global(Vector3(0.245*side,1.36,0.035)))
		var wrist = hand[0].transform*game.tool.WRIST
		var delta = shoulder-wrist
		var pole = Vector3(0.54*side,-1,0).slide(delta.normalized()).normalized()
		var elbow = wrist+delta*0.5+pole*sqrt(maxf(0,0.395*0.395-delta.length_squared()*0.25))
		game.tool.bind_elbow(hand[0].transform,hand[1],hand[2],hand[3],elbow)

func steer(yaw):
	if not pushing: return true
	return footing(game.player.position,yaw)!=null

func advance(dt):
	if not pushing: return
	var ground = footing(game.player.position,game.player.rotation.y)
	if ground==null or game.lodge.inside or game.travel.trip!=null or game.travel.climbing>=0:
		park()
		return
	var b = barrow.body
	var distance = (ground-b.position).dot(-game.player.basis.z)
	b.position = ground
	b.basis = game.player.basis
	for w in barrow.wheels: w.rotate_x(-distance/0.27)
	push_pose()

func supported(path,install=false):
	if not path.valid: return false
	var heights = PackedFloat32Array()
	for i in path.points.size():
		var p = path.points[i]
		var hit = ray(p+Vector3.UP*0.22,p-Vector3.UP*1.13)
		if not hit or hit.collider!=game.terrain or hit.normal.y<0.54: return false
		var gap = p.y-hit.position.y
		var allowance = 0.23 if path.supports.is_empty() else path.supports[i]+0.22
		if gap< -0.15 or gap>(1.09 if install else allowance): return false
		var tangent = path.tangent(path.distances[i])
		if not clear_at(p,atan2(-tangent.x,-tangent.z),rail_hull): return false
		heights.append(maxf(0,gap))
	if install: path.supports = heights
	return true

func permitted(path):
	if not path.valid or stop_at(path.points[0]) or stop_at(path.points[-1]): return false
	for line in lines:
		if not path.compatible(line.path): return false
	return supported(path,true)

func can_build(a,b,bend=null):
	var path = RailPath.new()
	path.plan(a,b,bend)
	return permitted(path)

func build_line(a,b,bend=null,path=null):
	if path==null:
		path = RailPath.new()
		path.plan(a,b,bend)
	var track = Node3D.new()
	add_child(track)
	art.track(track,path)
	var car = art.vehicle(true)
	track.add_child(car.body)
	var line = {"track":track,"a":a,"b":b,"via":bend,"path":path,"car":car,"load":Vector2i.ZERO,
		"direction":0,"t":0.0,"broken":false,"pending":false,"speed":0.0,"wait_time":0.0}
	lines.append(line)
	place_car(line)
	return line

func place_car(line):
	line.car.body.transform = line.path.frame(line.t*line.path.length)

func stop_at(p):
	for line in lines:
		var near = line.a if p.distance_to(line.a)<p.distance_to(line.b) else line.b
		if p.distance_to(near)<1.64 and not ray(p+Vector3.UP*0.75,near+Vector3.UP*0.75): return line
	return null

func aim():
	var eye = game.camera.global_position
	var h = ray(eye,eye-game.camera.global_basis.z*5)
	return h.position if h and h.normal.y>=0.78 and h.collider==game.terrain else null

func cancel():
	if preview: preview.queue_free()
	if pin: pin.queue_free()
	pin = null
	via = null
	summary = ""
	preview = null
	preview_end = null
	start = null

func rail_key():
	if not game.haul.available(): return
	if start==null:
		var line = stop_at(game.player.position)
		if line:
			dispatch(line)
			return
		if lines.size()>=MAX_LINES:
			game.message(Loc.t("레일 한도 · 기존 노선을 먼저 회수하세요"))
			return
		start = aim()
		if start==null:
			game.message(Loc.t("광산 바닥을 조준하세요"))
			return
		preview = MeshInstance3D.new()
		preview.mesh = ImmediateMesh.new()
		preview.material_override = StandardMaterial3D.new()
		preview.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		preview.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		add_child(preview)
		update_preview()
		return
	var end = aim()
	var path = RailPath.new()
	if end!=null: path.plan(start,end,via)
	if end==null or not permitted(path):
		game.message(Loc.t("경사와 장애물을 확인하세요 · 길이 2~16m"))
		return
	build_line(start,end,via,path)
	game.sound.play("thud")
	cancel()

func waypoint():
	var point = aim()
	if point==null:
		game.message(Loc.t("광산 바닥을 조준하세요"))
		return
	via = point
	if not pin:
		pin = art.box(self,via,Vector3(0.12,0.44,0.12),"f1ad42")
	pin.position = via+Vector3.UP*0.22
	preview_end = null
	update_preview()

func update_preview():
	var end = aim()
	preview.visible = end!=null
	if end==null:
		summary = ""
		return
	if preview_time>0 and preview_end!=null and preview_end.distance_to(end)<0.12: return
	var path = RailPath.new()
	path.plan(start,end,via)
	valid_end = permitted(path)
	summary = "%.1fm  %.0f°"%[path.length,rad_to_deg(atan(path.grade))]
	preview_time = 0.08
	preview_end = end
	preview.material_override.albedo_color = Color("60e3b3" if valid_end else "fc7559")
	var mesh = preview.mesh
	mesh.clear_surfaces()
	if path.length<0.05: return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var last = []
		for i in path.points.size():
			var d = path.distances[i]
			var dir = path.tangent(d)
			var basis = Basis.looking_at(dir,Vector3.UP) if absf(dir.y)<0.999 and dir.length_squared()>0.5 else Basis.IDENTITY
			var pos = path.points[i]+Vector3.UP*0.15+basis.x*side*0.32
			var left = pos-basis.x*0.034
			var right = pos+basis.x*0.034
			if last:
				for v in [last[0],last[1],left,left,last[1],right]: mesh.surface_add_vertex(v)
			last = [left,right]
	mesh.surface_end()

func dispatch(line):
	if line.broken or line.pending or line.direction!=0: return
	var near_a = game.player.position.distance_to(line.a)<game.player.position.distance_to(line.b)
	if (near_a and line.t>0.5) or (not near_a and line.t<0.5):
		line.direction = -1 if near_a else 1
		return
	if not in_reach() and game.haul.cargo!=Vector2i.ZERO:
		game.message(Loc.t("적재한 손수레로 돌아가세요"))
		return
	if game.haul.cargo==Vector2i.ZERO:
		game.message(Loc.t("흙이나 암석을 먼저 실어 주세요"))
		return
	game.sound.play("thud")
	line.load = game.haul.cargo
	game.haul.cargo = Vector2i.ZERO
	art.fill(line.car,line.load,game.haul)
	line.direction = 1 if near_a else -1

func remove():
	if not game.haul.available(): return
	if start!=null:
		waypoint()
		return
	var line = stop_at(game.player.position)
	if not line: return
	if line.load!=Vector2i.ZERO:
		game.haul.pending.append([line.path.position_at(line.path.length*line.t),line.load])
	line.track.queue_free()
	lines.erase(line)

# Speeds are signed metres/second along the track. Project gravity and
# contact impulses onto each rail; lateral forces are taken by the flanges.
const DIAMETER = 1.33
const RESTITUTION = 0.32

func mass(line):
	return 75.0+game.haul.units(line.load)*9.0

func drive(line,dt):
	var path = line.path
	var d = path.length*line.t
	var remaining = path.length-d if line.direction>0 else d
	if line.wait_time>0:
		line.wait_time = maxf(0,line.wait_time-dt)
		var reverse = -1.7*line.direction if line.wait_time>1.37 else 0.0
		line.speed = move_toward(line.speed,reverse,dt*11)
	else:
		var slope = path.tangent(d).y*line.direction
		var cruise = clampf(4.0-2.4*slope,2.3,5.2)
		var desired = minf(cruise,sqrt(1.0+18.0*remaining))
		var acceleration = 9.0-9.81*slope
		line.speed = move_toward(line.speed,line.direction*desired,dt*acceleration)
	line.t = clampf(line.t+line.speed*dt/path.length,0,1)

func movable(line):
	return not line.broken and not line.pending and line.direction!=0

func contact(a,b):
	var da = a.path.length*a.t
	var db = b.path.length*b.t
	var delta = a.path.position_at(da)-b.path.position_at(db)
	if delta.length_squared()>=DIAMETER*DIAMETER: return
	var n = delta.normalized()
	var na = n.dot(a.path.tangent(da))
	var nb = -n.dot(b.path.tangent(db))
	var ia = 1.0/mass(a) if movable(a) else 0.0
	var ib = 1.0/mass(b) if movable(b) else 0.0
	var effective = na*na*ia+nb*nb*ib
	if effective<0.000001: return
	var correction = (DIAMETER-delta.length())/effective
	a.t = clampf((da+na*correction*ia)/a.path.length,0,1)
	b.t = clampf((db+nb*correction*ib)/b.path.length,0,1)
	var approach = na*a.speed+nb*b.speed
	if approach>=0: return
	var impulse = -(1.0+RESTITUTION)*approach/effective
	a.speed += impulse*ia*na
	b.speed += impulse*ib*nb
	if a.wait_time>0 or b.wait_time>0: return
	# A car already leaving the crossing has priority. Otherwise the lighter
	# vehicle backs off. Equal loads use stable route order to break ties.
	var yield_a = ia>0 and (ib==0 or (na*a.direction<0 and (nb*b.direction>=0 or mass(a)<mass(b))))
	if ia>0: a.wait_time = 2.05 if yield_a else 0.17
	if ib>0: b.wait_time = 0.17 if yield_a else 2.05
	collisions += 1
	if game.player.position.distance_to(a.car.body.global_position)<13:
		game.sound.play("thud")
		game.message(Loc.t("광차 충돌 · 안전거리 확보 중"))

func arrive(line):
	if line.wait_time>0 or (line.t<1 if line.direction>0 else line.t>0): return
	line.speed = 0.0
	if line.load==Vector2i.ZERO:
		line.direction = 0
	else:
		game.haul.add_pile(line.path.position_at(line.path.length*line.t),line.load)
		line.load = Vector2i.ZERO
		art.fill(line.car,line.load,game.haul)
		line.direction *= -1
		game.message(Loc.t("광차 도착 · 반대편에 하역 완료"))

func simulate(dt):
	var moving = false
	for line in lines:
		line.prev = line.t
		if movable(line): moving = true
		else: line.speed = 0.0
	if not moving: return
	var steps = maxi(1,ceili(dt*60.0))
	for step in steps:
		for line in lines:
			if movable(line): drive(line,dt/steps)
		for i in lines.size():
			for j in range(i+1,lines.size()):
				if movable(lines[i]) or movable(lines[j]): contact(lines[i],lines[j])
		for line in lines:
			if movable(line): arrive(line)
	for line in lines:
		if line.prev==line.t: continue
		place_car(line)
		for wheel in line.car.wheels:
			wheel.rotate_x(-(line.t-line.prev)*line.path.length/0.18)

func _physics_process(dt):
	if not game or game.menu.visible or game.closing: return
	preview_time -= dt
	if start!=null: update_preview()
	if parked and check_support:
		var p = barrow.body.position
		var hit = ray(p+Vector3.UP*0.2,p-Vector3.UP*0.42)
		if not hit:
			if game.haul.cargo!=Vector2i.ZERO:
				game.haul.pending.append([p,game.haul.cargo])
				game.haul.cargo = Vector2i.ZERO
			stow_empty()
		else: barrow.body.position = hit.position
	if barrow!=null and load_seen!=game.haul.cargo:
		load_seen = game.haul.cargo
		art.fill(barrow,load_seen,game.haul)
	for line in lines:
		if check_support and line.pending:
			line.broken = not supported(line.path)
			line.pending = false
	simulate(dt)
	check_support = dirty
	dirty = false

func draw_hud(h):
	if not game.haul.available(): return
	var key = "["+game.keys.key(KEY_F3)+"] "
	var text = ""
	var line = stop_at(game.player.position)
	if start!=null:
		text = key+Loc.t("종점")+"   ["+game.keys.key(KEY_F4)+"] "+Loc.t("경유점")+"   "+summary+"   ["+game.keys.key(game.keys.CANCEL)+"] "+Loc.t("취소")
	elif line:
		if line.broken: text = Loc.t("레일 지반 손상")
		elif line.wait_time>0: text = Loc.t("충돌 회복 중")
		elif line.direction!=0: text = Loc.t("광차 운행 중") if line.load!=Vector2i.ZERO else Loc.t("빈 광차 이동 중")
		else:
			var here = (game.player.position.distance_to(line.a)<game.player.position.distance_to(line.b))==(line.t<0.5)
			text = key+Loc.t("광차 발송" if here else "광차 호출")
		text += "   ["+game.keys.key(KEY_F4)+"] "+Loc.t("레일 회수")
	elif pushing:
		text = "["+game.keys.key(KEY_F2)+"] "+Loc.t("손수레 주차")+"   "+key+Loc.t("레일 설치")
		if blocked: text = Loc.t("진행 불가")+"   "+text
	elif parked or game.haul.cargo!=Vector2i.ZERO or game.haul.target!=null:
		if parked and not in_reach() and game.haul.cargo!=Vector2i.ZERO:
			var offset = game.player.to_local(barrow.body.position)
			var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(offset.x,-offset.z)*4/PI),8)]
			text = arrow+"  "+Loc.t("손수레 %.0fm")%offset.length()
		else: text = "["+game.keys.key(KEY_F2)+"] "+Loc.t("손수레 밀기")+"   "+key+Loc.t("레일 설치")
	if text.is_empty(): return
	var width = minf(480,h.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+34)
	h.draw_style_box(h.panel,Rect2(640-width/2,490,width,34))
	var tint = "ffd98b"
	if start!=null: tint = "86f2c4" if valid_end and preview.visible else "ff9585"
	h.fit_caption(656-width/2,513,width-32,text,tint,16)
