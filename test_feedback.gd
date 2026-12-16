extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	var slots = g.hud.slots
	for tick in 5: await physics_frame
	assert(slots.selected==0 and not slots.owned[2])
	g.equip(2)
	assert(g.equipped==0)
	g.drill = true
	g.equip(2)
	g.bread = 2
	g.stamina = 20
	g.eat()
	for tick in 3: await physics_frame
	assert(slots.selected==2 and slots.owned[2] and slots.bread==1)
	g.hud.compact = true
	await process_frame
	await process_frame
	assert(not slots.visible)
	g.hud.compact = false
	g.bag = [0,0,0,1,2]
	g.lodge.tracked = 0
	m.show_page(-1)
	for tick in 18: await process_frame
	assert(not m.tip.visible)
	assert(m.tip.FLAVOR.size()==m.tip.Catalog.NAMES.size())
	for id in m.tip.Catalog.NAMES.size():
		assert(not m.tip.describe(g,id)[0].is_empty())
	var motion = InputEventMouseMotion.new()
	motion.position = m.inventory[0].item.get_global_rect().get_center()
	root.push_input(motion,true)
	for tick in 18: await process_frame
	assert(m.tip.visible and m.tip.kind==0 and m.tip.details[1].contains("판매 가능 1개"))
	assert(not m.tip.get_global_rect().has_point(motion.position))
	m.show_page(-2)
	assert(not m.tip.visible)
	for tick in 5: await process_frame
	motion.position = m.rows[0].get_global_rect().get_center()
	assert(m.tip.item_at(motion.position)==-1)
	m.dismiss()
	assert(not paused and m.exit_shade.visible)
	g.tool.reduced = true
	g.lodge.tracked = -1
	for roll in [51,99,2]:
		g.forge.ranks[2] = 4
		g.forge.misses[2] = 0
		g.cash = 15000
		g.bag = [41,41]
		for seed_value in 5000:
			g.forge.rng.seed = seed_value
			if g.forge.rng.randi_range(0,99)==roll:
				g.forge.rng.seed = seed_value
				break
		m.book.open(2)
		assert(not m.exit_shade.visible)
		m.book.attempt()
		assert(not m.book.feedback.visible)
		m.book.attempt()
		assert(m.book.feedback.visible and not m.book.feedback.is_processing())
		assert(m.book.feedback.delta=={51:0,99:-1,2:1}[roll])
	m.dismiss()
	assert(not paused and not m.exit_shade.visible)
	g.free()
	print("FEEDBACK PASS")
	quit()
