extends "res://specimen.gd"

signal piece_chosen(index)
signal placed
var seated = false
var placing = false

func place():
	placing = false
	seated = true
	pivot.position = Vector3.UP*(station.depth-0.097)
	station.rest()
	refresh()
	placed.emit()

func carry(pos):
	pivot.position = pos
	for hand in station.hands:
		var side = hand[4]
		station.hold(hand,pos+Vector3(side*station.width,0.004,0.01),Basis.from_euler(Vector3(-0.21,side*0.54,side*0.18)))
	refresh()

var press_point = Vector2.INF
var markers = []
var lens = ShaderMaterial.new()
var hammer = Node3D.new()
var stream = Node3D.new()
var fragments = []
var home = []
var rock
var station
var moving = false
var initial_rotation
var unwashed
var clean_fraction

func prepare(g,kind,lot):
	setup(g,kind)
	unwashed = float(lot.raw.y)/lot.raw.x
	clean_fraction = float(lot.raw.y)/(lot.raw.x-lot.mud)
	rock = pivot.get_child(0)
	finish.set_shader_parameter("grade",float(lot.grade))
	custom_minimum_size = Vector2(576,360)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vp.size = Vector2i(1152,720)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(0,0.87,0.76)
	camera.look_at(Vector3.ZERO)
	station = preload("res://bench_station.gd").new()
	vp.add_child(station)
	station.build(g,lot.raw)
	gravel_mesh = g.deposits.nugget(139)
	station.make_tools()
	station.grams -= lot.mud
	var scale_factor = 0.206/rock.mesh.get_aabb().get_longest_axis_size()
	pivot.scale = Vector3.ONE*scale_factor
	station.width = clampf(rock.mesh.get_aabb().size.x*scale_factor*0.43,0.05,0.087)
	station.depth = clampf(rock.mesh.get_aabb().size.y*scale_factor*0.5,0.085,0.115)
	seated = quiet
	if seated: pivot.position.y = station.depth-0.097
	else: carry(Vector3(0.145,0.082,0.20))
	for light in vp.get_children():
		if light is DirectionalLight3D and light.light_energy>1.0:
			light.shadow_enabled = not quiet and g.graphics.quality>0
			light.directional_shadow_max_distance = 3.0
			light.shadow_bias = 0.018
			light.shadow_normal_bias = 0.26
			light.light_energy = 1.85
	lens.shader = preload("res://loupe.gdshader")
	get_child(1).material = lens
	vp.add_child(stream)
	stream.hide()
	var water = StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color("91d8f092")
	water.roughness = 0.12
	for i in 31:
		var bead = MeshInstance3D.new()
		bead.mesh = SphereMesh.new()
		bead.mesh.radial_segments = 8
		bead.mesh.rings = 4
		bead.material_override = water
		stream.add_child(bead)
	vp.add_child(hammer)
	hammer.hide()
	# Local origin is the bottom face of the striking head.
	for spec in [[0.073,0.11,0.052,0.054,"495359"],
			[0.012,0.024,0.054,0.046,"bac8c9"],
			[0.134,0.018,0.044,0.052,"a4a6a3"]]:
		var head = g.tool.tube(hammer,Vector3.UP*spec[0],spec[1],spec[2],spec[3],spec[4])
		head.mesh.radial_segments = 8
		g.refinery.art.finish(head,0.84,Vector3(0.053,spec[1]*0.5,0.053))
	var shaft = g.tool.tube(hammer,Vector3(0.205,0.072,0),0.368,0.020,0.024,"995832")
	shaft.rotation.z = -PI/2
	var oak = preload("res://nature/weathered_brown_planks.res").duplicate()
	oak.uv1_triplanar = false
	oak.uv1_scale = Vector3(0.22,0.56,1)
	oak.albedo_color = Color("cd975e")
	shaft.material_override = oak
	for end in [0.066,0.355,0.376]:
		var band = g.tool.tube(hammer,Vector3(end,0.072,0),0.014,0.025,0.025,"86745b")
		band.rotation.z = -PI/2
	refresh()

func piece_at(point):
	var pixel = point/size*Vector2(vp.size)
	var origin = camera.project_ray_origin(pixel)
	var ray = camera.project_ray_normal(pixel)
	var nearest = INF
	var found = -1
	for i in fragments.size():
		var chip = fragments[i]
		var local = chip.global_transform.affine_inverse()
		var from = local*origin
		var dir = local.basis*ray
		var mesh = chip.mesh.get_faces()
		for j in range(0,mesh.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(from,dir,mesh[j],mesh[j+1],mesh[j+2])
			if hit==null: continue
			var d = origin.distance_squared_to(chip.global_transform*hit)
			if d<nearest:
				nearest = d
				found = i
	return found

func refresh():
	super.refresh()
	camera.fov = 40.0/zoom
	for i in markers.size():
		var chip = fragments[i]
		var p = chip.global_transform*chip.mesh.get_aabb().get_center()
		var pixel = camera.unproject_position(p)/Vector2(vp.size)*size
		markers[i].position = pixel-Vector2(12,12)
		markers[i].visible = Rect2(Vector2.ZERO,size).has_point(pixel) and not lens.get_shader_parameter("active")

func _gui_input(event):
	if moving: return
	if not seated and event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return
	if not seated and not lens.get_shader_parameter("active"):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			var center = camera.unproject_position(pivot.position)/Vector2(vp.size)*size
			if event.pressed and center.distance_to(event.position)<65:
				placing = true
			elif not event.pressed and placing:
				placing = false
				var pad = camera.unproject_position(Vector3.UP*(station.depth-0.097))/Vector2(vp.size)*size
				if pad.distance_to(event.position)<80: place()
				else: carry(Vector3(0.145,0.082,0.20))
			accept_event()
			return
		elif placing and event is InputEventMouseMotion:
			var pt = event.position/size*Vector2(vp.size)
			var hit = Plane(Vector3.UP,0.063).intersects_ray(camera.project_ray_origin(pt),camera.project_ray_normal(pt))
			if hit!=null: carry(Vector3(clampf(hit.x,-0.22,0.22),0.063,clampf(hit.z,-0.12,0.25)))
			accept_event()
			return
	if not fragments.is_empty() and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: press_point = Vector2.INF if event.double_click else event.position
		elif press_point.distance_to(event.position)<4:
			var picked = piece_at(event.position)
			if picked>=0: piece_chosen.emit(picked)

	if event is InputEventMouseMotion:
		lens.set_shader_parameter("lens",event.position/size)
	super._gui_input(event)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("0e232a"))

func begin_motion():
	moving = true
	zoom = 1.0
	initial_rotation = pivot.rotation
	refresh()

func rinse(t):
	pivot.rotation = initial_rotation
	station.wash(t,pivot)
	var clean = smoothstep(0.23,0.49,t)
	set_finish(lerpf(unwashed,clean_fraction,clean),0.94*clean)
	finish.set_shader_parameter("water",smoothstep(0.21,0.29,t)*(1.0-0.75*smoothstep(0.5,0.96,t)))
	var focus = smoothstep(0.03,0.24,t)-smoothstep(0.47,0.64,t)
	camera.position = Vector3(-0.32*focus,0.87-0.22*focus,0.76-0.20*focus)
	camera.look_at(Vector3.LEFT*0.37*focus)
	stream.visible = t>0.21 and t<0.69
	var flow = smoothstep(0.2,0.26,t)*(1.0-smoothstep(0.46,0.52,t))
	for i in stream.get_child_count():
		var bead = stream.get_child(i)
		if i>=15:
			var start = 0.445+0.011*(i-15)
			var age = (t-start)*4.6
			bead.visible = age>=0 and age<0.215
			if not bead.visible: continue
			var travel = smoothstep(0.47,0.66,start)
			var release = station.BASIN.lerp(station.SCALE,travel)
			release += Vector3(0.069*sin(i*4.1),0.099*sin(PI*travel)+0.025,0.088*cos(i))
			bead.position = release+Vector3(0.49*age*sin(PI*travel),-4.905*age*age,0)
			bead.scale = Vector3(0.011,0.015+0.074*age,0.011)
		elif i<3:
			bead.position = station.BASIN+Vector3((i-1)*0.01,0.143,0)
			bead.scale = Vector3(0.016,0.145,0.016)*flow
		else:
			var age = fmod(t*12.0+0.39*i,1.0)
			bead.position = station.BASIN+Vector3(sin(i*4.0)*age*0.15,0.08+0.14*age-0.25*age*age,0.115*age*cos(i))
			bead.scale = Vector3.ONE*0.012*flow
	refresh()

func strike_pose(t):
	var lift = smoothstep(0.0,0.32,t)
	var drive = pow(clampf((t-0.32)/0.29,0,1),2.0)
	var recoil = smoothstep(0.61,0.73,t)
	var lower = smoothstep(0.74,1.0,t)
	var up = lift-drive
	hammer.visible = t>0.0 and t<1.0
	hammer.rotation = Vector3(-0.12,-0.18,-0.15-0.71*up-0.29*recoil)
	var contact = station.set_chisel(t,hammer.visible)
	hammer.position = contact+Vector3(0.12*up,0.19*up+0.075*recoil,0.11*up)
	hammer.position += Vector3(0.07,-0.09,0.28)*(1.0-lift+lower)
	station.hammer_hand(hammer,smoothstep(0,0.12,t)*(1.0-smoothstep(0.88,1.0,t)))
	if t>=1.0: station.rest()
	refresh()

# Clip each triangle against a half space. On the second cut the first
# cut's cap is clipped as well, closing both exposed faces of each chip.
static func clip(faces,axis):
	var out = PackedVector3Array()
	var rim = []
	for i in range(0,faces.size(),3):
		var poly = []
		for j in 3:
			var a = faces[i+j]
			var b = faces[i+(j+1)%3]
			var da = a.dot(axis)
			var db = b.dot(axis)
			if da>=0: poly.append(a)
			if (da>=0)!=(db>=0):
				var cross_point = a.lerp(b,da/(da-db))
				poly.append(cross_point)
				if cross_point not in rim: rim.append(cross_point)
		for j in range(1,poly.size()-1):
			out.append_array(PackedVector3Array([poly[0],poly[j],poly[j+1]]))
	if rim.size()<3: return out
	var center = Vector3.ZERO
	for p in rim: center += p
	center /= rim.size()
	var u = Vector3.BACK
	var v = axis.cross(u)
	rim.sort_custom(func(a,b): return atan2((a-center).dot(v),(a-center).dot(u))<atan2((b-center).dot(v),(b-center).dot(u)))
	for j in rim.size():
		out.append_array(PackedVector3Array([center,rim[j-1],rim[j]]))
	return out

func split(parts):
	rock.hide()
	pivot.rotation = Vector3(-0.86,0,0)
	pivot.position.y = 0.028
	pivot.scale = Vector3.ONE*0.54
	zoom = 1.0
	extent = 1.05
	var faces = rock.mesh.get_faces()
	for i in 4:
		var x = -1 if i%2==0 else 1
		var y = 1 if i<2 else -1
		var cut = clip(clip(faces,Vector3.RIGHT*x),Vector3.UP*y)
		var surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		for j in range(0,cut.size(),3):
			var a = cut[j]
			var b = cut[j+1]
			var c = cut[j+2]
			if (b-a).cross(c-a).length_squared()<1e-14: continue
			for point in [a,b,c]: surface.add_vertex(point)
		surface.generate_normals()
		var chip = MeshInstance3D.new()
		chip.mesh = surface.commit()
		chip.material_override = finish.duplicate()
		chip.material_override.set_shader_parameter("purity",float(parts[i].y)/parts[i].x)
		chip.material_override.set_shader_parameter("split_face",true)
		chip.material_override.set_shader_parameter("crack",0.0)
		pivot.add_child(chip)
		fragments.append(chip)
		home.append(Vector3(x*0.125,y*0.096,0))
		var badge = Label.new()
		badge.text = ["A","B","C","D"][i]
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.custom_minimum_size = Vector2(24,24)
		badge.add_theme_font_size_override("font_size",16)
		badge.add_theme_constant_override("outline_size",6)
		badge.add_theme_color_override("font_outline_color",Color("061922"))
		add_child(badge)
		markers.append(badge)
	if quiet: spread(1.0)
	else: create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(spread,0.0,1.0,0.32)

func spread(t):
	for i in fragments.size():
		var chip = fragments[i]
		chip.position = home[i]*t
		chip.rotation = Vector3(-signf(home[i].y)*0.49,signf(home[i].x)*0.67,0.1*(i-1))*t
	refresh()

func highlight(mask,focus):
	for i in fragments.size():
		markers[i].modulate = Color("fff2c9") if mask & (1<<i) else Color("90a4af")
		var mat = fragments[i].material_override
		mat.set_shader_parameter("glow",0.56 if focus==i else 0.0)
		mat.set_shader_parameter("rejected",not bool(mask & (1<<i)) and focus!=i)
	refresh()

var sieve
var gravel_mesh

func start_sift():
	sieve = preload("res://hand_sieve.gd").new()
	vp.add_child(sieve)
	sieve.prepare(self,gravel_mesh)
	sift_pose(0.0)

func sift_pose(t):
	var grip = sieve.frame(t)
	camera.position = Vector3(0,0.87-0.1*grip,0.76-0.12*grip)
	camera.look_at(Vector3.UP*0.14*grip)
	var ease = smoothstep(0,0.12,t)-smoothstep(0.89,1,t)
	sieve.position.z = -0.95*(1-ease)
	sieve.position.y = 0.13*sin(PI*ease)
	pivot.transform = sieve.start_pose.interpolate_with(Transform3D.IDENTITY,ease)
	for i in fragments.size():
		var target = sieve.tray.transform*sieve.rests[i]
		# Interpolate both endpoints in the same coordinate space.
		var original = sieve.start_pose*sieve.chip_poses[i]
		fragments[i].transform = pivot.transform.affine_inverse()*original.interpolate_with(target,ease)
		if grip>0.96:
			var lag = TAU*8*t-0.37*i
			fragments[i].position += Vector3(-0.015*sin(lag),0.011*absf(sin(lag)),0)*sin(PI*t)
	refresh()
	for badge in markers: badge.hide()

func screened(parts):
	if sieve:
		camera.position = Vector3(0,0.87,0.76)
		camera.look_at(Vector3.ZERO)
		pivot.transform = sieve.start_pose
		for i in fragments.size(): fragments[i].transform = sieve.chip_poses[i]
		sieve.queue_free()
		sieve = null
		station.rest()
	for i in fragments.size():
		fragments[i].material_override.set_shader_parameter("purity",float(parts[i].y)/parts[i].x)
	refresh()
