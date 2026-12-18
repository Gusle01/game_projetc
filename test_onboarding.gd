extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	var d = g.deposits
	assert(g.guide.starting_aim())
	g.bag = [0]
	assert(not g.guide.ready_to_sell() and g.guide.destination()==-1)
	g.trade(0)
	assert(g.cash==50 and g.guide.lesson()==0)
	g.bag = [0,1,2]
	g.held[2] = true
	assert(not g.guide.ready_to_sell())
	g.held.clear()
	assert(g.guide.ready_to_sell() and g.guide.destination()==0)
	m.show_page(0)
	m.confirm()
	assert(g.cash==250 and g.guide.lesson()==3)
	m.show_page(1)
	assert(m.steel_shortcut() and m.options.get_child(1).get_node("Offer").primary)
	var interact = InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	g._input(interact)
	assert(g.steel and g.cash==30 and g.guide.goal().contains("%dm" % g.layout.capsule_depth()))
	g.relic = true
	assert(g.guide.goal().contains("%dm" % g.expedition.depth(0)))
	g.discovered[6] = true
	assert(g.guide.goal().contains("%dm" % g.expedition.depth(1)))
	g.social.points[1] = 50
	g.cash = 810
	m.show_page(1)
	m.options.get_node("Quantity").get_child(2).pressed.emit()
	assert(m.batches==3 and m.options.get_child(1).get_node("Offer").price=="486원")
	m.options.get_child(1).pressed.emit()
	assert(g.blasting.stock==3 and g.cash==324)
	var supplies = m.options.get_child(2)
	assert(supplies.get_child(1).disabled)
	supplies.get_child(0).pressed.emit()
	assert(g.travel.stock==3 and g.cash==108)
	g.building.buy(3)
	assert(g.building.wood==5 and g.cash==108)
	g.cash = 270
	m.refresh()
	m.options.get_child(2).get_child(2).pressed.emit()
	assert(g.building.wood==20 and g.cash==0)
	g.cash = 215
	g.lodge.expanded[2] = true
	g.social.points[2] = 90
	m.show_page(2)
	assert(m.batches==1)
	m.select_quantity(5)
	m.confirm()
	assert(g.bread==10 and g.cash==0 and m.action.disabled)
	g.trade(2,-1)
	assert(g.cash==0 and g.bread==10)
	m.dismiss()
	g.travel.stones = 0
	g.travel.stock = 0
	assert(g.guide.return_tip().contains("사다리 제작"))
	var first = Vector3i(0,0,4)
	for i in 4: d.ores[first+Vector3i.DOWN*i] = 0
	d.ores[first+Vector3i.DOWN*4] = 2
	d.balance_starter()
	assert(d.ores[first+Vector3i.DOWN*3]==2 and d.ores[first+Vector3i.DOWN*4]==0)
	g.free()
	print("ONBOARDING PASS")
	quit()
