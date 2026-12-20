extends Node3D

const Batch = preload("res://village_batch.gd")

var kit = preload("res://village_kit.gd").new()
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
var twilight = 0.0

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
	kit.town = self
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
		kit.facade(i,p)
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
	var woods = preload("res://woodland.gd").new()
	add_child(woods)
	woods.build(self)
	kit.blossoms = woods.flowerbed()
	var life = preload("res://village_life.gd").new()
	add_child(life)
	life.build(self)
	kit.lodge()
	for side in [-1,1]:
		for z in [-6,0,6]:
			var post = Vector3(side*8.7,1.75,z)
			game.box(self,post,Vector3(0.16,2.5,0.16),"754431")
			glow(post+Vector3.UP*1.4,Vector3(0.35,0.54,0.35))
			game.box(self,post+Vector3.UP*1.7,Vector3(0.52,0.1,0.52),"513634")
			lantern(post+Vector3.UP*1.25)

	Batch.combine(self)
	Batch.combine(game)

func update(t):
	var elevation = sin(TAU*(t-0.25))
	daylight = smoothstep(-0.17,0.32,elevation)
	var sunset = (1.0-smoothstep(0.13,0.72,abs(elevation)))*smoothstep(-0.33,0.13,elevation)
	weather.forecast(t)
	var cloud = weather.rain
	twilight = sunset*(1.0-cloud)
	# Godot lights point along -Z. Use the opposite direction for the disc.
	# At night reuse the directional shadow map for the moon.
	var altitude = deg_to_rad(68.0)*elevation
	var azimuth = TAU*(t-0.5)+1.34
	var solar = Basis.from_euler(Vector3(-altitude,azimuth,0)).z
	var night = elevation<0.0
	sun.rotation = Vector3(-absf(altitude),azimuth+(PI if night else 0.0),0)
	var strength = smoothstep(0.0,0.18,absf(elevation))
	var beam = 0.105 if night else 0.54+0.88*elevation
	sun.light_energy = strength*beam*(1.0-0.91*cloud)
	sun.light_color = Color("9dbeff") if night else Color("fff4df").lerp(Color("ff994d"),twilight)
	# Distant trees need no second shadow cascade under faint moonlight.
	var mode = DirectionalLight3D.SHADOW_ORTHOGONAL if night else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if sun.directional_shadow_mode!=mode:
		sun.directional_shadow_mode = mode
		sun.directional_shadow_max_distance = 19.0 if night else 38.0
	sun.shadow_enabled = not night or not game.tool.reduced
	sun.shadow_blur = 1.08+0.68*twilight+0.45*cloud
	sun.shadow_opacity = 0.94-0.42*cloud
	env.ambient_light_color = Color("8facf4").lerp(Color("d2e4ff"),daylight).lerp(Color("ffd4ae"),twilight*0.34).lerp(Color("b9cce2"),cloud*0.68)
	env.ambient_light_energy = lerpf(0.155,0.34,daylight)+0.08*cloud*daylight
	surface_sun = sun.light_energy
	surface_tint = env.ambient_light_color
	surface_ambient = env.ambient_light_energy
	game.terrain.mat.set_shader_parameter("sky_light",daylight)
	sky.set_shader_parameter("daylight",daylight)
	sky.set_shader_parameter("cloud",cloud)
	sky.set_shader_parameter("dusk",sunset)
	sky.set_shader_parameter("disc",solar)
	sky.set_shader_parameter("drift",weather.breeze)
	sky.set_shader_parameter("reduced",game.tool.reduced)
	var lamps = maxf(0.43*twilight,1.0-daylight*(1.0-0.51*cloud))
	for bulb in bulbs.values():
		bulb.emission_energy_multiplier = 0.28+lamps*3.8
	for fill in fill_lights: fill.light_energy = 0.53*daylight
	for l in lights:
		l.visible = lamps>0.01
		l.light_energy = lamps*2
	if kit.glass_material:
		kit.glass_material.emission = Color("6481a2").lerp(Color("ffaf54")*1.4,lamps)
		kit.glass_material.emission_energy_multiplier = 0.27+lamps*0.58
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
	var pitch = [0.77,0.61,0.84,0.725,0.52][i]
	var rise = 1.96*tan(pitch)
	var peak = rise-0.6
	for side in [-1,1]:
		kit.piece(top,"Roof_Front_Brick4",Vector3(0,-0.64,0.22+side*1.77),Vector3(0.89,rise/3.0,0.48),0 if side==1 else PI,kit.WALL[i])
	kit.beam(top,Vector3(0,-0.64,0.21),Vector3(3.86,0.15,3.62))
	if i!=4:
		var base = Vector3(0,-0.64-rise*0.16,2.12)
		kit.piece(top,"Window_Thin_Round1",base,Vector3(0.66,rise*0.29,0.47))
		kit.piece(top,"WindowShutters_Thin_Round_Open",base,Vector3(0.66,rise*0.29,0.43),0,kit.TRIM[i])
	for side in [-1,1]:
		var center = Vector3(side*0.98,peak-rise*0.5,0.21)
		var span = 1.98/cos(pitch)
		var tile = game.box(top,center,Vector3(span,0.147,4.22),"473d38")
		tile.material_override = game.SLATE
		tile.rotate_z(-side*pitch)
		game.box(top,center+Vector3(0,-0.05,2.11),Vector3(span,0.18,0.13),"4d3529").rotate_z(-side*pitch)
	game.box(top,Vector3(0,peak,0.22),Vector3(0.19,0.2,4.34),"493932")
	kit.beam(top,Vector3(0,-0.615,2.05),Vector3(3.94,0.16,0.24))
	if i==1 or i==2:
		var x = -0.95 if i==1 else 1.08
		var h = 1.83 if i==1 else 1.92
		kit.piece(top,"Prop_Chimney" if i==1 else "Prop_Chimney2",Vector3(x,-0.49,0),Vector3(0.71,(h+0.49)/(3.18 if i==1 else 3.0),0.72))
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
