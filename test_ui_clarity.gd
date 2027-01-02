extends SceneTree
const Loc = preload("res://locales.gd")

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	for tick in 4: await physics_frame
	var m = g.menu
	var body = g.lower_body
	g.camera.rotation.x = -1.0
	body.update_pose(g,0.016)
	var rest = body.boots[0].position
	assert(not g.hud.focus_ground())
	g.camera.rotation.x = -1.52
	var pose = g.camera.transform
	body.update_pose(g,0.016)
	assert(g.hud.focus_ground() and pose==g.camera.transform)
	assert(body.boots[0].position.z>rest.z+0.18 and body.boots[0].position.x<rest.x)
	g.building.selecting = 0
	assert(not g.hud.focus_ground())
	g.building.selecting = -1
	g.cash = 120
	g.bag = [0,0,2]
	g.held[2] = true
	g.travel.debt = 30
	for lang in ["en","ja","ko"]:
		Loc.select(lang)
		m.show_page(-1)
		assert(m.info.text.contains(g.hud.money(70)))
		assert(not m.inventory[1].selling.visible and m.inventory[1].price.text==Loc.t("전량 보관"))
		m.show_page(0)
		assert(m.dialogue.summary.fallback[3]==190)
		assert(m.action.text.contains("70") and not m.dialogue.speech.text.contains("100"))
		# Start on the locked pick, then switch to the equipped spade and back.
		m.book.open(1)
		assert(m.book.view.rig.kind==1 and m.book.view.current==-1)
		assert(m.book.stat_change(0,0.98,0.9016).begins_with("−0.078"))
		assert(m.book.stat_change(1,1.0,1.15)=="+0.15 m")
		assert(m.book.stat_change(2,5,3)=="−2" and m.book.stat_change(2,3,3)=="—")
		assert(m.book.passive_value(4,4)=="100%" and m.book.passive_value(5,2)=="+24%")
		assert(m.book.passive_value(6,3)=="+0.45 m")
		for i in 8:
			m.book.open(i)
			for tick in 4: await process_frame
			assert(m.book.index==i and m.book.view.visible==(i<4))
			if i<4: assert(m.book.view.rig.kind==i)
	m.show_page(0)
	m.confirm()
	assert(g.cash==190 and g.bag==[2] and g.travel.debt==0)
	for tick in 4: await physics_frame
	g.free()
	print("UI CLARITY PASS")
	quit()
