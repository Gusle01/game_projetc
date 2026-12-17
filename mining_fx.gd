extends Node3D

# The surface index drives both the sound and the shape of the ejecta.
const SURFACES = ["soil","rock","crystal","gravel","roots","basalt","water","ruins"]
const SPEED = [2.4,3.2,3.5,2.9,2.5,3.3,2.8,3.1]
const SHAPE = [Vector3(1,0.8,1),Vector3(1,0.45,1.3),Vector3(0.55,1.7,0.5),
	Vector3(0.7,0.7,0.9),Vector3(0.45,1.6,0.6),Vector3(1,0.65,1.3),
	Vector3(0.65,1.2,0.7),Vector3(1.4,0.42,0.9)]
static var meshes = {}
static var taper: Curve

static func surface(y):
	if y > -5: return 0
	if y >= -19: return 1
	if y >= -48: return 2
	if y >= -99: return 3
	if y >= -149: return 4
	if y >= -200: return 1
	if y >= -250: return 2
	if y >= -300: return 5
	if y >= -369: return 6
	if y >= -439: return 5
	return 7

static func shard(layer):
	if meshes.has(layer): return meshes[layer]
	var mesh = PrismMesh.new()
	mesh.size = SHAPE[layer]*0.112
	mesh.left_to_right = 0.28
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mesh.material = mat
	meshes[layer] = mesh
	if not taper:
		taper = Curve.new()
		taper.add_point(Vector2(0,1))
		taper.add_point(Vector2(0.54,0.9))
		taper.add_point(Vector2(1,0))
	return mesh

func burst(hit,normal,layer,tint,tool,ore,reduced):
	if DisplayServer.get_name()=="headless": return
	var fast = tool>=2
	var count = 4 if reduced else (15 if fast else 11)
	var origin = hit+normal*0.38
	spray(origin,normal,layer,tint.lightened(0.16),count,SPEED[layer],fast,false)
	if reduced: return
	plume(origin,normal,tint,layer in [0,3,4])
	if ore>=0:
		var hue = Color(preload("res://catalog.gd").COLORS[ore])
		reflect_at(origin,hue)
		spray(origin,normal,2,hue,9,4.7,fast,true)
	elif layer in [2,5,6] or tool==3:
		var accent = "ffbb59" if layer==5 or tool==3 else "91edff"
		spray(origin,normal,2,Color(accent),5,3.6,fast,true)

func spray(origin,normal,layer,tint,count,speed,fast,bright):
	var p = CPUParticles3D.new()
	p.mesh = shard(layer)
	if bright:
		var glow = StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo = true
		p.material_override = glow
	p.color = tint
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.amount = count
	p.one_shot = true
	p.lifetime = 0.32 if bright else 0.46
	p.explosiveness = 1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.24 if bright else 0.39
	p.direction = normal
	p.spread = 74 if fast else 58
	p.gravity = Vector3.DOWN*16.0
	p.initial_velocity_min = speed*0.52
	p.initial_velocity_max = speed
	p.particle_flag_rotate_y = true
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -520
	p.angular_velocity_max = 520
	p.scale_amount_min = 0.26 if bright else 0.48
	p.scale_amount_max = 0.59 if bright else (0.97 if fast else 1.32)
	p.scale_amount_curve = taper
	p.position = origin
	p.finished.connect(p.queue_free)
	add_child(p)
	p.restart()

static func hardness(layer,has_ore):
	return 1.15 if has_ore else [0.46,1.0,0.86,0.77,0.62,1.12,0.54,1.05][layer]

# One brief reflected light per strike, shared across even the fastest drills.
var bounce: OmniLight3D
var remaining = 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(false)

func reflect_at(origin,tint):
	if not bounce:
		bounce = OmniLight3D.new()
		bounce.omni_range = 2.25
		add_child(bounce)
	bounce.position = origin
	bounce.light_color = tint.lightened(0.38)
	bounce.show()
	remaining = 0.14
	set_process(true)
	_process(0.0)

func _process(dt):
	remaining = maxf(0.0,remaining-dt)
	bounce.light_energy = 0.72*pow(remaining/0.14,2)
	if remaining<=0.0:
		bounce.hide()
		set_process(false)

static var mist_mesh: QuadMesh

func plume(origin,normal,tint,soft):
	if not mist_mesh:
		mist_mesh = QuadMesh.new()
		mist_mesh.size = Vector2.ONE*0.88
		var texture = GradientTexture2D.new()
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5,0.5)
		texture.fill_to = Vector2(1.0,0.5)
		texture.gradient = Gradient.new()
		texture.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		var mat = StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 0.42
		mat.distance_fade_max_distance = 1.15
		mist_mesh.material = mat
	var p = CPUParticles3D.new()
	p.mesh = mist_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.amount = 10 if soft else 6
	p.lifetime = 0.51 if soft else 0.32
	p.explosiveness = 0.94
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.38
	p.direction = normal
	p.spread = 88
	p.gravity = Vector3.UP*0.72
	p.initial_velocity_min = 0.74
	p.initial_velocity_max = 1.94
	p.color = Color(tint.lightened(0.28),0.36 if soft else 0.24)
	p.color_ramp = Gradient.new()
	p.color_ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0,0.4))
	p.scale_amount_curve.add_point(Vector2(1,1.0))
	p.position = origin
	p.finished.connect(p.queue_free)
	add_child(p)
	p.restart()
