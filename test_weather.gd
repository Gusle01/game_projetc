extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://weather_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var town = g.village
	var w = town.weather
	assert(w.foliage.size()>0 and w.flowers.size()>0)
	assert(g.village.find_children("*","MultiMeshInstance3D",true,false).size()>1)
	assert(town.sun.visible)
	assert(w.rain==0 and w.mist==0)
	var sky = town.sky
	assert(sky.get_shader_parameter("cloud_map").get_image().has_mipmaps())
	for hour in [0.0,0.22,0.27,0.43,0.67,0.8,1.0]:
		town.update(hour)
		var disc = sky.get_shader_parameter("disc")
		assert(is_equal_approx(disc.length(),1.0))
		assert(town.sun.global_basis.z.is_equal_approx(-disc if disc.y<0 else disc))
		assert(town.sun.light_energy>=0)
	town.update(0.87)
	assert(town.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_ORTHOGONAL)
	g.atmosphere.update(0)
	assert(town.env.adjustment_enabled and town.env.glow_enabled==g.atmosphere.advanced)
	var before = sky.get_shader_parameter("drift")
	w.tick(0.1)
	town.update(0.87)
	assert(sky.get_shader_parameter("drift")>before)
	assert(w.canopies.size()==3)
	for mat in w.canopies+[w.grass]:
		assert(is_equal_approx(mat.get_shader_parameter("wind_time"),w.breeze))
	g.tool.reduced = true
	w.tick(0.1)
	town.update(0.87)
	g.atmosphere.update(0)
	assert(not town.env.glow_enabled and not town.sun.shadow_enabled)
	assert(sky.get_shader_parameter("reduced") and sky.get_shader_parameter("drift")==w.breeze)
	g.tool.reduced = false
	town.update(0.26)
	assert(town.sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	g.atmosphere.update(0)
	assert(town.env.fog_height_density>0 and town.twilight>0)
	g.day_time = 0.56
	town.update(g.day_time)
	w.tick(0.1)
	g.atmosphere.update(0)
	assert(w.rain==1 and w.surface_fog()>0 and town.env.fog_enabled)
	assert(town.lights[0].visible and town.sun.light_energy<0.2)
	var phase = w.breeze
	g.menu.show_page(2)
	for tick in 5: await physics_frame
	assert(phase==w.breeze)
	var actor = g.menu.dialogue.actor
	assert(actor.rig.find_bone("Brows")==actor.BROWS and actor.speaking>0)
	g.tool.reduced = true
	g.menu.dialogue.say("안녕하세요")
	assert(actor.quiet and actor.gesture==0 and actor.rig.get_bone_pose_rotation(actor.JAW).is_equal_approx(Quaternion.IDENTITY))
	g.menu.dismiss()
	w.tick(0.1)
	assert(w.breeze==phase and not w.shower.visible)
	g.tool.reduced = false
	g.player.position.y = -52
	g.atmosphere.update(0)
	w.tick(0.1)
	assert(w.surface_fog()==0 and not w.shower.visible)
	assert(not town.sun.visible)
	assert(not town.env.adjustment_enabled and not town.env.glow_enabled)
	assert(is_equal_approx(town.env.tonemap_exposure,0.86))
	assert(town.env.fog_height_density==0 and town.env.fog_sun_scatter==0)
	var shallow_fog = town.env.fog_density
	var shallow_light = town.env.ambient_light_energy
	assert(shallow_fog>0 and shallow_fog<0.03)
	g.player.position.y = -451
	g.atmosphere.update(0)
	if g.atmosphere.advanced:
		assert(town.env.volumetric_fog_enabled)
		assert(is_equal_approx(town.env.volumetric_fog_density,0.009))
		assert(is_equal_approx(town.env.fog_density,0.036))
	else:
		assert(is_equal_approx(town.env.fog_density,0.044))
	assert(town.env.ambient_light_energy<shallow_light)
	g.player.position.y = -52
	g.discovered[2] = true
	g.lodge.enter()
	g.atmosphere.update(0)
	w.tick(0.1)
	assert(not town.env.fog_enabled and not w.shower.visible)
	assert(not town.env.adjustment_enabled and not town.env.glow_enabled)
	assert(not town.sun.visible)
	var studio = g.lodge.interior
	assert(studio.windows.size()==4 and studio.keys.size()==2)
	assert(studio.keys[0].shadow_enabled==(g.atmosphere.advanced and not g.tool.reduced))
	g.tool.reduced = true
	g.atmosphere.update(0)
	assert(not studio.keys[0].shadow_enabled)
	g.tool.reduced = false
	var bright = studio.windows[0].light_energy
	var gallery = g.lodge.gallery
	assert(gallery.exhibited.size()==1 and gallery.panes.size()==4)
	gallery.update_light()
	var day = gallery.panes[0].get_shader_parameter("sky_color")
	town.update(0.89)
	gallery.update_light()
	assert(day!=gallery.panes[0].get_shader_parameter("sky_color") and w.rain==0)
	g.atmosphere.update(0)
	assert(studio.windows[0].light_energy<bright)
	g.lodge.leave()
	town.update(0.26)
	assert(w.mist==1 and w.surface_fog()>0.02)
	g.day_time = 0.999999
	for tick in 4: await physics_frame
	assert(w.cycle==1 and g.day_time<0.01)
	g.day_time = 0.84
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	w = g.village.weather
	assert(w.cycle==1 and w.rain==1)
	w.cycle = 2
	w.forecast(0.84)
	assert(w.rain==0)
	g.free()
	DirAccess.remove_absolute(path)
	print("WEATHER PASS")
	quit()
