extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var t = preload("res://terrain.gd").new()
	root.add_child(t)
	var copper = Vector3i(0,-8,0)
	t.ores[copper] = 0
	t.excavate(Vector3(0,-8,1),0.55)
	assert(t.mineral_edges.size()==1 and t.mineral_sums.size()==4)
	var tint = t.mineral_sums.values()[0]
	assert(tint.r>tint.g and tint.g>tint.b and tint.a==1)
	var before = t.mineral_sums.duplicate()
	t.rebuild()
	assert(before==t.mineral_sums)
	t.excavate(Vector3(copper),0.55)
	assert(t.mineral_edges.is_empty() and t.mineral_sums.is_empty())
	t.free()
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var m = g.menu
	var panel = m.assay_panel
	g.tool.reduced = true
	g.bag = [0,0,2]
	var items = g.bag.duplicate()
	var cash = g.cash
	m.show_page(0)
	panel.open(m)
	var view = panel.specimen
	var raw = g.deposits.loot_model(0)
	var original = raw.material_override.get_shader_parameter("purity")
	assert(raw.material_override!=view.finish and is_equal_approx(original,panel.offer.raw))
	var start = view.pivot.basis
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	view._gui_input(click)
	var motion = InputEventMouseMotion.new()
	motion.relative = Vector2(44,25)
	view._gui_input(motion)
	assert(view.pivot.basis!=start)
	click.button_index = MOUSE_BUTTON_WHEEL_UP
	view._gui_input(click)
	assert(view.zoom>1)
	var angle = view.pivot.basis
	for step in 5:
		panel.select(m,step)
		assert(is_equal_approx(view.finish.get_shader_parameter("purity"),panel.offer.purity))
		assert(view.pivot.basis==angle and view.finish.get_shader_parameter("water")==0)
		assert(g.bag==items and g.cash==cash)
	assert(view.finish.get_shader_parameter("cleaned")>0.95)
	assert(raw.material_override.get_shader_parameter("purity")==original)
	raw.free()
	click.button_index = MOUSE_BUTTON_LEFT
	click.double_click = true
	view._gui_input(click)
	assert(view.zoom==1 and view.pivot.basis.is_equal_approx(start))
	panel.cycle(m,1)
	assert(panel.kind==2 and panel.specimen.finish.get_shader_parameter("crystal"))
	assert(panel.specimen.finish.get_shader_parameter("cleaned")==0)
	g.tool.reduced = false
	panel.select(m,4)
	for i in 42: await process_frame
	assert(is_equal_approx(panel.specimen.finish.get_shader_parameter("purity"),panel.offer.purity))
	assert(panel.specimen.finish.get_shader_parameter("water")==0)
	for kind in g.assay.FEED:
		var sample = g.deposits.graded(kind,3)
		var portion = g.assay.sample(g.deposits.world_seed,kind,3)
		assert(is_equal_approx(sample.material_override.get_shader_parameter("purity"),float(portion.y)/portion.x))
		var hosts = 0
		for child in sample.get_children():
			if child.material_override==g.deposits.host_material:
				hosts += 1
				assert(child.mesh==g.deposits.nugget(100+kind))
				assert(child.material_override.albedo_texture!=null)
			else:
				assert(child.material_override==sample.material_override)
		assert(hosts==1)
		sample.free()
	g.free()
	for i in 8: await process_frame
	print("SPECIMEN PASS")
	quit()
