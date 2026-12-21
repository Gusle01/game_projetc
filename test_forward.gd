extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var env = g.village.env
	var a = g.atmosphere
	assert(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="forward_plus")
	assert(g.SLATE is ORMMaterial3D and g.WOOD.normal_enabled)
	for key in ["forest","forest_surface","cliff","cliff_surface","gravel","gravel_surface"]:
		var map = g.terrain.mat.get_shader_parameter(key)
		assert(map is Texture2D and map.get_width()==1024 and map.get_image().has_mipmaps())
	var woods = preload("res://woodland.gd")
	for lib in [woods.FERNS,woods.ROCKS]:
		for i in lib.get_item_list():
			var m = lib.get_item_mesh(i).surface_get_material(0)
			assert(m.normal_texture and m.roughness_texture and m.albedo_texture)
	assert(woods.OUTCROP.get_item_list().size()==5)
	assert(woods.OUTCROP.get_meta("license").contains("2026 Renard Noir"))
	for id in woods.OUTCROP.get_item_list():
		assert(woods.OUTCROP.get_item_mesh(id).get_surface_count()==1)
	for tex in [woods.BARK.albedo_texture,woods.BARK.normal_texture,woods.BARK.roughness_texture]:
		assert(tex.get_image().has_mipmaps() and tex.resource_path.begins_with("res://nature/"))
	var field = g.village.field
	var patch = field.multimesh
	var initial = patch.visible_instance_count
	assert(initial>1000 and field.visible)
	var target = Vector3(4,0,1)
	var removed = g.terrain.excavate(target,0.6)
	assert(not removed.is_empty() and patch.visible_instance_count<initial)
	var after_cut = patch.visible_instance_count
	g.terrain.rebuild()
	assert(patch.visible_instance_count==after_cut)
	for cell in removed: g.terrain.holes.erase(cell)
	g.terrain.rebuild()
	assert(patch.visible_instance_count==initial)
	var tree = g.village.weather.foliage[0].mesh
	assert(tree.surface_get_material(0)==woods.BARK and tree.surface_get_material(1) is ShaderMaterial)
	assert(tree.surface_get_arrays(0)[Mesh.ARRAY_TANGENT].size()>0)
	var rendered = DisplayServer.get_name()!="headless"
	if rendered: assert(a.advanced)
	g.player.position = Vector3(0,-18,4)
	a.update(0)
	assert(not field.visible and not g.village.surroundings.visible and g.camera.far==56.0)
	assert(a.beam.visible and not g.village.sun.visible)
	if rendered:
		assert(env.ssao_enabled and env.volumetric_fog_enabled and a.beam.shadow_enabled)
		await RenderingServer.frame_post_draw
	g.tool.reduced = true
	a.update(0)
	assert(not env.ssao_enabled and not env.volumetric_fog_enabled)
	assert(env.fog_enabled and not a.dust.visible and not a.beam.shadow_enabled)
	g.tool.reduced = false
	g.player.position = g.SPAWN
	a.update(0)
	assert(field.visible and g.village.surroundings.visible and g.camera.far==105.0)
	assert(g.village.sun.visible and g.village.sun.shadow_enabled)
	assert(not env.volumetric_fog_enabled)
	if rendered:
		assert(env.ssao_enabled)
		await RenderingServer.frame_post_draw
	g.free()
	for i in 6: await process_frame
	print("FORWARD PASS")
	quit()
