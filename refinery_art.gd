extends RefCounted

var units = []
var bodies = []
var readout
var bar
var heat
var fire
const PAINT = preload("res://workshop/rusty_painted_metal.res")

func finish(obj,metal,extent):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://mill_metal.gdshader")
	mat.set_shader_parameter("paint",PAINT.albedo_texture)
	mat.set_shader_parameter("bump",PAINT.normal_texture)
	mat.set_shader_parameter("arm",PAINT.roughness_texture)
	mat.set_shader_parameter("grit",preload("res://geology.res"))
	mat.set_shader_parameter("tint",obj.material_override.albedo_color)
	mat.set_shader_parameter("metal",metal)
	mat.set_shader_parameter("extent",extent)
	obj.material_override = mat

func part(g,parent,p,size,tint,metal=0.55):
	var obj = g.box(parent,p,size,tint)
	if metal>0 and tint!="fa7024": finish(obj,metal,size*0.5)
	return obj

func drum(parent,p,bottom,top,height,tint):
	var obj = MeshInstance3D.new()
	obj.mesh = CylinderMesh.new()
	obj.mesh.bottom_radius = bottom
	obj.mesh.top_radius = top
	obj.mesh.height = height
	obj.material_override = StandardMaterial3D.new()
	obj.material_override.albedo_color = Color(tint)
	obj.material_override.metallic = 0.5
	obj.material_override.roughness = 0.43
	parent.add_child(obj)
	obj.position = p
	finish(obj,0.57,Vector3.ONE*10)
	return obj

func build(g):
	for i in 4:
		var unit = Node3D.new()
		g.lodge.room.add_child(unit)
		unit.position = Vector3(1.98+1.32*i,0,5.04)
		unit.rotation.y = PI
		units.append(unit)
		var body = StaticBody3D.new()
		unit.add_child(body)
		var collider = CollisionShape3D.new()
		collider.shape = BoxShape3D.new()
		collider.shape.size = Vector3(1.30,1.28,1.02)
		collider.position.y = 0.64
		body.add_child(collider)
		bodies.append(body)
		for x in [-0.5,0.5]:
			for z in [-0.36,0.36]:
				part(g,unit,Vector3(x,0.43,z),Vector3(0.09,0.86,0.09),"344551")
		part(g,unit,Vector3(0,0.27,0),Vector3(1.1,0.06,0.82),"4b585e")
		part(g,unit,Vector3(0,0.91,0),Vector3(1.3,0.12,1.0),"94623e",0).material_override = g.lodge.interior.surface(g,"ffdeb6",false,false,true)
		part(g,unit,Vector3(0,0.91,0.51),Vector3(1.3,0.08,0.03),"d59b45")
		for x in [-0.54,0.54]:
			drum(unit,Vector3(x,0.91,0.534),0.027,0.027,0.018,"453e35").rotation.x = PI/2
		# Steel splash guard, with a raised lip and fasteners.
		part(g,unit,Vector3(0,1.45,-0.535),Vector3(1.29,1.12,0.04),"435052")
		part(g,unit,Vector3(0,2.02,-0.52),Vector3(1.3,0.05,0.08),"a3a797")
		for x in [-0.56,0.56]:
			drum(unit,Vector3(x,1.92,-0.5),0.026,0.026,0.045,"c5c5bc").rotation.x = PI/2
		match i:
			0:
				part(g,unit,Vector3(0,1.07,0),Vector3(0.88,0.19,0.67),"c6d0ca")
				drum(unit,Vector3(0,1.2,0),0.32,0.38,0.07,"a1b5bb")
				part(g,unit,Vector3(0,1.07,0.35),Vector3(0.63,0.16,0.03),"0b2125")
				readout = Label3D.new()
				unit.add_child(readout)
				readout.position = Vector3(0,1.07,0.37)
				readout.pixel_size = 0.003
				readout.modulate = Color("75ffdb")
				readout.shaded = false
			1:
				part(g,unit,Vector3(0,1.37,0),Vector3(0.75,0.79,0.63),"b85722")
				drum(unit,Vector3(0,1.98,0),0.19,0.53,0.46,"8b9b9e")
				drum(unit,Vector3(0,2.216,0),0.47,0.47,0.015,"222a2e")
				for j in 6:
					part(g,unit,Vector3(j*0.11-0.275,1.75,0.327),Vector3(0.063,0.083,0.021),"ffc654").rotation.z = -0.44
				for x in [-0.18,0.18]:
					drum(unit,Vector3(x,1.52,0.34),0.16,0.16,0.1,"485764").rotation.x = PI/2
					drum(unit,Vector3(x,1.52,0.41),0.059,0.059,0.042,"c7c2a2").rotation.x = PI/2
				part(g,unit,Vector3(0,1.14,0.32),Vector3(0.53,0.2,0.13),"1f2832")
			2:
				part(g,unit,Vector3(0,1.09,0),Vector3(1.09,0.23,0.7),"207b83")
				var axis = Vector3(0,1.51,0)
				drum(unit,axis,0.38,0.38,0.78,"678888").rotation.x = PI/2
				for z in [-0.31,0.31]:
					drum(unit,axis+Vector3.BACK*z,0.415,0.415,0.08,"c9d3ca").rotation.x = PI/2
				drum(unit,axis+Vector3.BACK*0.4,0.31,0.31,0.03,"164657").rotation.x = PI/2
				for j in 3:
					part(g,unit,Vector3(0,1.40+j*0.09,0.424),Vector3(0.32,0.025,0.022),"60bfc4")
				for j in 8:
					var p = axis+Vector3(0.24*cos(j*PI/4),0.24*sin(j*PI/4),0.43)
					drum(unit,p,0.025,0.025,0.06,"91c7bf").rotation.x = PI/2
			3:
				drum(unit,Vector3(0,1.54,0),0.49,0.42,1.13,"783c28")
				for y in [1.04,1.82,2.11]: drum(unit,Vector3(0,y,0),0.5,0.5,0.09,"384753")
				drum(unit,Vector3(0,3.28,-0.15),0.16,0.16,2.3,"343f48")
				for y in [2.42,3.6,4.16]:
					drum(unit,Vector3(0,y,-0.15),0.181,0.181,0.08,"87705a")
				heat = part(g,unit,Vector3(0,1.52,0.45),Vector3(0.57,0.4,0.09),"fa7024").material_override
				fire = OmniLight3D.new()
				unit.add_child(fire)
				fire.position = Vector3(0,1.56,0.72)
				fire.omni_range = 2.45
				fire.light_color = Color("ff7d31")
				fire.light_energy = 1.7
				heat.emission = Color("ff7419")*3.5
				for x in range(-2,3):
					part(g,unit,Vector3(x*0.115,1.52,0.51),Vector3(0.038,0.43,0.05),"302a25")
	bar = part(g,units[0],Vector3(0,1.31,0),Vector3(0.48,0.15,0.22),"ce7549",0.78)
	update(g)

func update(g):
	if units.is_empty(): return
	var r = g.refinery
	for i in units.size():
		units[i].visible = i<r.installed
		bodies[i].collision_layer = 1 if units[i].visible else 0
	var lot = r.batch
	readout.text = "%d g" % (0 if lot.is_empty() else lot.mass)
	bar.visible = not lot.is_empty() and lot.stage==3
	if bar.visible: bar.material_override.set_shader_parameter("tint",Color(g.Catalog.COLORS[lot.kind]))
	heat.emission_enabled = bar.visible
	fire.visible = bar.visible
