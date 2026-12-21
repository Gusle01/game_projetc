extends RefCounted

var units = []
var bodies = []
var readout
var bar
var tray = MultiMeshInstance3D.new()
var heat
var fire
var gears = []
var treads = []
var rim
var bath
var streams = []
var casting
var pour
var showpiece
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
			1: crusher(g,unit)
			2: washer(g,unit)
			3: furnace(g,unit)
	showpiece = preload("res://mill_sequence.gd").new()
	g.menu.add_child(showpiece)
	showpiece.setup(g)
	bar = part(g,units[0],Vector3(0,1.31,0),Vector3(0.48,0.15,0.22),"ce7549",0.78)
	bar.mesh = g.deposits.ingot()
	bar.position.y = 1.328
	bar.material_override.set_shader_parameter("extent",Vector3(0.215,0.093,0.145))
	units[0].add_child(tray)
	tray.multimesh = MultiMesh.new()
	tray.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	tray.multimesh.mesh = g.deposits.nugget(0)
	tray.multimesh.instance_count = 17
	for j in 17:
		var radius = sqrt(j)*0.062
		var offset = Vector3(radius*cos(j*2.4),1.30+0.095*(1.0-radius*4.0),radius*sin(j*2.4))
		var pose = Basis.from_euler(Vector3(sin(j),j*2.3,j*0.6)).scaled(Vector3.ONE*0.32)
		tray.multimesh.set_instance_transform(j,Transform3D(pose,offset))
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
	tray.visible = not lot.is_empty() and lot.stage in [1,2]
	if tray.visible:
		var ore = g.deposits.loot_model(lot.kind)
		tray.multimesh.mesh = ore.mesh
		tray.material_override = ore.material_override.duplicate()
		tray.material_override.set_shader_parameter("purity",float(lot.metal)/lot.mass)
		tray.material_override.set_shader_parameter("cleaned",0.18 if lot.stage==1 else 0.98)
		ore.free()
	if bar.visible: bar.material_override.set_shader_parameter("tint",Color(g.Catalog.COLORS[lot.kind]))
	heat.set_shader_parameter("heat",0.36 if bar.visible else 0.0)
	heat.set_shader_parameter("alloy",Color("40251b"))
	fire.light_energy = 0.78
	fire.visible = bar.visible

func flow(obj,hot=false,window=false):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://mill_flow.gdshader")
	mat.set_shader_parameter("grain",preload("res://geology.res"))
	mat.set_shader_parameter("liquid_metal",hot)
	mat.set_shader_parameter("window",window)
	obj.material_override = mat
	return mat

func roller(parent,p,r,depth,tint):
	var wheel = drum(parent,p,r,r,depth,tint)
	wheel.rotation.x = PI/2
	return wheel

func crusher(g,u):
	part(g,u,Vector3(0,1.41,-0.08),Vector3(0.86,0.87,0.62),"bb5121")
	part(g,u,Vector3(0,1.49,0.24),Vector3(0.76,0.66,0.04),"1d2529")
	for side in [-1,1]:
		var gear = Node3D.new()
		u.add_child(gear)
		gear.position = Vector3(side*0.174,1.46,0.35)
		gears.append(gear)
		roller(gear,Vector3.ZERO,0.142,0.185,"506074")
		roller(gear,Vector3.BACK*0.099,0.095,0.024,"bc7943")
		roller(gear,Vector3.BACK*0.118,0.043,0.03,"b2c0bd").mesh.radial_segments = 6
		for j in 12:
			var a = j*TAU/12
			var tooth = Vector3(0.15*cos(a),0.15*sin(a),0)
			part(g,gear,tooth,Vector3(0.05,0.04,0.18),"abb4b4").rotation.z = a
		part(g,u,Vector3(side*0.228,1.745,0.34),Vector3(0.39,0.055,0.20),"dc8127").rotation.z = side*0.54
		part(g,u,Vector3(side*0.245,1.155,0.35),Vector3(0.038,0.18,0.29),"85969e")
	part(g,u,Vector3(0,1.04,0.36),Vector3(0.53,0.047,0.29),"41515c")
	for j in 7:
		part(g,u,Vector3(j*0.102-0.306,1.235,0.38),Vector3(0.056,0.06,0.04),"edab2d").rotation.z = -0.50
	# The conveyor is installed with the crusher, just above the scale.
	for x in [0.25,1.49]:
		part(g,u,Vector3(x,1.50,-0.16),Vector3(0.08,1.04,0.095),"525d64")
		roller(u,Vector3(x,1.985,0.24),0.113,0.38,"39434e")
		roller(u,Vector3(x,1.985,0.445),0.063,0.035,"d79032")
	part(g,u,Vector3(0.87,1.986,0.24),Vector3(1.25,0.195,0.36),"1c292c")
	part(g,u,Vector3(0.87,1.99,0.435),Vector3(1.23,0.079,0.025),"d27e25")
	for i in 16:
		treads.append(part(g,u,Vector3(0.25+i*0.08,2.09,0.24),Vector3(0.068,0.026,0.36),"384348"))

func washer(g,u):
	part(g,u,Vector3(0,1.09,0),Vector3(1.09,0.23,0.7),"207b83")
	var axis = Vector3(0,1.52,0)
	roller(u,axis,0.401,0.78,"357e81")
	roller(u,axis+Vector3.BACK*0.375,0.423,0.08,"c9d3ca")
	bath = flow(roller(u,axis+Vector3.BACK*0.417,0.343,0.018,"164657"),false,true)
	rim = Node3D.new()
	u.add_child(rim)
	rim.position = axis+Vector3.BACK*0.43
	for j in 16:
		var a = j*TAU/16
		var d = Vector3(cos(a),sin(a),0)
		roller(rim,d*0.376,0.019,0.045,"718791")
		if j%4==0:
			part(g,rim,d*0.296,Vector3(0.097,0.035,0.04),"dd9040").rotation.z = a
	for side in [-1,1]:
		var x = side*0.49
		drum(u,Vector3(x,1.6,0.05),0.038,0.038,0.85,"ac6034")
		drum(u,Vector3(x,1.98,0.05),0.057,0.057,0.075,"dcc887")
		roller(u,Vector3(x,1.63,0.182),0.06,0.27,"8c5d3b")
		roller(u,Vector3(x,1.63,0.326),0.046,0.025,"233339")
		part(g,u,Vector3(x,1.167,0.35),Vector3(0.175,0.08,0.235),"3a454c")
		var stream = drum(u,Vector3(x,1.40,0.355),0.026,0.019,0.398,"56c1d0")
		flow(stream)
		stream.hide()
		streams.append(stream)
	drum(u,Vector3(0,2.02,0.05),0.039,0.039,1.055,"ab623a").rotation.z = PI/2

func furnace(g,u):
	drum(u,Vector3(0,1.54,-0.108),0.475,0.42,1.13,"813824")
	for y in [1.04,1.82,2.11]: drum(u,Vector3(0,y,-0.108),0.486,0.486,0.09,"384753")
	drum(u,Vector3(0,3.28,-0.15),0.16,0.16,2.3,"343f48")
	for y in [2.42,3.6,4.16]:
		drum(u,Vector3(0,y,-0.15),0.181,0.181,0.08,"87705a")
	part(g,u,Vector3(0,1.60,0.31),Vector3(0.71,0.56,0.155),"323239")
	var crucible = part(g,u,Vector3(0,1.58,0.398),Vector3(0.59,0.39,0.038),"fa7024")
	heat = flow(crucible,true)
	heat.set_shader_parameter("hearth",true)
	for x in [-0.25,-0.15,0.15,0.25]:
		part(g,u,Vector3(x,1.596,0.43),Vector3(0.024,0.425,0.045),"302b26")
	for side in [-1,1]:
		for y in [1.387,1.56,1.73]:
			roller(u,Vector3(side*0.32,y,0.40),0.019,0.04,"b69f80")
		part(g,u,Vector3(side*0.268,1.046,0.45),Vector3(0.046,0.14,0.29),"34383d")
	for z in [0.319,0.58]:
		part(g,u,Vector3(0,1.046,z),Vector3(0.52,0.14,0.032),"4c555c")
	part(g,u,Vector3(0,0.996,0.45),Vector3(0.52,0.045,0.28),"24272c")
	roller(u,Vector3(0,1.335,0.392),0.065,0.175,"48352e")
	pour = drum(u,Vector3(0,1.18,0.473),0.035,0.026,0.285,"ffb430")
	flow(pour,true)
	pour.hide()
	casting = part(g,u,Vector3(0,1.061,0.449),Vector3(0.49,0.093,0.224),"ce7549")
	casting.mesh = g.deposits.ingot()
	flow(casting,true)
	casting.hide()
	fire = OmniLight3D.new()
	u.add_child(fire)
	fire.position = Vector3(0,1.57,0.78)
	fire.omni_range = 2.4
	fire.light_color = Color("ff792c")
