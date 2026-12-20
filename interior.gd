extends RefCounted

var materials = {}
var windows = []
var keys = []

func surface(g,tint,vertical=false,plaster=false,polished=false):
	var key = [tint,vertical,plaster,polished]
	if materials.has(key): return materials[key]
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://interior.gdshader")
	mat.set_shader_parameter("planks",g.WOOD.albedo_texture)
	mat.set_shader_parameter("grain",g.WOOD.normal_texture)
	mat.set_shader_parameter("orm",g.WOOD.orm_texture)
	mat.set_shader_parameter("noise_map",preload("res://geology.res"))
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("vertical",vertical)
	mat.set_shader_parameter("plaster",plaster)
	mat.set_shader_parameter("polished",polished)
	materials[key] = mat
	return mat

func fixture(parent,lib,origin,scale,facing=0.0):
	var frame = Transform3D(Basis(Vector3.UP,facing),origin).scaled_local(scale)
	for id in lib.get_item_list():
		var node = MeshInstance3D.new()
		node.mesh = lib.get_item_mesh(id)
		node.transform = frame*lib.get_item_mesh_transform(id)
		parent.add_child(node)

func spot(room,origin,target,size,angle,color,energy):
	var lamp = SpotLight3D.new()
	room.add_child(lamp)
	lamp.position = origin
	lamp.look_at(room.to_global(target),Vector3.UP)
	lamp.spot_range = size
	lamp.spot_angle = angle
	lamp.spot_attenuation = 0.68
	lamp.spot_angle_attenuation = 0.7
	lamp.light_energy = energy
	lamp.light_color = Color(color)
	lamp.shadow_bias = 0.045
	lamp.shadow_normal_bias = 0.72
	lamp.shadow_blur = 1.65
	lamp.shadow_opacity = 0.83
	return lamp

func build(h):
	var g = h.game
	var room = h.room
	fixture(room,g.village.ENTRY,Vector3(0.03,0,5.74),Vector3(1.04,0.95,1),PI)
	for side in [-1,1]:
		for z in [-2,2]:
			var center = Vector3(3.2*side,4.47,z)
			fixture(room,g.village.PENDANT,center,Vector3.ONE*0.78)
			var bulb = OmniLight3D.new()
			room.add_child(bulb)
			bulb.position = center+Vector3.DOWN*1.13
			bulb.light_color = Color("ffcc96")
			bulb.light_energy = 0.52
			bulb.omni_range = 5.3
			var glass = g.box(room,center+Vector3.DOWN*1.042,Vector3(0.16,0.032,0.16),"fff2cd")
			glass.material_override.emission_enabled = true
			glass.material_override.emission = Color("ffd090")*2.0
			var pane = spot(room,Vector3(side*6.41,2.95,z),Vector3(side*1.4,0,z+1.1),7.9,43,"c0e0ff",1.0)
			pane.light_specular = 0.49
			windows.append(pane)
		for y in [0.21,3.97]:
			g.box(room,Vector3(0,y,side*5.73),Vector3(13.6,0.18,0.15),"ffffff").material_override = surface(g,"b89479")
	for i in 6:
		var x = (i-2.5)*2.0
		spot(room,Vector3(x,3.54,-4.23),Vector3(x,1.22,-4.0),3.3,25,"ffe2b0",1.7)
	keys.append(spot(room,Vector3(3.2,3.29,2),Vector3(3.64,1.1,5.0),6.1,46,"ffdfae",3.55))
	keys.append(spot(room,Vector3(-3.2,3.29,-2),Vector3(-1,0,-4.4),6.7,55,"ffdda8",1.6))

func lighting(daylight,rain,shadows):
	for lamp in windows:
		lamp.light_energy = 0.17+daylight*(2.6-1.35*rain)
	for lamp in keys: lamp.shadow_enabled = shadows
