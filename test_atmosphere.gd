extends SceneTree

func _initialize(): run.call_deferred()

func press(g,code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)

func run():
	var scene = load("res://main.tscn")
	var path = "user://atmosphere_%d.save" % Time.get_ticks_usec()
	var initial = AudioServer.bus_count
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var a = g.atmosphere
	var s = g.sound
	var world = g.village.env
	assert(not a.beam.visible and not world.fog_enabled and a.enabled)
	assert(s.players.blast.bus==s.cave_bus and s.players[60].bus!=s.cave_bus)
	var slot = AudioServer.get_bus_index(s.cave_bus)
	assert(slot>0 and not AudioServer.is_bus_effect_enabled(slot,0))
	# Below the 49m layer boundary but outside the first cave’s 8m light range.
	g.player.position = Vector3(0,-51,4)
	a.update(0)
	assert(world.fog_enabled and a.beam.visible and g.village.sun.light_energy==0)
	assert(a.zone==2 and a.art.current==-1)
	assert(s.reverb.wet>0 and AudioServer.is_bus_effect_enabled(slot,0))
	var tunnel = s.reverb.wet
	var brightness = a.beam.light_energy
	# Aim at an isolated wall close to the lamp.
	var obstacle = StaticBody3D.new()
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	obstacle.add_child(collider)
	g.add_child(obstacle)
	obstacle.global_position = g.camera.global_position-g.camera.global_basis.z*1.3
	g.set_physics_process(false)
	for i in 3: await physics_frame
	for i in 30: a.update(1.0/60)
	assert(a.beam.spot_angle>44 and a.beam.light_energy<brightness*0.8)
	assert(a.reflection>0.8)
	g.tool.reduced = true
	a.update(0)
	assert(a.beam.spot_angle==34 and is_equal_approx(a.beam.light_energy,brightness))
	assert(a.reflection==0.0)
	g.tool.reduced = false
	obstacle.free()
	g.set_physics_process(true)
	press(g,KEY_L)
	assert(not a.beam.visible and g.lamp.light_energy>0)
	assert(g.terrain.mat.get_shader_parameter("lamp_power")==0)
	press(g,KEY_L)
	press(g,KEY_ESCAPE)
	var settings = g.menu.settings
	press(g,KEY_L)
	assert(not a.enabled and settings.lamp_label.text.contains("꺼짐"))
	press(g,KEY_L)
	settings.sliders.brightness[0].value = 145
	settings.sliders.echo[0].value = 0
	settings.switches.reduced.button_pressed = true
	assert(a.beam.light_energy>brightness and not a.dust.visible)
	assert(s.reverb.wet==0 and not AudioServer.is_bus_effect_enabled(slot,0))
	settings.sliders.echo[0].value = 85
	settings.switches.mute.button_pressed = true
	assert(not AudioServer.is_bus_effect_enabled(slot,0))
	settings.switches.mute.button_pressed = false
	assert(AudioServer.is_bus_effect_enabled(slot,0))
	g.menu.dismiss()
	for i in 10:
		var p = g.expedition.chests[i].global_position
		g.player.position = p+Vector3(0,-0.61,1.7)
		a.update(0)
		assert(a.art.current==i and a.art.groups[i].visible and a.zone==i)
		assert(s.reverb.wet>tunnel)
		for j in 10:
			assert(a.art.groups[j].visible==(j==i))
	g.player.position = g.expedition.chests[0].global_position+Vector3(0,-0.61,1.7)
	g.expedition.unlock()
	a.update(0)
	assert(not a.art.locks[0].visible and not g.expedition.chests[0].get_node("Lock").visible)
	g.player.position = g.SPAWN
	a.update(0)
	assert(not world.fog_enabled and a.art.current==-1 and g.village.sun.light_energy>0)
	assert(s.reverb.wet==0 and not a.beam.visible)
	press(g,KEY_L)
	g.SaveData.write(g)
	g.free()
	assert(AudioServer.bus_count==initial)
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.atmosphere.brightness==145 and not g.atmosphere.enabled)
	assert(g.sound.echo_level==85 and g.tool.reduced)
	assert(not g.expedition.chests[0].get_node("Lock").visible)
	g.free()
	assert(AudioServer.bus_count==initial)
	DirAccess.remove_absolute(path)
	print("ATMOSPHERE PASS")
	quit()
