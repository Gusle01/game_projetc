extends Node3D

const Loc = preload("res://locales.gd")

const HAZE = ["263454","213659","522e26","123b36","524037","242452","512734","0c3754","551a22","332950"]
var game
var beam = SpotLight3D.new()
var fill = OmniLight3D.new()
var dust = CPUParticles3D.new()
var enabled = true
var brightness = 100
var blend = 0.0
var zone = -1
var palette = Color("253454")
var art = preload("res://cave_art.gd").new()
var last_quiet = null
var advanced = false

func setup(owner):
	game = owner
	advanced = RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	game.camera.add_child(beam)
	beam.position = Vector3(0,0.14,0.06)
	beam.light_color = Color("fff2da")
	beam.light_cull_mask = 1
	beam.spot_range = 12.0
	beam.spot_angle = 34
	beam.spot_angle_attenuation = 1.1
	beam.spot_attenuation = 0.6
	beam.shadow_bias = 0.045
	beam.shadow_normal_bias = 0.9
	beam.shadow_opacity = 0.76
	beam.shadow_blur = 1.4
	game.camera.add_child(fill)
	fill.position = Vector3(-0.18,0.24,-0.22)
	fill.light_cull_mask = 2
	fill.light_color = Color("e5eeff")
	fill.omni_range = 1.25
	beam.visible = false
	game.lamp.light_cull_mask = 1
	game.lamp.light_color = Color("b2c2ca")
	game.lamp.omni_range = 5
	var env = game.village.env
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.fog_light_energy = 0.65
	env.fog_sun_scatter = 0.0
	art.build(game,self)
	setup_dust()
	update(0.0)

func setup_dust():
	add_child(dust)
	dust.emitting = false
	dust.amount = 115
	dust.lifetime = 5.5
	dust.preprocess = 3
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.6,2.2,3.6)
	dust.direction = Vector3(0.4,1,0)
	dust.gravity = Vector3.ZERO
	dust.spread = 74
	dust.initial_velocity_min = 0.06
	dust.initial_velocity_max = 0.32
	dust.scale_amount_min = 0.28
	dust.scale_amount_max = 1.15
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh = QuadMesh.new()
	mesh.size = Vector2.ONE*0.045
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://dust.gdshader")
	mesh.material = mat
	dust.mesh = mesh
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0,0.28,0.76,1])
	gradient.colors = PackedColorArray([Color.TRANSPARENT,Color.WHITE,Color.WHITE,Color.TRANSPARENT])
	dust.color_ramp = gradient

func toggle():
	enabled = not enabled
	update(0.0)
	game.sound.play("lamp_on" if enabled else "lamp_off")
	game.message((Loc.t("헤드랜턴 켜짐   ·   밝기 %d%%") % brightness if blend>0 else Loc.t("헤드랜턴 켜짐   ·   지하에서 자동 점등")) if enabled else Loc.t("헤드랜턴 꺼짐   ·   L로 켜기"))
	if not game.Preferences.save_local(game): game.message(Loc.t("헤드랜턴 설정을 저장하지 못했어요"))

func layer(depth):
	for i in 9:
		if depth<[34,49,100,150,201,251,301,370,440][i]: return i
	return 9

func update(dt):
	var depth = 0.5-game.player.position.y if not game.lodge.inside else 0.0
	blend = smoothstep(0.8,6.5,depth)
	var next = layer(depth)
	var room = game.expedition.room()
	var inside = game.sites.indoors()
	if room>=0: next = room
	if next!=zone:
		zone = next
		dust.color = Color("e4d9be").lerp(Color(game.expedition.HUES[zone]),0.18)
		dust.direction = Vector3(0.2,1,0.15) if zone in [3,6,8] else Vector3(0.2,-1,0)
	var quiet = game.tool.reduced
	if last_quiet!=quiet:
		last_quiet = quiet
		if advanced:
			game.village.env.ssao_enabled = not quiet
			beam.light_volumetric_fog_energy = 0.65
		for pool in game.expedition.abyss.pools:
			pool.material_override.set_shader_parameter("quiet",quiet)
	var target = Color(HAZE[zone])
	palette = target if quiet or dt==0 else palette.lerp(target,1.0-exp(-dt*5))
	var town = game.village
	var env = town.env
	var landscape = not game.lodge.inside and depth<15.0
	var reach = 105.0 if landscape else 56.0
	if game.camera.far!=reach or town.field.visible!=landscape:
		town.surroundings.visible = landscape
		town.field.visible = landscape
		game.camera.far = reach
	town.sun.light_energy = town.surface_sun*(1.0-blend)
	town.sun.visible = not game.lodge.inside and town.sun.light_energy>0.0
	var deep = smoothstep(18.0,390.0,depth)
	if game.lodge.inside:
		env.ambient_light_color = Color("bfd1df")
		env.ambient_light_energy = 0.16+town.daylight*0.09
		game.lodge.interior.lighting(town.daylight,town.weather.rain,advanced and not quiet)
	else:
		env.ambient_light_color = town.surface_tint.lerp(Color("b5c3cc").lerp(palette,0.14),blend)
		env.ambient_light_energy = lerpf(town.surface_ambient,0.15-0.072*deep,blend)
	var exterior = 0.0 if game.lodge.inside else 1.0-blend
	var haze = town.weather.surface_fog()
	var gold = town.twilight
	env.tonemap_exposure = 0.86+exterior*(0.053*(1.0-town.daylight)-0.035*gold)
	env.adjustment_enabled = exterior>0.0
	env.adjustment_contrast = 1.0+exterior*(0.047-0.02*town.weather.rain)
	env.adjustment_saturation = 1.0-exterior*(0.09+0.14*town.weather.rain)
	env.glow_enabled = advanced and not quiet and exterior>0.0
	env.glow_intensity = exterior*(0.22+0.15*gold)
	env.fog_sun_scatter = 0.26*exterior
	env.fog_height = 0.44
	env.fog_height_density = 0.35*town.weather.mist*exterior
	env.fog_enabled = blend>0.01 or haze>0.0001
	env.fog_density = blend*(0.028+0.016*deep)+haze
	if advanced:
		var mist = not quiet and (blend>0.55 or haze>0.004)
		if env.volumetric_fog_enabled!=mist: env.volumetric_fog_enabled = mist
		if mist:
			env.fog_density -= blend*(0.005+0.003*deep)
			env.volumetric_fog_density = blend*0.009+haze*0.15
	env.fog_light_color = Color("536994").lerp(Color("b7c9d5"),town.daylight).lerp(Color("ffbb82"),gold*0.75) if haze>0 else palette.lerp(Color("313538"),0.52)
	game.terrain.mat.set_shader_parameter("rain",town.weather.rain)
	beam.visible = enabled and blend>0.01
	beam.shadow_enabled = advanced and not quiet and beam.visible
	beam.light_energy = blend*brightness*0.01*(1.15 if room>=0 or inside else 1.68)
	fill.light_energy = blend*0.31
	game.lamp.light_energy = blend*(0.22 if enabled else 0.12)*(1.0-deep*0.26)
	var power = blend*brightness*0.01 if enabled else 0.0
	game.terrain.mat.set_shader_parameter("lamp_power",power)
	dust.mesh.material.set_shader_parameter("lamp_power",power)
	var floating = blend>0.7 and not quiet and not inside and DisplayServer.get_name()!="headless"
	if floating:
		if dt>0 and depth>8 and zone not in [6,8]: drip(dt)
		var pos = game.camera.global_position-game.camera.global_basis.z*2.0
		var jumped = dust.global_position.distance_squared_to(pos)>100
		dust.global_position = pos
		if jumped or not dust.emitting: dust.restart()
	dust.visible = floating
	dust.emitting = floating
	art.show_room(room)
	game.sound.space(blend,room>=0)

# Only spawn a drop between an actual ceiling and floor in front of the camera.
var drip_wait = 1.0
var drip_index = 0

func drip(dt):
	drip_wait -= dt
	if drip_wait>0: return
	drip_index += 1
	drip_wait = 1.4+0.37*(drip_index%5)
	var eye = game.camera.global_position
	var start = eye+game.player.basis*Vector3(sin(drip_index*2.3)*1.2,0,-2.6)
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(eye,start,1)
	if space.intersect_ray(query): return
	query.from = start
	query.to = start+Vector3.UP*4.5
	var roof = space.intersect_ray(query)
	if not roof or roof.collider!=game.terrain: return
	query.to = start+Vector3.DOWN*6
	var floor_hit = space.intersect_ray(query)
	if not floor_hit: return
	var drop = game.box(self,roof.position,Vector3(0.024,0.078,0.024),"74d5f8")
	drop.material_override.emission_enabled = true
	drop.material_override.emission = Color("368aa2")
	var motion = create_tween()
	motion.tween_property(drop,"position",floor_hit.position,sqrt(2*(roof.position.y-floor_hit.position.y)/18.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	motion.tween_property(drop,"scale",Vector3(4,0.08,4),0.09)
	motion.tween_callback(drop.queue_free)
