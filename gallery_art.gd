extends Node3D

var game
var panes = []
var lights = []
var exhibited = []
var age = 0.0

func block(x,y,z,w,h,d,color):
	var node = game.box(self,Vector3(x,y,z),Vector3(w,h,d),color)
	if color in ["754836","83553b","754432","6a3e32","603926","6d4334"]:
		node.material_override = game.lodge.interior.surface(game,"d0ac8e",h>maxf(w,d))
	elif color in ["ddac5f","eaba6f","ffc765","bf793e","f3b95f","ffd870","ffc968"]:
		node.material_override.metallic = 0.63
		node.material_override.roughness = 0.36
	elif color in ["225260","123340","203b42","ad4535"]:
		node.material_override = game.lodge.interior.surface(game,color,false,true)
	return node

func setup(owner):
	game = owner
	# Deep teal niches and a light strip underneath each specimen.
	for j in 6:
		var x = (j-2.5)*2
		block(x,1.54,-5.56,1.82,2.66,0.17,"123340")
		block(x,1.47,-5.44,1.57,2.43,0.08,"225260")
		block(x,0.54,-3.595,1.32,0.72,0.04,"bf793e")
		block(x,0.54,-3.56,1.24,0.63,0.04,"203b42")
		block(x,0.16,-4.2,1.52,0.18,1.28,"603926")
		block(x,0.27,-4.2,1.45,0.05,1.23,"ffc667")
		var pad = block(x,1.19,-4.2,1.09,0.033,0.91,"427377")
		pad.material_override.emission_enabled = true
		lights.append(pad.material_override)
		for side in [-1,1]:
			block(x+side*0.837,1.78,-5.39,0.043,1.92,0.055,"ddac5f")
			block(x+side*0.5,0.55,-3.52,0.058,0.058,0.032,"ffc765").rotate_z(PI/4)
		block(x,2.73,-5.38,1.72,0.043,0.05,"eaba6f")
		block(x,2.49,-5.35,0.158,0.158,0.045,"eaba6f").rotate_z(PI/4)
		block(x,4.02,-4.23,0.044,0.51,0.054,"472c30")
		block(x,3.77,-4.23,0.48,0.19,0.38,"6d4334")
		block(x,3.68,-4.23,0.54,0.067,0.43,"eeb955")
		var bulb = block(x,3.622,-4.23,0.39,0.063,0.3,"fff1be")
		bulb.material_override.emission_enabled = true
		bulb.material_override.emission = Color("ffcc75")
	for side in [-1,1]:
		block(0,3.32+side*0.42,-5.408,6.61,0.045,0.05,"f3b95f")
		block(side*2.87,3.32,-5.38,0.22,0.22,0.047,"ffd870").rotate_z(PI/4)
		# Window recesses, curtains and trim on both side walls.
		for z in [-2,2]:
			var x = side*6.8
			block(x,2.45,z,0.19,2.19,2.82,"6a3e32")
			var glass = block(x-side*0.12,2.45,z,0.1,1.95,2.56,"a8deff")
			glass.material_override = ShaderMaterial.new()
			glass.material_override.shader = preload("res://lodge_glass.gdshader")
			glass.material_override.set_shader_parameter("grain",preload("res://geology.res"))
			panes.append(glass.material_override)
			block(x-side*0.21,2.45,z,0.08,2.02,0.086,"754836")
			block(x-side*0.21,2.45,z,0.08,0.082,2.59,"754836")
			block(x-side*0.18,1.33,z,0.43,0.13,3.0,"83553b")
			for edge in [-1,1]:
				block(x-side*0.26,2.51,z+1.29*edge,0.16,2.32,0.34,"ad4535").rotate_x(edge*0.065)
				block(x-side*0.28,2.13,z+1.26*edge,0.195,0.092,0.37,"ffc968")
		for y in [0.23,3.94]:
			block(side*6.77,y,0,0.14,0.24,11.72,"754432")
		for j in 5:
			block(side*6.14,3.86-j*0.092,-5.49,0.61+j*0.128,0.105,0.25,"388574" if j%2 else "619955")
	for x in [-4.93,4.93]:
		for k in range(-3,4):
			block(x+0.27*k,0.014,-2.68,0.102,0.012,0.102,"f1bc72").rotate_y(PI/4)
	for j in 6:
		block(0,0.011,-2.48+j*0.042,12.5,0.006,0.026,"d29751" if j in [0,5] else "6b3f31")
	update_light()

func update_light():
	var daylight = game.village.daylight
	var color = Color("243660").lerp(Color("82cae6"),daylight)
	color = color.lerp(Color("728aa9"),game.village.weather.rain*0.65)
	for mat in panes:
		mat.set_shader_parameter("sky_color",color)
		mat.set_shader_parameter("daylight",daylight)
		mat.set_shader_parameter("rain",game.village.weather.rain)

func _process(dt):
	if not is_visible_in_tree() or game.menu.visible: return
	update_light()
	if game.tool.reduced: return
	age += dt
	for model in exhibited: model.rotation.y = 0.41+0.5*sin(age*0.68+model.position.x*0.21)
