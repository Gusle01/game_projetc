extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var settings = g.menu.settings
	var field = g.village.field.multimesh
	var initial = field.visible_instance_count
	var path = "user://graphics_%d.cfg"%Time.get_ticks_usec()
	g.menu.show_page(-4)
	assert(g.graphics.quality==2 and settings.quality_buttons[2].disabled)
	settings.quality_buttons[0].pressed.emit()
	assert(is_equal_approx(root.scaling_3d_scale,0.7) and field.visible_instance_count<initial/2)
	assert(not g.village.sun.shadow_enabled and not g.tool.reduced)
	g.village.update(0.5)
	assert(not g.village.sun.shadow_enabled)
	g.player.position = Vector3(0,-42,4)
	g.atmosphere.update(0.1)
	assert(g.atmosphere.beam.visible and not g.atmosphere.beam.shadow_enabled)
	assert(not g.village.env.ssao_enabled and not g.village.env.volumetric_fog_enabled)
	settings.limit_buttons[2].pressed.emit()
	settings.fps_button.pressed.emit()
	assert(Engine.max_fps==60 and g.graphics.show_fps)
	g.save_path = g.Preferences.DEFAULT_SAVE
	assert(g.Preferences.save_local(g,path))
	settings.select_cap(0)
	settings.select_quality(1)
	settings.toggle_counter()
	assert(is_equal_approx(root.scaling_3d_scale,0.85) and Engine.max_fps==0)
	g.Preferences.load_local(g,path)
	assert(g.graphics.show_fps and Engine.max_fps==60 and g.graphics.quality==0)
	g.save_path = ""
	g.player.position = g.SPAWN
	settings.select_quality(2)
	settings.select_cap(0)
	assert(root.scaling_3d_scale==1.0 and g.village.sun.shadow_enabled)
	assert(field.visible_instance_count==initial)
	g.free()
	DirAccess.remove_absolute(path)
	print("GRAPHICS PASS")
	quit()
