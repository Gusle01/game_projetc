extends RefCounted

var game
const TIMBER = "985736"
const BRASS = "ffbd65"
const IRON = "344857"

func part(root,x,y,z,w,h,d,tint,glow=0.0):
	var mesh = game.box(root,Vector3(x,y,z),Vector3(w,h,d),tint)
	if glow>0:
		mesh.material_override.emission_enabled = true
		mesh.material_override.emission = Color(tint)*glow
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func make(item,preview=false):
	var root = Node3D.new()
	root.rotation.y = item.angle
	match item.kind:
		0:
			part(root,0,0.5,0,0.1,1,0.1,TIMBER)
			for h in [0.1,0.83,0.98]: part(root,0,h,0,0.21,0.09,0.21,IRON)
			var flame = part(root,0,1.23,0,0.2,0.42,0.2,"ff8229",2)
			flame.name = "Flame"
			if not preview:
				flame.mesh = QuadMesh.new()
				flame.mesh.size = Vector2(0.36,0.55)
				flame.material_override = ShaderMaterial.new()
				flame.material_override.shader = preload("res://torch.gdshader")
		1:
			part(root,0,0.54,0,0.12,1.08,0.12,IRON)
			part(root,0,0.06,0,0.54,0.12,0.47,IRON)
			part(root,0,1.24,0,0.34,0.48,0.34,"b5faff",1.6)
			for h in [0.98,1.51]: part(root,0,h,0,0.57,0.1,0.57,BRASS)
			for x in [-0.2,0.2]:
				for z in [-0.2,0.2]: part(root,x,1.25,z,0.055,0.55,0.055,IRON)
			part(root,0,1.61,0,0.37,0.13,0.37,IRON)
		2:
			for j in 6: part(root,0,0.075,(j-2.5)*0.3,1.8,0.15,0.29,TIMBER if j%2 else "bc7944")
			for side in [-1,1]:
				part(root,side*0.68,0.16,0,0.09,0.03,1.8,BRASS)
		3:
			part(root,0,0.39,0,1.04,0.76,0.71,"217580")
			for x in [-0.41,0.41]: part(root,x,0.4,0,0.11,0.81,0.76,IRON)
			part(root,0,0.65,0,1.1,0.08,0.77,BRASS)
			part(root,0,0.56,0.4,0.18,0.27,0.07,"a8ffef",0.45)
		4:
			part(root,0,0.61,0,0.12,1.22,0.14,TIMBER)
			part(root,0,1.31,0,1.56,0.56,0.12,"db9247")
			part(root,0,1.31,0.068,1.47,0.47,0.03,"263b43")
			if not preview:
				var label = Label3D.new()
				root.add_child(label)
				label.name = "Note"
				label.position = Vector3(0,1.31,0.092)
				label.pixel_size = 0.003
				label.font_size = 45
				label.modulate = Color("ffebbb")
				label.text = item.note
		5:
			for side in [-1,1]:
				part(root,side*0.43,0.65,0,0.09,1.6,1.65,"247b76").rotate_z(side*0.56)
				part(root,side*0.43,0.65,0.8,0.14,1.65,0.13,BRASS).rotate_z(side*0.56)
			part(root,0,1.32,0,0.15,0.15,1.83,TIMBER)
			part(root,0,0.09,0,1.33,0.18,1.6,"71382e")
			part(root,0,0.21,-0.43,0.95,0.16,0.43,"fdd599")
			part(root,0,0.98,0.8,0.2,0.24,0.2,"ffd37b",1.35)
		6:
			for side in [-1,1]:
				part(root,side*0.76,1.15,0,0.18,2.3,0.24,TIMBER)
				part(root,side*0.54,1.96,0,0.14,0.73,0.2,"d48a4e").rotate_z(side*0.73)
				for h in [0.17,1.64,2.15]: part(root,side*0.76,h,0,0.24,0.12,0.3,IRON)
			part(root,0,2.36,0,1.92,0.2,0.27,"c28246")
		7:
			for j in 4: part(root,0,0.11+j*0.19,0,1.26,0.17,0.52,TIMBER if j%2 else "ce8855").rotate_y(j*0.09)
			for x in [-0.38,0.38]: part(root,x,0.39,0,0.09,0.82,0.7,IRON)
		8,9,10,11,12:
			machine(root,item.kind)
	# Placement ghosts keep their unshaded red/green preview materials.
	if not preview:
		for board in root.get_children():
			if not board is MeshInstance3D or not board.mesh is BoxMesh: continue
			var color = board.material_override.albedo_color
			if color.to_html(false) not in [TIMBER,"bc7944","db9247","d48a4e","c28246","ce8855"]: continue
			var mat = ShaderMaterial.new()
			mat.shader = preload("res://timber.gdshader")
			mat.set_shader_parameter("tint",color)
			mat.set_shader_parameter("grain_map",preload("res://geology.res"))
			mat.set_shader_parameter("grain_axis",board.mesh.size.max_axis_index())
			board.material_override = mat
	return root

func drum(root,p,r,length,tint):
	var node = part(root,p.x,p.y,p.z,1,1,1,tint)
	var shape = CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = length
	shape.radial_segments = 20
	node.mesh = shape
	node.rotation.x = PI/2
	node.material_override.metallic = 0.54
	return node

func machine(root,kind):
	var size = game.building.SIZE[kind]
	var w = size.x
	var z = size.z*0.5
	var amber = "e49a32"
	var teal = "258b96"
	var dark = "15242e"
	part(root,0,0.06,0,w,0.12,size.z,IRON)
	match kind:
		8:
			part(root,0,0.38,0,w*0.83,0.54,0.65,dark)
			part(root,0,0.72,0,w*0.87,0.17,0.69,amber)
			for x in [-0.55,0.55]:
				for side in [-1,1]: part(root,x,0.47,side*0.36,0.062,0.85,0.06,IRON)
				part(root,x,0.905,0,0.065,0.062,0.78,IRON)
			for i in 6: part(root,-0.19,0.21+i*0.068,0.34,0.48,0.024,0.032,"687884")
			part(root,0.29,0.4,0.34,0.31,0.35,0.05,amber)
			drum(root,Vector3(0.29,0.46,0.38),0.095,0.06,dark)
			part(root,0.29,0.46,0.417,0.014,0.13,0.01,"fff4ce").rotate_z(-0.53)
		9:
			drum(root,Vector3(0,0.41,-0.05),0.265,0.56,teal)
			for i in 5: drum(root,Vector3(0,0.41,-0.3+i*0.085),0.285,0.025,IRON)
			drum(root,Vector3(0,0.41,0.22),0.31,0.17,amber)
			drum(root,Vector3(0,0.41,0.345),0.146,0.13,IRON)
			drum(root,Vector3(0,0.41,0.415),0.099,0.02,dark)
			part(root,0,0.73,0,0.35,0.14,0.26,teal)
		10:
			part(root,0,0.17,0,0.5,0.16,0.49,teal)
			for i in 6: part(root,-0.195+i*0.078,0.258,0,0.04,0.021,0.39,dark)
			for side in [-1,1]: part(root,side*0.26,0.16,0,0.04,0.24,0.55,BRASS)
		11:
			for x in [-0.39,0.39]: part(root,x,0.42,0,0.065,0.8,0.18,IRON)
			drum(root,Vector3(0,0.75,0),0.51,0.48,amber)
			drum(root,Vector3(0,0.75,0.24),0.45,0.04,dark)
			var rotor = drum(root,Vector3(0,0.75,0.285),0.11,0.09,IRON)
			rotor.name = "Rotor"
			rotor.rotation = Vector3.ZERO
			rotor.mesh = SphereMesh.new()
			rotor.mesh.radius = 0.11
			rotor.mesh.height = 0.22
			for i in 6:
				var angle = i*TAU/6
				var blade = part(rotor,cos(angle)*0.24,sin(angle)*0.24,0,0.34,0.11,0.046,"9ab6bc")
				blade.rotation.z = angle+0.23
			for i in 5:
				var x = (i-2)*0.16
				part(root,x,0.75,0.4,0.018,2*sqrt(0.21-x*x),0.018,IRON)
		12:
			part(root,0,0.83,0,0.073,1.6,0.073,IRON)
			for side in [-1,1]:
				part(root,side*0.17,0.48,0,0.043,0.94,0.045,amber).rotate_z(side*0.39)
			part(root,0,1.64,0,0.83,0.47,0.19,amber)
			part(root,0,1.64,0.1,0.74,0.38,0.05,dark)
			part(root,0,1.64,0.134,0.66,0.31,0.03,"bbebff",2.4).name = "Panel"
	part(root,0,size.y-0.058,z,0.14,0.056,0.044,"63ffd4",1.5).name = "Indicator"
