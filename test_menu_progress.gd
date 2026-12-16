extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	g.started = false
	m.show_page(-3)
	assert(not m.title_scene.resume)
	g.resumed = true
	g.progress.record = 93.4
	g.cash = 3580
	for i in [0,2,3,6,8,9,10]: g.discovered[i] = true
	m.show_page(-3)
	assert(m.title_scene.resume and m.title_scene.finds==7)
	assert(m.title_scene.wallet=="3,580원" and m.title_scene.best==93.4)
	m.confirm()
	m.show_page(-2)
	m.filter_bar.get_child(1).pressed.emit()
	assert(m.page_count==2 and m.rows[1].heading==g.LOOT[2])
	await check_paging(m,0)
	assert(m.rows[0].heading==g.LOOT[10] and not m.rows[1].visible)
	m.filter_bar.get_child(2).pressed.emit()
	assert(m.page==0 and m.page_count==8)
	assert(m.icons[0].kind==-1 and m.rows[0].marker=="?" and m.rows[0].detail==g.Catalog.hint(1))
	for i in g.LOOT.size(): g.discovered[i] = true
	m.refresh()
	assert(m.page_count==1 and m.rows[0].text.contains("모든"))
	m.show_page(-5)
	assert(not m.filter_bar.visible and m.rows[2].trailing=="다음 목표")
	g.solved = true
	m.refresh()
	assert(m.rows[3].trailing=="다음 목표")
	g.workshop.freight = 1
	g.workshop.cargo = [0,1,2,3,4,5]
	m.workbench.open(m)
	assert(m.workbench.overview.visible)
	m.workbench.open(m,2)
	assert(not m.workbench.overview.visible and m.page_count==2)
	await check_paging(m,1)
	assert(m.rows[0].heading==g.LOOT[5])
	g.workshop.withdraw()
	m.refresh()
	assert(m.page==0 and m.page_count==1 and g.workshop.cargo.is_empty())
	m.show_page(-2)
	assert(m.journal_filter==0)
	g.free()
	print("MENU PROGRESS PASS")
	quit()

func check_paging(m,slot):
	for i in 6: await process_frame
	var pos = m.options.get_child(slot).global_position
	var e = InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_RIGHT
	m.game._input(e)
	for i in 6: await process_frame
	assert(m.page==1 and m.options.get_child(slot).global_position.is_equal_approx(pos))
	assert(m.card.global_position.y>=0 and m.card.get_global_rect().end.y<=720)
