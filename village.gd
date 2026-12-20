extends Node3D

const Batch = preload("res://village_batch.gd")

var weather = preload("res://weather.gd").new()
var game
var sun
var env
var sky
var lights = []
var windows = []
var surface_sun = 0.0
var surface_ambient = 0.0
var surface_tint = Color.WHITE
var daylight = 1.0

func glow(pos, dimensions):
	var obj = game.box(self,pos,dimensions,"ffce74")
	obj.material_override.emission_enabled = true
	windows.append(obj.material_override)

func lantern(pos):
	var light = OmniLight3D.new()
	add_child(light)
	light.position = pos
	light.light_color = Color("ffb258")
	light.omni_range = 5.8
	lights.append(light)

func build(environment, sunlight):
	game = get_parent()
	add_child(weather)
	weather.setup(game)
	env = environment
	sky = env.sky.sky_material
	sun = sunlight
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	for i in game.shops.size():
		var p = game.shops[i]
		var tint = game.COLORS[i]
		lantern(p+Vector3(0,2.2,2.5))
		for side in [-1,1]:
			glow(p+Vector3(side*1.29,1.93,1.59),Vector3(0.15,0.28,0.04))
			game.box(self,p+Vector3(side*1.54,2.11,1.61),Vector3(0.13,0.78,0.15),"643d32").rotate_z(-side*0.69)
		for j in range(-4,5):
			game.box(self,p+Vector3(j*0.41,2.26,2.03),Vector3(0.41,0.19,0.08),tint if j%2==0 else "fff2c4")
		game.box(self,p+Vector3(0,0.39,1.68),Vector3(3.25,0.66,0.11),"aa6741").material_override = game.WOOD
		for j in range(-5,6):
			game.box(self,p+Vector3(j*0.29,0.4,1.745),Vector3(0.024,0.69,0.03),"844833")
		game.box(self,p+Vector3(0,2.98,2.01),Vector3(1.96,0.55,0.09),"54332c").material_override = game.WOOD
		game.box(self,p+Vector3(0,3.91,0),Vector3(4,0.17,0.26),"713e34")
		roof(i,p)
		var shop = preload("res://storefront.gd").new()
		add_child(shop)
		shop.build(self,i,p)
		Batch.combine(shop)
		Batch.combine(crowns[i])
		var fill = OmniLight3D.new()
		add_child(fill)
		fill.position = p+Vector3(0,1.78,1.99)
		fill.omni_range = 2.06
		fill.light_color = Color("ffebc6")
		fill_lights.append(fill)
	meadow()
	var life = preload("res://village_life.gd").new()
	add_child(life)
	life.build(self)
	for side in [-1,1]:
		var slate = game.box(self,Vector3(0,4.2,11+side*1.48),Vector3(8,0.28,3.66),"ae4633")
		slate.material_override = game.SLATE
		slate.rotate_x(side*0.42)
		game.box(self,Vector3(side*3.34,2,8.42),Vector3(0.31,3.2,0.34),"7e4934")
		var pos = Vector3(side*2.1,2.06,8.37)
		game.box(self,pos,Vector3(1.69,1.58,0.18),"713e34")
		glow(pos+Vector3.FORWARD*0.11,Vector3(1.48,1.35,0.06))
		for size in [Vector3(1.55,0.09,0.1),Vector3(0.09,1.4,0.1)]:
			game.box(self,pos+Vector3.FORWARD*0.17,size,"723f36")
		game.box(self,pos+Vector3(0,-0.82,-0.16),Vector3(1.86,0.17,0.43),"874628")
		lantern(pos+Vector3.FORWARD)
		for z in [-6,0,6]:
			var post = Vector3(side*8.7,1.75,z)
			game.box(self,post,Vector3(0.16,2.5,0.16),"754431")
			glow(post+Vector3.UP*1.4,Vector3(0.35,0.54,0.35))
			game.box(self,post+Vector3.UP*1.7,Vector3(0.52,0.1,0.52),"513634")
			lantern(post+Vector3.UP*1.25)
	game.box(self,Vector3(0,3.56,11),Vector3(7,0.92,3.5),"b46a49").material_override = game.WOOD
	game.box(self,Vector3(0,4.3,11),Vector3(7,0.7,1.55),"b46a49").material_override = game.WOOD
	game.box(self,Vector3(-2,4.85,11),Vector3(0.85,2,0.88),"814032")
	# Trim stands proud of the planks without changing the doorway collider.
	for side in [-1,1]:
		game.box(self,Vector3(side*0.79,1.73,8.37),Vector3(0.12,2.46,0.16),"36251f")
		game.box(self,Vector3(side*2.1,0.71,8.42),Vector3(2.6,0.38,0.29),"554a40")
		game.box(self,Vector3(side*2.1,2.94,8.13),Vector3(1.94,0.12,0.48),"563326").rotate_x(-0.18)
		for x in [-0.47,0.47]:
			game.box(self,Vector3(side*2.1+x,2.06,8.19),Vector3(0.04,1.38,0.055),"4a3329")
		for y in [0.85,2.52]:
			game.box(self,Vector3(side*0.48,y,8.37),Vector3(0.51,0.069,0.055),"292b28")
	game.box(self,Vector3(0,1.64,8.36),Vector3(1.41,0.13,0.06),"4a3022").rotate_z(0.79)
	game.box(self,Vector3(0.5,1.61,8.29),Vector3(0.08,0.32,0.055),"302d27")
	Parts.ball(self,Vector3(0.5,1.64,8.24),Vector3.ONE*0.14,"d9a348")
	game.box(self,Vector3(0,3.04,8.14),Vector3(2.23,0.2,1.07),"864734").rotate_x(-0.22)
	var woods = preload("res://woodland.gd").new()
	add_child(woods)
	woods.build(self)

	Batch.combine(self)
	Batch.combine(game)

func update(t):
	var elevation = sin(TAU*(t-0.25))
	daylight = smoothstep(-0.17,0.32,elevation)
	var sunset = 1.0-smoothstep(0,0.38,abs(elevation))
	weather.forecast(t)
	var cloud = weather.rain+0.35*weather.mist
	var dusk = sunset*(1.0-cloud)
	sun.rotation_degrees = Vector3(-max(7.0,elevation*68),-72+t*144,0)
	sun.light_energy = daylight*(0.28+max(elevation,0.0)*1.02)*(1.0-0.87*cloud)
	sun.light_color = Color("fff6e6").lerp(Color("ff9960"),dusk)
	env.ambient_light_color = Color("92b7ff").lerp(Color("d3dff4"),daylight).lerp(Color("ffab91"),dusk*0.56).lerp(Color("b9d4ee"),cloud*0.64)
	env.ambient_light_energy = lerp(0.16,0.32,daylight)
	surface_sun = sun.light_energy
	surface_tint = env.ambient_light_color
	surface_ambient = env.ambient_light_energy
	sky.set_shader_parameter("daylight",daylight)
	sky.set_shader_parameter("cloud",cloud)
	sky.set_shader_parameter("dusk",dusk)
	sky.set_shader_parameter("disc",Vector3(-sin(TAU*t)*0.47,0.48+elevation*1.31,-1).normalized())
	sky.set_shader_parameter("moon",Vector3(-0.38+cos(TAU*t)*0.09,-elevation*0.78,-1).normalized())
	var lamps = 1.0-daylight*(1.0-0.51*cloud)
	for fill in fill_lights: fill.light_energy = 0.49*daylight
	for l in lights:
		l.visible = lamps>0.01
		l.light_energy = lamps*2
	for mat in windows: mat.emission = Color("ffad44")*(0.2+lamps)

const Parts = preload("res://character.gd")
var crowns = []
var fill_lights = []

func roof(i,p):
	var top = Node3D.new()
	add_child(top)
	crowns.append(top)
	top.position = p+Vector3.UP*3.91
	match i:
		0:
			for side in [-1,1]:
				game.box(top,Vector3(side*0.64,0.29,0.34),Vector3(1.78,0.18,1.5),"723b29").rotate_z(-side*0.56)
			Parts.ball(top,Vector3(0,0.55,1.06),Vector3(1.33,1.33,0.32),"ffaf25")
			Parts.ball(top,Vector3(0,0.55,1.13),Vector3(1.07,1.07,0.32),"ffdb57")
			game.box(top,Vector3(0,0.55,1.3),Vector3(0.46,0.46,0.07),"b36521").rotate_z(PI/4)
		1:
			for j in 3:
				var x = (j-1)*0.95
				var h = 1.82-j*0.44
				game.box(top,Vector3(x,h/2-0.24,0),Vector3(0.68,h+0.48,0.72),"834338")
				for y in [h-0.35,h]:
					game.box(top,Vector3(x,y,0),Vector3(0.84,0.17,0.88),"343644")
		2:
			Parts.ball(top,Vector3(0,0.35,0),Vector3(2.85,1.47,1.43),"ed9132")
			for j in [-1,0,1]:
				Parts.ball(top,Vector3(j*0.61,0.74,0.39),Vector3(0.22,0.76,0.59),"ffe399").rotate_z(-0.43)
		3:
			Parts.ball(top,Vector3.ZERO,Vector3(3,2.77,2.91),"357384")
			var scope = Node3D.new()
			top.add_child(scope)
			scope.position = Vector3(0,1,0.63)
			scope.rotation.z = 0.56
			game.box(scope,Vector3.RIGHT*0.61,Vector3(2,0.47,0.48),"354057")
			for x in [0.71,1.58]:
				game.box(scope,Vector3.RIGHT*x,Vector3(0.18,0.63,0.64),"ffb942")
			Parts.ball(scope,Vector3.RIGHT*1.7,Vector3(0.22,0.55,0.56),"79faff")
		4:
			for side in [-1,1]:
				game.box(top,Vector3(side*0.91,1,0),Vector3(0.25,2.9,0.44),"65372b").rotate_z(side*0.19)
				game.box(top,Vector3(0,0.59,0.16),Vector3(0.14,2.57,0.17),"9e6034").rotate_z(side*0.88)
			game.box(top,Vector3(0,2.42,0),Vector3(2.35,0.21,1.32),"4c3940")
			Parts.ball(top,Vector3(0,1.69,0.31),Vector3(1.33,1.33,0.38),"394254")
			Parts.ball(top,Vector3(0,1.69,0.47),Vector3(0.79,0.79,0.26),"ffad32")

func meadow():
	var rng = RandomNumberGenerator.new()
	rng.seed = 2367
	var grass = MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.instance_count = 3700
	var blade = QuadMesh.new()
	blade.size = Vector2(0.032,0.26)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://grass.gdshader")
	weather.grass = mat
	blade.material = mat
	grass.mesh = blade
	for j in grass.instance_count:
		var s = rng.randf_range(0.52,1.42)
		var p = Vector3(rng.randf_range(7,13)*(-1 if j%2 else 1),0.5+s*0.15,rng.randf_range(-6.5,7))
		grass.set_instance_transform(j,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),p))
		if j%62==0 or j%62==1:
			var stem = Node3D.new()
			add_child(stem)
			stem.position = Vector3(p.x,0.5,p.z)
			weather.flowers.append(stem)
			game.box(stem,Vector3.UP*0.15,Vector3(0.022,0.31,0.022),"408541")
			Parts.ball(stem,Vector3.UP*0.31,Vector3(0.127,0.08,0.13),["fff1bc","ffd130","ff7366"][j%3])
			Parts.ball(stem,Vector3.UP*0.35,Vector3.ONE*0.074,"ffbf47")
	var patch = MultiMeshInstance3D.new()
	patch.multimesh = grass
	add_child(patch)
