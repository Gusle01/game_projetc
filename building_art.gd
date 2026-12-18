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
