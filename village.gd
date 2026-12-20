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

const ENTRY = preload("res://settlement/large_castle_door.res")
const SCONCE = preload("res://settlement/industrial_wall_lamp.res")
const PENDANT = preload("res://settlement/hanging_industrial_lamp.res")
const WINDOW = preload("res://settlement/modular_factory_facade.res")
const CABINET = preload("res://settlement/wooden_display_shelves_01.res")
var bulbs = {}

func fixture(library, origin, size, facing=0.0):
	var frame = Transform3D(Basis(Vector3.UP,facing),origin).scaled_local(size)
	for id in library.get_item_list():
		var node = MeshInstance3D.new()
		node.mesh = library.get_item_mesh(id)
		node.transform = frame * library.get_item_mesh_transform(id)
		for surface in node.mesh.get_surface_count():
			var mat = node.mesh.surface_get_material(surface)
			if library==WINDOW and surface==1:
				var pane = mat.duplicate()
				pane.emission_enabled = true
				pane.emission_energy_multiplier = 0.62
				node.set_surface_override_material(surface,pane)
				windows.append(pane)
			elif mat.emission_enabled:
				if not bulbs.has(mat):
					bulbs[mat] = mat.duplicate()
					bulbs[mat].emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					bulbs[mat].emission = Color("ffcb85")
				node.set_surface_override_material(surface,bulbs[mat])
		add_child(node)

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
		lantern(p+Vector3(0,2.2,2.5))
		for side in [-1,1]:
			fixture(PENDANT,p+Vector3(side*1.25,2.57,1.53),Vector3.ONE*0.60)
		game.box(self,p+Vector3(0,2.93,0.26),Vector3(3.74,0.68,3.34),"59372b").material_override = game.WOOD
		for x in [-1.63,1.63]:
			game.box(self,p+Vector3(x,2.44,1.71),Vector3(0.21,0.58,0.22),"523527").material_override = game.WOOD
			game.box(self,p+Vector3(x*0.79,2.39,1.77),Vector3(0.82,0.115,0.12),"503424").rotate_z(sign(x)*0.65)
		game.box(self,p+Vector3(0,2.56,1.89),Vector3(3.97,0.18,0.44),"594737").material_override = game.WOOD
		game.box(self,p+Vector3(0,0.39,1.68),Vector3(3.25,0.66,0.11),"aa6741").material_override = game.WOOD
		for j in range(-5,6):
			game.box(self,p+Vector3(j*0.29,0.4,1.745),Vector3(0.024,0.69,0.03),"844833")
		game.box(self,p+Vector3(0,2.98,2.01),Vector3(1.96,0.55,0.09),"54332c").material_override = game.WOOD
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
		game.box(self,Vector3(side*3.34,2,8.42),Vector3(0.31,3.2,0.34),"7e4934").material_override = game.WOOD
		var pos = Vector3(side*2.1,2.06,8.37)
		game.box(self,pos,Vector3(1.69,1.58,0.18),"492f23").material_override = game.WOOD
		fixture(WINDOW,pos+Vector3.FORWARD*0.18,Vector3(1.11,0.93,0.59))
		game.box(self,pos+Vector3(0,-0.82,-0.16),Vector3(1.86,0.17,0.43),"674628").material_override = game.WOOD
		lantern(pos+Vector3.FORWARD)
		for z in [-6,0,6]:
			var post = Vector3(side*8.7,1.75,z)
			game.box(self,post,Vector3(0.16,2.5,0.16),"754431")
			glow(post+Vector3.UP*1.4,Vector3(0.35,0.54,0.35))
			game.box(self,post+Vector3.UP*1.7,Vector3(0.52,0.1,0.52),"513634")
			lantern(post+Vector3.UP*1.25)
	# Courses of timber close the gable ends beneath the slates.
	for j in 10:
		game.box(self,Vector3(0,3.567+j*0.13,11),Vector3(7,0.132,5.0-j*0.51),"593b2e").material_override = game.WOOD
	game.box(self,Vector3(0,4.89,11),Vector3(8.13,0.23,0.21),"46382e")
	for side in [-1,1]:
		game.box(self,Vector3(0,3.49,11+side*3.13),Vector3(8.08,0.2,0.19),"392a22")
		for j in range(-5,6):
			game.box(self,Vector3(j*0.755,3.42,11+side*2.76),Vector3(0.138,0.17,1.14),"513528").rotate_x(side*0.42)
		for x in [3.55,3.94]:
			game.box(self,Vector3(side*x,4.08,9.52),Vector3(0.14,0.19,3.59),"523627").rotate_x(-0.42)
			game.box(self,Vector3(side*x,4.08,12.48),Vector3(0.14,0.19,3.59),"523627").rotate_x(0.42)
		for x in [1.04,3.15]:
			game.box(self,Vector3(side*x,2.02,8.23),Vector3(0.18,2.83,0.21),"473125").material_override = game.WOOD
			game.box(self,Vector3(side*x,0.74,8.22),Vector3(0.25,0.43,0.26),"413e38")
			for h in [1.06,3.15]:
				game.box(self,Vector3(side*x,h,8.22),Vector3(0.21,0.082,0.23),"322f2a")
		game.box(self,Vector3(side*2.09,1.04,8.21),Vector3(1.89,0.18,0.19),"533b2e")
		for j in 4:
			game.box(self,Vector3(side*(1.33+j*0.505),0.73,8.21),Vector3(0.49,0.42,0.3),["595248","685f50","504a43"][j%3])
		fixture(SCONCE,Vector3(side*1.04,2.23,8.12),Vector3.ONE,PI)
	fixture(ENTRY,Vector3(-0.037,0.5,8.3),Vector3(0.83,0.81,0.92),PI)
	for j in 13:
		game.box(self,Vector3(-2,4.29+j*0.136,11),Vector3(0.83,0.132,0.81),["70483b","583831","673d30"][j%3])
	game.box(self,Vector3(-2,6.04,11),Vector3(0.99,0.16,0.98),"433736")
	game.box(self,Vector3(-2,6.19,11),Vector3(0.74,0.15,0.73),"342f2b")
	# Trim stands proud of the planks without changing the doorway collider.
	for side in [-1,1]:
		game.box(self,Vector3(side*2.1,0.71,8.42),Vector3(2.6,0.38,0.29),"554a40")
		game.box(self,Vector3(side*2.1,2.94,8.13),Vector3(1.94,0.12,0.48),"563326").rotate_x(-0.18)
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
	for bulb in bulbs.values():
		bulb.emission_energy_multiplier = 0.28+lamps*3.8
	for fill in fill_lights: fill.light_energy = 0.53*daylight
	for l in lights:
		l.visible = lamps>0.01
		l.light_energy = lamps*2
	for mat in windows: mat.emission = Color("ffad44")*(0.2+lamps)

const Parts = preload("res://character.gd")
var crowns = []
var fill_lights = []

# The loft, ridge and industrial fixtures rise together on expansion.
func roof(i,p):
	var top = Node3D.new()
	add_child(top)
	crowns.append(top)
	top.position = p+Vector3.UP*3.91
	var pitch = [0.49,0.38,0.56,0.45,0.39][i]
	var rise = 1.96*tan(pitch)
	var peak = rise-0.6
	for j in 8:
		var width = 3.92*(1.0-j/8.0)
		game.box(top,Vector3(0,-0.68+(j+0.5)*rise/8,0.21),Vector3(width,rise/8+0.003,3.59),"785338").material_override = game.WOOD
	for side in [-1,1]:
		var center = Vector3(side*0.98,peak-rise*0.5,0.21)
		var span = 1.98/cos(pitch)
		var tile = game.box(top,center,Vector3(span,0.147,4.22),"473d38")
		tile.material_override = game.SLATE
		tile.rotate_z(-side*pitch)
		game.box(top,center+Vector3(0,-0.05,2.11),Vector3(span,0.18,0.13),"4d3529").rotate_z(-side*pitch)
		game.box(top,Vector3(side*0.48,-0.63+rise*0.19,2.045),Vector3(0.107,rise*0.79,0.12),"513b29").rotate_z(-side*0.89)
	game.box(top,Vector3(0,peak,0.22),Vector3(0.19,0.2,4.34),"493932")
	game.box(top,Vector3(0,-0.615,2.05),Vector3(3.94,0.16,0.24),"513829")
	game.box(top,Vector3(0,peak-rise*0.55,2.067),Vector3(0.13,rise,0.14),"543723")
	if i==1 or i==2:
		var x = -0.95 if i==1 else 1.08
		var h = 1.83 if i==1 else 1.03
		game.box(top,Vector3(x,h*0.5-0.19,0),Vector3(0.57,h+0.38,0.6),"704334")
		for j in 4:
			game.box(top,Vector3(x,h-j*0.1,0),Vector3(0.68 if j!=2 else 0.58,0.083,0.68),"443832")
		game.box(top,Vector3(x,h+0.044,0),Vector3(0.45,0.012,0.45),"211e1c")
	if i==4:
		for s in [-1,1]:
			for z in [-0.56,0.56]:
				game.box(top,Vector3(s*0.76,0.94,z),Vector3(0.2,3.23,0.2),"4e3429").rotate_z(s*0.14)
			game.box(top,Vector3(0,1.22,0.68),Vector3(0.1,2.35,0.12),"604531").rotate_z(s*0.61)
			game.box(top,Vector3(s*0.61,2.77,0),Vector3(1.54,0.14,1.94),"343335").rotate_z(-s*0.4)
		game.box(top,Vector3(0,2.42,0),Vector3(2.33,0.21,1.6),"523e2d")
		var pulley = MeshInstance3D.new()
		var ring = TorusMesh.new()
		ring.inner_radius = 0.38
		ring.outer_radius = 0.48
		pulley.mesh = ring
		var iron = StandardMaterial3D.new()
		iron.albedo_color = Color("564538")
		pulley.material_override = iron
		top.add_child(pulley)
		pulley.position = Vector3(0,1.82,0.81)
		pulley.rotate_x(PI/2)
		for j in 4:
			game.box(top,pulley.position,Vector3(0.91,0.05,0.066),"564538").rotate_z(j*PI/4)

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
