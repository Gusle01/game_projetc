extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://orders_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var m = g.menu
	var o = g.orders
	assert(o.active==-1 and o.offers()==[0,3])
	o.accept(9)
	assert(o.active==-1)
	g.lodge.tracked = 0
	g.bag = [0,0,1,0,1,0,0,3]
	m.show_page(-5)
	m.options.get_child(0).pressed.emit()
	assert(m.shop==m.ORDERS and m.options.get_child_count()==2)
	m.options.get_child(0).pressed.emit()
	assert(o.active==0 and o.ready() and o.price(0)==224)
	assert(g.reserved_count()==6 and g.total()==275)
	assert(not o.deliver() and g.cash==0)
	m.dismiss()
	assert(m.shop==-5)
	m.dismiss()
	g.home()
	g.trade(0)
	assert(g.cash==275 and g.bag.count(0)==4 and g.bag.count(1)==2)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	m = g.menu
	o = g.orders
	assert(o.active==0 and o.ready())
	g.held[0] = true
	assert(not o.ready() and not o.deliver())
	g.held.erase(0)
	g.lodge.expanded[0] = true
	assert(o.price(0)==240)
	m.show_page(0)
	m.show_page(m.ORDERS)
	assert(m.options.get_child_count()==2 and not m.options.get_child(0).disabled)
	m.options.get_child(0).pressed.emit()
	assert(g.cash==515 and o.completed==1 and o.active==-1)
	assert(m.title.text=="납품 완료" and m.info.text.contains("240원"))
	assert(g.lodge.ready_to_craft(0) and g.bag==[0,1,0])
	m.complete_order()
	assert(not o.deliver() and g.cash==515)
	m.dismiss()
	assert(m.shop==0)
	g.lodge.craft(0)
	assert(g.bag.is_empty())
	o.accept(1)
	g.bag = [1,1,0]
	assert(o.ready() and g.total()==0)
	o.cancel()
	assert(o.active==-1 and g.total()==187)
	g.progress.record = 200
	var seen = {}
	for n in 7:
		o.completed=n
		for id in o.offers(): seen[id] = true
	assert(seen.size()==o.JOBS.size())
	o.completed=7
	assert(o.offers()==[1,9])
	o.accept(9)
	assert(not o.ready())
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.orders.active==9 and g.orders.completed==7)
	g.free()
	DirAccess.remove_absolute(path)
	print("ORDERS PASS")
	quit()
