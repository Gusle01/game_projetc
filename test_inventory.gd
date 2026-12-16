extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://inventory_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.bag = [0,0,0,1,2,5,6,10,13,29]
	var m = g.menu
	m.show_page(-1)
	m.plan.cards[0].pressed.emit()
	assert(g.lodge.tracked==0 and g.reserved_count()==3 and g.reserved(0)==2)
	assert(g.lodge.ready_to_craft(0) and g.guide.goal().contains("제작대"))
	assert(not m.inventory[0].drop.disabled and m.inventory[1].drop.disabled)
	m.inventory[2].hold.pressed.emit()
	assert(g.held.has(2) and m.inventory[2].drop.disabled)
	assert(g.total()==50+260+750+210+1500+100)
	m.inventory[0].drop.pressed.emit()
	assert(g.bag.count(0)==2 and g.deposits.loose.size()==1)
	m.discard_one(1)
	assert(g.bag.count(1)==1)
	m.turn_page(2)
	assert(m.inventory[1].kind==29 and m.inventory[1].drop.disabled)
	m.inventory[1].hold.pressed.emit()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.lodge.tracked==0 and g.reserved_count()==5)
	assert(g.held.has(2) and g.held.has(29))
	assert(g.total()==2720)
	m = g.menu
	g.lodge.expanded[0] = true
	m.show_page(0)
	assert(g.total()==2992 and m.action.text.contains("2992"))
	m.confirm()
	assert(g.cash==2992 and g.bag==[0,0,1,2,29])
	assert(m.action.disabled and g.total()==0)
	m.confirm()
	assert(g.cash==2992 and g.bag.size()==5)
	m.inventory[2].hold.pressed.emit()
	assert(g.total()==99)
	m.confirm()
	assert(g.bag==[0,0,1,29] and g.cash==3091)
	g.lodge.craft(0)
	assert(g.lodge.made.has(0) and g.lodge.tracked==-1 and g.bag==[29])
	m.show_page(-1)
	assert(m.plan.cards[0].disabled)
	m.plan.cards[1].pressed.emit()
	m.plan.cards[1].pressed.emit()
	assert(g.lodge.tracked==-1)
	g.free()
	DirAccess.remove_absolute(path)
	print("INVENTORY PASS")
	quit()
