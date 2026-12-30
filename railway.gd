extends Node3D

const Loc = preload("res://locales.gd")
const MAX_LINES = 8
const FRONT = 1.29
var game
var art = preload("res://freight_art.gd").new()
var driver = preload("res://rail_driver.gd").new()
var barrow
var arms
var pushing = false
var parked = false
var water_seen = 0.0
var load_seen = Vector2i(-1,-1)
var lines = []
const RailPath = preload("res://rail_path.gd")
const Incident = preload("res://rail_incident.gd")
var branching = null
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
	driver.setup(self)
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
		routes.append([line.a,line.main.points[-1],line.t,line.direction,line.load,line.via,line.speed,line.wait_time,line.main.supports,Incident.snapshot(line),line.wet])
	return {"rider":lines.find(driver.line),"lines":routes,"park":upright if tipping else (barrow.body.transform if parked or pushing else null)}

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
	var rider = null
	var index = -1
	for row in data.lines:
		index += 1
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
		var extra = row[9] if row.size()>9 and row[9] is Dictionary else {}
		if extra.get("end") is Vector3 and extra.end.is_finite():
			var branch = RailPath.new()
			var cut = branch.diverge(path,extra.end)
			if branch.valid:
				if extra.get("supports") is PackedFloat32Array and extra.supports.size()==branch.points.size():
					branch.supports = extra.supports
				add_branch(line,branch,cut)
				select_branch(line,extra.get("selected",false))
		line.safe = extra.get("safe",false)
		if row.size()>7 and typeof(row[6]) in [TYPE_INT,TYPE_FLOAT] and typeof(row[7]) in [TYPE_INT,TYPE_FLOAT]:
			line.speed = clampf(row[6],-6,6)
			line.wait_time = clampf(row[7],0,4)
		line.pending = true
		line.t = clampf(row[2],0,1)
		line.direction = row[3]
		line.load = row[4]
		line.wet = game.haul.water(row[10]) if row.size()>10 else 0.0
		art.fill(line.car,line.load,game.haul,line.wet)
		place_car(line)
		var wreck = extra.get("wreck")
		if wreck is Dictionary and wreck.get("pose") is Transform3D and wreck.pose.is_finite() and wreck.get("velocity") is Vector3 and wreck.get("spin") is Vector3:
			Incident.release(self,line,1,wreck)

		if data.get("rider",-1)==index and not line.wreck and line.direction!=0 and line.load==Vector2i.ZERO:
			rider = line
	if rider: driver.board(rider)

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
	load_seen = game.haul.cargo
	water_seen = game.haul.cargo_wet
	art.fill(barrow,load_seen,game.haul,water_seen)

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
	last_ground = ground
	axle_lift = 0.0
	bank = 0.0
	handle_pitch = 0.0
	follow_wheels(ground,0.0,true)
	arms.rig.show()
	push_pose()

func park():
	if not pushing: return
	if tipping: reset_tip()
	pushing = false
	parked = true
	arms.rig.hide()
	game.tool.visible = not game.lodge.inside
	game.tool.draw_time = 0.38
	game.block_mouse = true
	game.sound.play("thud")

var step_phase = 0.0
var last_ground = Vector3.ZERO
var axle_lift = 0.0
var bank = 0.0
var handle_pitch = 0.0
var wheel_probe = PhysicsRayQueryParameters3D.new()
var clothing_key = []

# Probe each tire at the axle, independently of the central clearance test.
# The rigid chassis pivots about the axle, keeping both grips on the handles.
func follow_wheels(ground,dt,snap=false):
	var yaw = game.player.basis
	var center = ground+yaw*Vector3(0,0,AXLE.z)
	var side = yaw.x*0.43
	var space = get_world_3d().direct_space_state
	wheel_probe.collision_mask = 1|16
	var heights = Vector2.ZERO
	for i in 2:
		var tire = center+side*(2*i-1)
		wheel_probe.from = tire+Vector3.UP*0.29
		wheel_probe.to = tire-Vector3.UP*0.34
		var hit = space.intersect_ray(wheel_probe)
		if hit and hit.normal.y>0.55:
			heights[i] = clampf(hit.position.y-ground.y,-0.18,0.18)
	var load_ratio = game.haul.load_ratio()
	var response = 1.0 if snap else 1.0-exp(-dt*(34.0-7.0*load_ratio))
	var rise = (heights.x+heights.y)*0.5
	axle_lift = lerpf(axle_lift,rise,response)
	bank = lerpf(bank,atan2(heights.y-heights.x,0.86),response)
	var pitch = clampf((ground.y+axle_lift-game.player.position.y)*0.62,-0.14,0.14)
	handle_pitch = lerpf(handle_pitch,pitch,1.0 if snap else 1.0-exp(-dt*14.0))
	var gait = 0.0 if game.tool.reduced else sin(step_phase*2.0)*(0.011-0.006*load_ratio)*game.tool.stride_weight
	var pose = yaw*Basis(Vector3.BACK,bank)*Basis(Vector3.RIGHT,handle_pitch+gait)
	var axle = center+Vector3.UP*(AXLE.y+axle_lift)
	barrow.body.transform = Transform3D(pose,axle-pose*AXLE)

func refresh_clothes(load_ratio):
	var tool = game.tool
	var damp = snappedf(game.lower_body.damp,0.02)
	var key = [tool.cloth_dust,tool.glove_mud,tool.abrasion,tool.cloth_tint,damp,load_ratio,tool.reduced]
	if clothing_key==key: return
	clothing_key = key
	for hand in arms.hands:
		hand[2].set_shader_parameter("squeeze",0.0 if tool.reduced else 0.28+0.62*load_ratio)
		for mat in [hand[2],hand[3].get_child(0).material_override]:
			mat.set_shader_parameter("buildup",tool.cloth_dust)
			mat.set_shader_parameter("smear",tool.glove_mud)
			mat.set_shader_parameter("abrasion",tool.abrasion)
			mat.set_shader_parameter("residue",tool.cloth_tint)
			mat.set_shader_parameter("damp",damp)


# Keep the axle fixed while lifting both handles. Cargo changes hands
# only at the spill point. Saving or parking never stores a tilted pose.
const AXLE = Vector3(0,0.27,-0.12)
var tipping = false
var upright = Transform3D.IDENTITY
var last_lift = 0.0
var tip_time = 0.0
var tip_duration = 1.0

var spill_normal = Vector3.UP

func spill_floor():
	var lip = upright*Vector3(0,0.84,-0.51)
	var ahead = upright*Vector3(0,0.84,-1.11)
	if ray(lip,ahead): return null
	var hit = ray(ahead,ahead+Vector3.DOWN*1.55)
	if hit and hit.collider==game.terrain and hit.normal.y>0.58 and absf(hit.position.x)<6.5 and absf(hit.position.z)<6.5:
		spill_normal = hit.normal
		return hit.position
	return null

func tip():
	if not pushing or tipping or game.haul.cargo==Vector2i.ZERO: return
	upright = barrow.body.transform
	if spill_floor()==null:
		game.message(Loc.t("수레 앞에 평평한 바닥이 필요해요"))
		return
	tipping = true
	tip_time = 0.0
	tip_duration = 1.02+0.38*game.haul.load_ratio()
	if game.tool.reduced: tilt(tip_duration)

func reset_tip():
	for wheel in barrow.wheels: wheel.rotate_x(-0.90*last_lift)
	last_lift = 0.0
	barrow.body.transform = upright
	tipping = false
	push_pose()

func tilt(dt):
	var previous = tip_time
	tip_time = minf(1.0,tip_time+dt/tip_duration)
	var lift = smoothstep(0.0,0.53,tip_time)*(1.0-smoothstep(0.62,1.0,tip_time))
	var turn = Basis(Vector3.RIGHT,-0.90*lift)
	barrow.body.transform = upright*Transform3D(turn,AXLE-turn*AXLE)
	for wheel in barrow.wheels: wheel.rotate_x(0.90*(lift-last_lift))
	last_lift = lift
	push_pose()
	if previous<0.51 and tip_time>=0.51:
		var floor_point = spill_floor()
		var haul = game.haul
		if floor_point!=null and haul.cargo!=Vector2i.ZERO:
			var amount = haul.cargo
			var moisture = haul.cargo_wet
			haul.cargo = Vector2i.ZERO
			art.fill(barrow,haul.cargo,haul)
			haul.add_pile(floor_point,amount,moisture,spill_normal)
			game.sound.play("earth_fall")
			if not game.tool.reduced:
				var lip = barrow.body.to_global(Vector3(0,0.92,-0.53))
				game.mining.scatter(lip,Vector3.DOWN,0 if amount.x>=amount.y else 1,Color("866448" if amount.x>=amount.y else "878682"),-upright.basis.z*0.46+Vector3.DOWN,true,moisture)
	if tip_time>=1.0: reset_tip()

func push_pose():
	var body = barrow.body
	var load_bias = game.haul.load_ratio()
	refresh_clothes(load_bias)
	var stride = 0.0 if game.tool.reduced else sin(step_phase)*(0.023-0.009*load_bias)*game.tool.stride_weight
	var heave = 0.0 if game.tool.reduced else game.tool.chest*0.47
	for hand in arms.hands:
		var side = hand[4]
		var shoulder = body.to_local(game.player.to_global(Vector3(0.245*side,1.36-0.095*load_bias+stride*side+heave,0.035-0.135*load_bias)))
		hand[0].basis = art.push_basis(side,last_lift)
		var wrist = hand[0].transform*game.tool.WRIST
		var delta = shoulder-wrist
		var pole = Vector3((0.54+load_bias*0.32)*side,-1,0).slide(delta.normalized()).normalized()
		var elbow = wrist+delta*0.5+pole*sqrt(maxf(0,0.395*0.395-delta.length_squared()*0.25))
		# When lifting, let the elbows open outward. Continue the sleeves
		# past the elbows to the shoulders even above the bottom of the view.
		var lean = last_lift*last_lift
		elbow += body.global_basis.inverse()*game.player.global_basis*Vector3(side*0.13,-0.08,0.025)*lean
		var upper = hand[5]
		var seam = elbow+(wrist-elbow).normalized()*0.055
		var back = shoulder+body.global_basis.inverse()*game.player.global_basis*Vector3(0.1*side,-0.06,0.19)
		upper.position = (seam+back)*0.5
		upper.basis = Basis(Quaternion(Vector3.UP,(seam-back).normalized()))
		upper.scale = Vector3(1.15,seam.distance_to(back),1.15)
		game.tool.bind_elbow(hand[0].transform,hand[1],hand[2],hand[3],elbow)

func steer(yaw):
	if tipping: return false
	if not pushing: return true
	return footing(game.player.position,yaw)!=null

func advance(dt):
	if not pushing: return
	if tipping:
		tilt(dt)
		return
	var ground = footing(game.player.position,game.player.rotation.y)
	if ground==null or game.lodge.inside or game.travel.trip!=null or game.travel.climbing>=0:
		park()
		return
	var b = barrow.body
	var distance = (ground-last_ground).dot(-game.player.basis.z)
	last_ground = ground
	step_phase = fmod(step_phase+distance*(4.1+0.93*game.haul.load_ratio()),TAU)
	var previous = b.transform
	follow_wheels(ground,dt)
	for w in barrow.wheels:
		var travel = (b.transform*w.position-previous*w.position).dot(-game.player.basis.z)
		w.rotate_x(-travel/0.27)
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
	if not path.valid or (branching==null and stop_at(path.points[0])) or stop_at(path.points[-1]): return false
	for line in lines:
		if line==branching: continue
		for route in [line.main,line.branch]:
			if not route: continue
			if not path.compatible(route): return false
			for p in [path.points[0],path.points[-1]]:
				if p.distance_to(route.points[-1])<1.64: return false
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
	var line = {"main":path,"branch":null,"lamps":[],"wreck":null,"safe":false,"junction":null,
		"track":track,"a":a,"b":b,"via":bend,"path":path,"car":car,"load":Vector2i.ZERO,"wet":0.0,
		"direction":0,"t":0.0,"broken":false,"pending":false,"speed":0.0,"wait_time":0.0}
	lines.append(line)
	place_car(line)
	return line

func add_branch(line,path,cut):
	line.branch = path
	line.junction = path.points[cut]
	var tail = RailPath.new()
	tail.points = path.points.slice(cut)
	tail.measure()
	tail.supports = path.supports.slice(cut)
	art.track(line.track,tail,true)
	line.lamps = art.turnout(line.track,line.main,path,cut)

func select_branch(line,selected):
	line.path = line.branch if selected else line.main
	line.b = line.path.points[-1]
	line.lamps[0].visible = not selected
	line.lamps[1].visible = selected
	place_car(line)

func nearby():
	var p = game.player.position
	var station = stop_at(p)
	for line in lines:
		if line.wreck and p.distance_to(line.wreck.global_position)<2.5 and not ray(game.camera.global_position,line.wreck.global_position):
			return line
	if station: return station
	for line in lines:
		if line.branch:
			for target in [line.junction,line.main.points[-1],line.branch.points[-1]]:
				if p.distance_to(target)<1.64 and not ray(game.camera.global_position,target+Vector3.UP*0.65): return line
	return null

func switch_key():
	if start!=null or not game.haul.available(): return
	var line = nearby()
	if not line: return
	if line.wreck:
		Incident.recover(self,line)
		return
	if line.direction!=0 or line.t>0:
		game.message(Loc.t("출발역으로 광차를 먼저 호출하세요"))
		return
	if not line.branch:
		branching = line
		start = line.a
		begin_preview()
		return
	select_branch(line,line.path==line.main)
	line.broken = not supported(line.path)
	game.sound.play("thud")
	game.message(Loc.t("본선" if line.path==line.main else "분기선"))

func place_car(line):
	if line.wreck: return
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
	branching = null
	if preview: preview.queue_free()
	if pin: pin.queue_free()
	pin = null
	via = null
	summary = ""
	preview = null
	preview_end = null
	start = null

func begin_preview():
	preview = MeshInstance3D.new()
	preview.mesh = ImmediateMesh.new()
	preview.material_override = StandardMaterial3D.new()
	preview.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(preview)
	update_preview()

func plan_target(path,end):
	if branching: return path.diverge(branching.main,end)
	path.plan(start,end,via)
	return -1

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
		begin_preview()
		return
	var end = aim()
	var path = RailPath.new()
	var cut = plan_target(path,end) if end!=null else -1
	if end==null or not permitted(path):
		game.message(Loc.t("경사와 장애물을 확인하세요 · 길이 2~16m"))
		return
	if branching:
		add_branch(branching,path,cut)
		select_branch(branching,true)
		branching.broken = false
	else: build_line(start,end,via,path)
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
	plan_target(path,end)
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
	if line.wreck: return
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
	line.wet = game.haul.cargo_wet
	game.haul.cargo = Vector2i.ZERO
	art.fill(line.car,line.load,game.haul,line.wet,true)
	line.direction = 1 if near_a else -1

func remove():
	if not game.haul.available(): return
	if start!=null:
		if not branching: waypoint()
		return
	var line = stop_at(game.player.position)
	if not line: return
	if line.load!=Vector2i.ZERO:
		game.haul.pending.append([line.path.position_at(line.path.length*line.t),line.load,line.wet])
	line.track.queue_free()
	lines.erase(line)

# Speeds are signed metres/second along the track. Project gravity and
# contact impulses onto each rail; lateral forces are taken by the flanges.
const DIAMETER = 1.33
const RESTITUTION = 0.32

func mass(line):
	return 75.0+game.haul.units(line.load)*9.0

func drive(line,dt):
	if line==driver.line:
		driver.drive(dt)
		return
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
		if line.safe: cruise = minf(cruise,1.8)
		var desired = minf(cruise,sqrt(1.0+18.0*remaining))
		var acceleration = 9.0-9.81*slope
		line.speed = move_toward(line.speed,line.direction*desired,dt*acceleration)
	driver.limit(line,dt)
	line.t = clampf(line.t+line.speed*dt/path.length,0,1)

	Incident.check_curve(self,line,line.t*path.length)

func movable(line):
	return not line.wreck and not line.broken and not line.pending and line.direction!=0

func contact(a,b):
	if a.wreck or b.wreck: return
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
	var energy = 0.5*approach*approach/(1.0/mass(a)+1.0/mass(b))
	if energy>1200.0 and ia>0 and ib>0 and not (a.safe and b.safe):
		var eject_a = b.safe or (not a.safe and mass(a)<mass(b))
		var hit = a if eject_a else b
		var other = b if eject_a else a
		var normal = n if eject_a else -n
		var side = hit.path.frame(hit.t*hit.path.length).basis.x.dot(normal)
		Incident.release(self,hit,1 if side>=0 else -1)
		other.wait_time = 0.25
		collisions += 1
		return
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
	if line==driver.line: driver.leave()
	if line.load==Vector2i.ZERO:
		line.direction = 0
		line.safe = false
	else:
		game.haul.add_pile(line.path.position_at(line.path.length*line.t),line.load,line.wet)
		line.load = Vector2i.ZERO
		line.wet = 0.0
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
		if driver.line: driver.signals()
		for line in lines:
			if movable(line): drive(line,dt/steps)
		for i in lines.size():
			for j in range(i+1,lines.size()):
				if movable(lines[i]) or movable(lines[j]): contact(lines[i],lines[j])
		for line in lines:
			if movable(line): arrive(line)
		if driver.line:
			if driver.line.wreck or driver.line.broken: driver.leave()
			else: driver.follow()
	for line in lines:
		if line.wreck or line.prev==line.t: continue
		place_car(line)
		for wheel in line.car.wheels:
			wheel.rotate_x(-(line.t-line.prev)*line.path.length/0.18)

func _physics_process(dt):
	if not game or game.inspection.visible or game.menu.visible or game.closing: return
	preview_time -= dt
	if start!=null: update_preview()
	if parked and check_support:
		var p = barrow.body.position
		var hit = ray(p+Vector3.UP*0.2,p-Vector3.UP*0.42)
		if not hit:
			if game.haul.cargo!=Vector2i.ZERO:
				game.haul.pending.append([p,game.haul.cargo,game.haul.cargo_wet])
				game.haul.cargo = Vector2i.ZERO
			stow_empty()
		else: barrow.body.position = hit.position
	if barrow!=null and (load_seen!=game.haul.cargo or water_seen!=game.haul.cargo_wet):
		load_seen = game.haul.cargo
		water_seen = game.haul.cargo_wet
		art.fill(barrow,load_seen,game.haul,water_seen,true)
	for line in lines:
		if check_support and line.pending:
			line.broken = not supported(line.path)
			line.pending = false
	if driver.line:
		if driver.line.broken: driver.leave()
		else: driver.input_tick()
	simulate(dt)
	check_support = dirty
	dirty = false

func draw_hud(h):
	if not game.haul.available(): return
	var key = "["+game.keys.key(KEY_F3)+"] "
	var text = ""
	var line = nearby()
	var switch = "["+game.keys.key(KEY_F7)+"] "
	if branching:
		text = key+Loc.t("분기 종점")+"   "+summary+"   ["+game.keys.key(game.keys.CANCEL)+"] "+Loc.t("취소")
	elif start!=null:
		text = key+Loc.t("종점")+"   ["+game.keys.key(KEY_F4)+"] "+Loc.t("경유점")+"   "+summary+"   ["+game.keys.key(game.keys.CANCEL)+"] "+Loc.t("취소")
	elif line and line.wreck and not line.broken:
		text = switch+Loc.t("탈선 광차 복구")
	elif line and stop_at(game.player.position)!=line:
		text = switch+Loc.t("방향 전환") if line.direction==0 and line.t==0 else Loc.t("출발역으로 광차를 먼저 호출하세요")
	elif line:
		if line.broken: text = Loc.t("레일 지반 손상")
		elif line.wait_time>0: text = Loc.t("충돌 회복 중")
		elif line.direction!=0: text = Loc.t("광차 운행 중") if line.load!=Vector2i.ZERO else Loc.t("빈 광차 이동 중")
		else:
			var here = (game.player.position.distance_to(line.a)<game.player.position.distance_to(line.b))==(line.t<0.5)
			text = key+Loc.t("광차 발송" if here else "광차 호출")
		if driver.here(line) and not pushing: text += "   ["+game.keys.key(KEY_F8)+"] "+Loc.t("광차 탑승")
		if line.branch: text += "   "+Loc.t("본선" if line.path==line.main else "분기선")
		if line.direction==0 and line.t==0:
			text += "   "+switch+Loc.t("방향 전환" if line.branch else "분기 설치")
		text += "   ["+game.keys.key(KEY_F4)+"] "+Loc.t("레일 회수")
	elif pushing:
		text = "["+game.keys.key(KEY_F2)+"] "+Loc.t("손수레 주차")+"   "+key+Loc.t("레일 설치")
		if blocked: text = Loc.t("진행 불가")+"   "+text
	elif parked or game.haul.cargo!=Vector2i.ZERO or game.haul.target!=null:
		if parked and not in_reach() and game.haul.cargo!=Vector2i.ZERO:
			var offset = game.player.to_local(barrow.body.position)
			var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(offset.x,-offset.z)*4/PI),8)]
			text = arrow+"  "+Loc.t("손수레 %.0fm")%offset.length()
		elif game.haul.cart_target()!=null:
			text = Loc.t("삽질하면 손수레에 바로 싣기")+"   ["+game.keys.key(KEY_F2)+"] "+Loc.t("손수레 밀기")
		else: text = "["+game.keys.key(KEY_F2)+"] "+Loc.t("손수레 밀기")+"   "+key+Loc.t("레일 설치")
	if text.is_empty(): return
	var width = minf(660,h.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+34)
	h.draw_style_box(h.panel,Rect2(640-width/2,490,width,34))
	var tint = "ffd98b"
	if start!=null: tint = "86f2c4" if valid_end and preview.visible else "ff9585"
	h.fit_caption(656-width/2,513,width-32,text,tint,16)
