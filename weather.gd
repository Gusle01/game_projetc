extends Node3D

var game
var rain = 0.0
var mist = 0.0
var shower = CPUParticles3D.new()
var grass
var foliage = []
var canopies = []
var flowers = []
var breeze = 0.0
var cycle = 0

func setup(owner):
	game = owner
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var drop = BoxMesh.new()
	drop.size = Vector3(0.006,0.17,0.006)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.0
	mat.distance_fade_max_distance = 2.1
	drop.material = mat
	shower.mesh = drop
	shower.emitting = false
	shower.amount = 720
	shower.lifetime = 0.64
	shower.preprocess = 0.64
	shower.local_coords = false
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shower.emission_box_extents = Vector3(10,0,10)
	shower.direction = Vector3(0.13,-1,0)
	shower.spread = 2
	shower.gravity = Vector3.ZERO
	shower.initial_velocity_min = 10.3
	shower.initial_velocity_max = 11.2
	shower.particle_flag_align_y = true
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shower)
	shower.hide()

func forecast(t):
	# Alternate late showers and clear days. Day one starts under blue skies.
	var center = [0.56,0.84,0.0,0.37][cycle]
	var distance = absf(t-center)
	rain = 0.0 if center==0.0 else 1.0-smoothstep(0.032,0.088,distance)
	mist = 1.0-smoothstep(0.014,0.067,absf(t-0.26))

func outdoors():
	return not game.lodge.inside and game.player.position.y>=0

func tick(dt):
	var outside = outdoors()
	var moving = outside and not game.tool.reduced
	var wet = game.graphics.quality>0 and moving and rain>0.02 and DisplayServer.get_name()!="headless"
	if wet:
		shower.global_position = Vector3(game.player.position.x,7.4,game.player.position.z)
		shower.mesh.material.albedo_color = Color(0.72,0.88,1.0,0.33*rain)
		if not shower.emitting: shower.restart()
	shower.emitting = wet
	shower.visible = wet
	if not moving or game.graphics.quality==0: return
	breeze += dt*(1.0+rain*0.62)
	grass.set_shader_parameter("wind_time",breeze)
	for canopy in canopies: canopy.set_shader_parameter("wind_time",breeze)
	for flower in flowers:
		flower.rotation.z = 0.23*sin(breeze*2.35+flower.position.x+flower.position.z)*(1.0+rain)
	for tree in foliage:
		tree.rotation.z = 0.009*sin(breeze*1.35-tree.position.x*0.97-tree.position.z*0.53)*(1.0+rain)

func surface_fog():
	if not outdoors(): return 0.0
	return 0.025*mist+0.009*rain
