extends "res://specimen.gd"

signal piece_chosen(index)
var press_point = Vector2.INF
var markers = []
var lens = ShaderMaterial.new()
var hammer = Node3D.new()
var stream = Node3D.new()
var fragments = []
var home = []
var rock

func prepare(g,kind,lot):
	setup(g,kind)
	rock = pivot.get_child(0)
	finish.set_shader_parameter("grade",float(lot.grade))
	custom_minimum_size = Vector2(292,292)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vp.size = Vector2i(876,876)
	lens.shader = preload("res://loupe.gdshader")
	get_child(1).material = lens
	vp.add_child(stream)
	stream.hide()
	var water = StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color("91d8f092")
	water.roughness = 0.12
	for i in 15:
		var bead = MeshInstance3D.new()
		bead.mesh = SphereMesh.new()
		bead.mesh.radial_segments = 8
		bead.mesh.rings = 4
		bead.material_override = water
		stream.add_child(bead)
	vp.add_child(hammer)
	hammer.hide()
	# Local origin is the bottom face of the striking head.
	for spec in [[Vector3(0,0.071,0),Vector3(0.094,0.126,0.10),"495359"],
			[Vector3(0,0.012,0),Vector3(0.108,0.024,0.113),"bac8c9"],
			[Vector3(0,0.136,0),Vector3(0.086,0.019,0.092),"a4a6a3"],
			[Vector3(0.21,0.072,0),Vector3(0.345,0.039,0.043),"995832"],
			[Vector3(0.067,0.072,0),Vector3(0.043,0.052,0.055),"c09058"]]:
		var obj = MeshInstance3D.new()
		obj.mesh = BoxMesh.new()
		obj.mesh.size = spec[1]
		obj.position = spec[0]
		hammer.add_child(obj)
		obj.material_override = StandardMaterial3D.new()
		obj.material_override.albedo_color = Color(spec[2])
		g.refinery.art.finish(obj,0.08 if spec[2]=="995832" else 0.8,spec[1]*0.5)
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
	for i in markers.size():
		var chip = fragments[i]
		var p = chip.global_transform*chip.mesh.get_aabb().get_center()
		var pixel = camera.unproject_position(p)/Vector2(vp.size)*size
		markers[i].position = pixel-Vector2(12,12)
		markers[i].visible = Rect2(Vector2.ZERO,size).has_point(pixel) and not lens.get_shader_parameter("active")

func _gui_input(event):
	if not fragments.is_empty() and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: press_point = Vector2.INF if event.double_click else event.position
		elif press_point.distance_to(event.position)<4:
			var picked = piece_at(event.position)
			if picked>=0: piece_chosen.emit(picked)

	if event is InputEventMouseMotion:
		lens.set_shader_parameter("lens",event.position/size)
	super._gui_input(event)

func rinse(t):
	stream.visible = t<1.0
	var x = 0.125*sin(TAU*(t-0.5))
	var flow = smoothstep(0.0,0.11,t)*(1.0-smoothstep(0.73,1.0,t))
	for i in stream.get_child_count():
		var bead = stream.get_child(i)
		if i<3:
			bead.position = Vector3(x+(i-1)*0.012,0.30,0.20)
			bead.scale = Vector3(0.018,0.45,0.018)*flow
		else:
			var u = fmod(t*3.0+0.39*i,1.0)
			bead.position = Vector3(x+sin(i*4.0)*u*0.14,0.09+0.37*u-0.64*u*u,0.22+0.055*u)
			bead.scale = Vector3.ONE*(0.014+0.009*sin(i))*flow
	refresh()

func strike_pose(t):
	hammer.visible = t<1.0
	var drive = smoothstep(0.03,0.61,t)-smoothstep(0.63,1.0,t)
	hammer.rotation = Vector3(0.19,-0.45,lerpf(-0.98,-0.12,drive))
	hammer.position = Vector3(0.16-0.13*drive,0.44-0.35*drive,0.31)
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
	pivot.rotation = Vector3.ZERO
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
	else: create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(spread,0.0,1.0,0.38)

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
