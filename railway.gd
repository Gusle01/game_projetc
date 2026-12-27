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
var start = null
var preview
var valid_end = false
var blocked = false
var dirty = false
var check_support = false
var preview_time = 0.0
var preview_end = null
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
		if area.intersects_segment(line.a,line.b)!=null:
			line.pending = true
	dirty = true

func state():
	var routes = []
	for line in lines:
		routes.append([line.a,line.b,line.t,line.direction,line.load])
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
		if not row is Array or row.size()!=5 or not game.haul.valid(row[4]): continue
		if not row[0] is Vector3 or not row[1] is Vector3 or not row[0].is_finite() or not row[1].is_finite(): continue
		if not dimensions(row[0],row[1]) or row[3] not in [-1,0,1] or typeof(row[2]) not in [TYPE_FLOAT,TYPE_INT]: continue
		var line = build_line(row[0],row[1])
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

func dimensions(a,b):
	return a.distance_to(b)>=2.0 and a.distance_to(b)<=16 and absf(a.y-b.y)<=0.14*a.distance_to(b)

func route_clear(a,b):
	if not dimensions(a,b): return false
	var n = ceili(a.distance_to(b)/0.31)
	var yaw = atan2(a.x-b.x,a.z-b.z)
	for i in range(n+1):
		var p = a.lerp(b,float(i)/n)
		var floor_hit = ray(p+Vector3.UP*0.22,p-Vector3.UP*0.21)
		if not floor_hit or floor_hit.normal.y<0.7 or not clear_at(p,yaw,rail_hull): return false
	return true

func can_build(a,b):
	if not dimensions(a,b) or stop_at(a) or stop_at(b): return false
	for line in lines:
		var pts = Geometry3D.get_closest_points_between_segments(a,b,line.a,line.b)
		if pts[0].distance_to(pts[1])<1.12: return false
	return route_clear(a,b)

func build_line(a,b):
	var track = Node3D.new()
	add_child(track)
	track.position = a
	track.look_at(b)
	art.track(track,a.distance_to(b))
	var car = art.vehicle(true)
	track.add_child(car.body)
	var line = {"track":track,"a":a,"b":b,"car":car,"load":Vector2i.ZERO,"direction":0,"t":0.0,"broken":false,"pending":false}
	lines.append(line)
	return line

func place_car(line):
	line.car.body.position.z = -line.t*line.a.distance_to(line.b)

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
		preview = art.box(self,start,Vector3(0.09,0.04,0.09),"689f93")
		preview.material_override = preview.material_override.duplicate()
		update_preview()
		return
	var end = aim()
	if end==null or not can_build(start,end):
		game.message(Loc.t("레일은 빈 평지에 2~16m로 설치하세요"))
		return
	build_line(start,end)
	game.sound.play("thud")
	cancel()

func update_preview():
	var end = aim()
	preview.visible = end!=null
	if end==null: return
	preview.position = (start+end)*0.5+Vector3.UP*0.09
	preview.mesh.size.z = maxf(0.1,start.distance_to(end))
	if Vector2(start.x-end.x,start.z-end.z).length()>0.05: preview.look_at(end+Vector3.UP*0.09)
	if preview_time<=0 or preview_end==null or preview_end.distance_to(end)>0.36:
		valid_end = can_build(start,end)
		preview_time = 0.10
		preview_end = end
	preview.material_override.albedo_color = Color("60e3b3" if valid_end else "fc7559")

func dispatch(line):
	if line.broken or line.direction!=0: return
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
		cancel()
		return
	var line = stop_at(game.player.position)
	if not line: return
	if line.load!=Vector2i.ZERO:
		game.haul.pending.append([line.a.lerp(line.b,line.t),line.load])
	line.track.queue_free()
	lines.erase(line)

func run_line(line,dt):
	var length = line.a.distance_to(line.b)
	var prev = line.t
	var speed = minf(4.0,sqrt(1.0+18.0*length*minf(line.t,1.0-line.t)))
	line.t = clampf(line.t+line.direction*speed*dt/length,0,1)
	place_car(line)
	for wheel in line.car.wheels: wheel.rotate_x(-(line.t-prev)*length/0.18)
	if line.t>0 and line.t<1: return
	if line.load==Vector2i.ZERO:
		line.direction = 0
	else:
		game.haul.add_pile(line.a.lerp(line.b,line.t),line.load)
		line.load = Vector2i.ZERO
		art.fill(line.car,line.load,game.haul)
		line.direction *= -1
		game.message(Loc.t("광차 도착 · 반대편에 하역 완료"))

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
			line.broken = not route_clear(line.a,line.b)
			line.pending = false
		if line.pending: continue
		if not line.broken and line.direction!=0: run_line(line,dt)
	check_support = dirty
	dirty = false

func draw_hud(h):
	if not game.haul.available(): return
	var key = "["+game.keys.key(KEY_F3)+"] "
	var text = ""
	var line = stop_at(game.player.position)
	if start!=null:
		text = key+Loc.t("종점 지정 · 2~16m")+"   ["+game.keys.key(game.keys.CANCEL)+"] "+Loc.t("취소")
	elif line:
		if line.broken: text = Loc.t("레일 지반 손상")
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
	h.fit_caption(656-width/2,513,width-32,text,"ffd98b",16)
