extends Node3D

var tray = Node3D.new()
var grains = []
var station
var rests = []
var chip_poses = []
var start_pose
var seat = Vector3(0,-0.086,0)

func prepare(view,pebble):
	station = view.station
	start_pose = view.pivot.transform
	add_child(tray)
	var grid = MeshInstance3D.new()
	grid.mesh = PlaneMesh.new()
	grid.mesh.size = Vector2(0.416,0.364)
	grid.material_override = ShaderMaterial.new()
	grid.material_override.shader = preload("res://sieve_grid.gdshader")
	tray.add_child(grid)
	for side in [-1,1]:
		for along in [true,false]:
			var p = Vector3(0,0.035,0.182*side) if along else Vector3(0.208*side,0.035,0)
			var s = Vector3(0.432,0.072,0.016) if along else Vector3(0.016,0.072,0.364)
			station.block(tray,p,s,"38525a",0.63)
			s.y = 0.009
			station.block(tray,p+Vector3.UP*0.036,s*1.02,"d8aa60",0.76)
		for z in [-0.077,0.077]:
			station.block(tray,Vector3(0.241*side,0.045,z),Vector3(0.064,0.015,0.014),"a58756")
		var handle = station.tool.tube(tray,Vector3(side*0.268,0.045,0),0.18,0.018,0.018,"915e36")
		handle.rotation.x = PI/2
	for chip in view.fragments:
		chip_poses.append(chip.transform)
		var index = rests.size()
		var center = chip.mesh.get_aabb().get_center()
		var basis3 = Basis(Vector3.UP,0.34*index).scaled(Vector3.ONE*0.38)
		var bottom = INF
		for vertex in chip.mesh.get_faces(): bottom = minf(bottom,(basis3*vertex).y)
		var p = Vector3(0.089*(1 if index%2 else -1),-bottom,0.077*(1 if index>=2 else -1))
		rests.append(Transform3D(basis3,p-basis3*Vector3(center.x,0,center.z)))
	var gravel = StandardMaterial3D.new()
	gravel.albedo_color = Color("bf976e")
	gravel.roughness = 0.88
	var rng = RandomNumberGenerator.new()
	rng.seed = 1539
	for i in 56:
		var grain = MeshInstance3D.new()
		grain.mesh = pebble
		grain.material_override = gravel
		grain.scale = Vector3.ONE*rng.randf_range(0.018,0.036)
		grain.rotation = Vector3(i,2*i,i*0.7)
		add_child(grain)
		var cell = Vector3((rng.randi_range(0,21)-10.5)*0.416/24,0.006,(rng.randi_range(0,18)-9)*0.364/21)
		grains.append([grain,cell,0.23+0.49*i/56.0])

func frame(t):
	var grip = smoothstep(0,0.14,t)-smoothstep(0.86,1.0,t)
	var lift = smoothstep(0.1,0.26,t)-smoothstep(0.75,0.9,t)
	var shake = smoothstep(0.16,0.26,t)-smoothstep(0.7,0.79,t)
	var phase = TAU*8*t
	tray.position = seat+Vector3(0.052*shake*sin(phase),0.204*lift+0.011*shake*sin(2*phase),0.04*lift)
	tray.rotation = Vector3(0.095*lift,0.064*shake*sin(phase),0.115*shake*cos(phase))
	for hand in station.hands:
		var side = hand[4]
		var target = tray.transform*Vector3(side*0.268,0.046,0.008)
		var origin = Vector3(side*0.235,-0.025,0.31)
		var basis3 = Basis.from_euler(Vector3(0.42+grip*0.73,side*0.44*(1.0-grip),side*0.31*grip))
		station.hold(hand,origin.lerp(target,grip),tray.basis*basis3)
	for grain in grains:
		var age = (t-grain[2])*2.65
		var chip = grain[0]
		chip.visible = age<0.23
		if not chip.visible: continue
		if age<0:
			chip.position = tray.transform*(grain[1]+Vector3(0.009*sin(phase),0.014*absf(sin(phase)),0)*shake*clampf(-age*8,0,1))
		else:
			# Launch at the aperture with the tray's lateral velocity.
			var departure = TAU*8*grain[2]
			var v = 0.052*TAU*8/2.65*cos(departure)
			chip.position = grain[1]+Vector3(0.052*sin(departure)+v*age,0.118-4.905*age*age,0.04)
			chip.position.y = maxf(-0.089,chip.position.y)
	return grip
