extends "res://specimen.gd"

var station
var lens = ShaderMaterial.new()
var seated = false
var points = PackedVector3Array()

func prepare(g,lot):
	setup(g,lot.kind,lot.stage)
	set_finish(float(lot.metal)/lot.mass,[0.0,0.18,0.98,1.0][lot.stage])
	tooltip_text = ""
	custom_minimum_size = Vector2(336,256)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	vp.size = Vector2i(1008,768)
	station = preload("res://bench_station.gd").new()
	vp.add_child(station)
	station.build(g,Vector2i(lot.mass,lot.metal))
	station.display.font_size = 63
	lens.shader = preload("res://loupe.gdshader")
	lens.set_shader_parameter("aspect",336.0/256)
	get_child(1).material = lens
	for light in vp.get_children():
		if light is DirectionalLight3D and light.light_energy>1:
			light.light_energy = 1.6
			light.shadow_enabled = g.graphics.quality>0
			light.directional_shadow_max_distance = 2
			light.shadow_normal_bias = 0.18
	# Find the lowest vertex after rotation, including secondary crystals.
	for obj in pivot.get_children(): collect(obj,Transform3D.IDENTITY)
	var radius = 0.0
	for point in points: radius = maxf(radius,point.length())
	pivot.scale = Vector3.ONE*(0.126/maxf(radius,0.01))
	extent = 0.55
	camera.position = station.SCALE+Vector3(0,0.65,0.47)
	camera.look_at(station.SCALE+Vector3.UP*0.045)
	if quiet or lot.stage>0: place(1.0)
	else: create_tween().tween_method(place,0.0,1.0,1.05)

func collect(obj,base):
	var pose = base*obj.transform
	if obj is MeshInstance3D:
		for i in obj.mesh.get_surface_count():
			points.append_array(pose*obj.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	for child in obj.get_children(): collect(child,pose)

func height():
	var low = 0.0
	var axis = pivot.basis.transposed()*Vector3.UP
	for point in points: low = minf(low,axis.dot(point))
	return -0.038+station.pan.position.y-low

func place(t):
	var reach = smoothstep(0.0,0.63,t)
	var release = smoothstep(0.63,1.0,t)
	station.pan.position.y = -0.008*smoothstep(0.62,0.73,t)
	pivot.position = station.SCALE+Vector3(-0.38*(1-reach),height()+0.1*sin(reach*PI),0)
	station.on_scale = t>=0.68
	station.display.text = "%d g" % (station.grams if station.on_scale else 0)
	for hand in station.hands:
		var side = hand[4]
		var grip = pivot.position+Vector3(side*0.104,0,0.055)
		station.hold(hand,grip+Vector3(side*0.3,0.04,0.36)*release,Basis.from_euler(Vector3(0.42,side*0.64,side*0.36)))
	seated = t>=1.0
	refresh()

func refresh():
	if seated: pivot.position.y = height()
	super.refresh()

func _gui_input(event):
	if event is InputEventMouseMotion: lens.set_shader_parameter("lens",event.position/size)
	super._gui_input(event)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("102632"))
