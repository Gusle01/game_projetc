extends SceneTree

func _initialize():
	run.call_deferred()

func key(g,code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func run():
	var scene = load("res://main.tscn")
	var path = "user://workshop_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	for tick in 8: await physics_frame
	var w = g.workshop
	assert(w.centers.size()==3 and w.veins.size()==15)
	for cell in w.veins:
		assert(g.terrain.solid(cell) and g.deposits.visible_ores.has(cell))
	w.buy(0)
	assert(w.freight==0 and not w.art.crane.visible)
	g.cash = 50000
	key(g,KEY_U)
	var m = g.menu
	assert(m.shop==m.WORKSHOP and m.visible and not m.action.visible)
	m.options.get_child(1).pressed.emit()
	assert(w.freight==1 and g.cash==48200 and w.art.crane.visible)
	m.options.get_child(3).pressed.emit()
	assert(w.robot and g.cash==45800 and w.art.windmill.visible)
	m.options.get_child(0).get_child(1).pressed.emit()
	w.improve(2)
	assert(g.cash==45800 and w.selected[0]==0)
	assert(m.shop==m.BOOK)
	g.forge.misses[0] = 1
	g.bag = [0]
	m.book.open(0)
	m.book.attempt_button.pressed.emit()
	assert(g.forge.ranks[0]==0)
	m.book.attempt_button.pressed.emit()
	assert(w.stamina_cost()==3)
	w.improve(1)
	assert(is_equal_approx(w.delay_factor(),0.88*0.92))
	w.improve(2)
	assert(is_equal_approx(w.radius_bonus(),0.2) and is_equal_approx(w.delay_factor(),0.92))
	var money = g.cash
	w.improve(1)
	assert(g.cash==money)
	m.dismiss()
	g.steel = true
	g.drill = true
	g.rewarded = true
	for i in [1,2,3]:
		g.equip(i)
		g.forge.misses[i] = 1
		g.bag = g.forge.recipe(i).keys()
		assert(g.forge.attempt(i))
		if i==1: assert(w.stamina_cost()==2)
		if i==2: assert(is_equal_approx(w.delay_factor(),0.85))
		if i==3: assert(is_equal_approx(w.radius_bonus(),0.25))
	key(g,KEY_C)
	assert(g.lodge.radar=="광맥" and g.lodge.scan_left==15)
	var cell = g.lodge.marker_cell
	var centers = w.centers.duplicate(true)
	g.player.position = Vector3(centers[0][0])+Vector3.DOWN*1.45
	g.dig(Vector3(cell))
	assert(g.deposits.loose.has(cell))
	var before = g.cash
	w.buy(0)
	assert(g.cash==before)
	g.lodge.tracked = 0
	g.orders.accept(0)
	g.held[2] = true
	g.capacity = 12
	g.bag = [0,0,0,0,0,1,1,2,29,6,13,3]
	assert(w.send(true)==2 and g.bag.size()==12 and w.cargo.is_empty())
	assert(w.send()==2 and w.cargo==[0,3] and g.bag==[0,0,0,0,1,1,2,29,6,13])
	assert(g.cash==before and w.quote()==275)
	w.withdraw()
	w.sell()
	assert(w.cargo==[0,3])
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	w = g.workshop
	assert(w.robot and w.freight==1 and w.cargo==[0,3] and w.centers==centers)
	assert(w.selected[0]==1 and g.deposits.loose.has(cell))
	assert(g.deposits.take(cell)==w.veins[cell])
	key(g,KEY_C)
	assert(g.lodge.marker_cell!=cell)
	g.player.rotation.y = PI
	g.bag.append(1)
	g.deposits.drop(4,g.player.position+Vector3.UP*0.3)
	key(g,KEY_F)
	assert(w.cargo.size()==4 and g.bag.size()==10)
	w.toggle()
	g.bag.append(3)
	g.deposits.drop(4,g.player.position+Vector3.UP*0.3)
	key(g,KEY_F)
	assert(w.cargo.size()==4 and g.bag.size()==12)
	g.bag.clear()
	g.bag.append(29)
	for j in 14: g.bag.append(3)
	assert(w.send()==12 and w.cargo.size()==16 and g.bag.size()==3)
	assert(w.send()==0)
	g.home()
	w.withdraw()
	assert(g.bag.size()==12 and w.cargo.size()==7)
	g.lodge.expanded[0] = true
	assert(w.quote()==1732)
	before = g.cash
	g.player.position = w.art.crane.position+Vector3.BACK
	key(g,KEY_E)
	assert(g.menu.shop==g.menu.WORKSHOP and g.menu.workbench.tab==2)
	key(g,KEY_U)
	assert(not g.menu.visible)
	g.home()
	g.menu.show_page(0)
	assert(g.bag.has(29) and g.menu.info.text.contains("미감정"))
	g.menu.options.get_child(-1).pressed.emit()
	assert(g.menu.shop==g.menu.WORKSHOP)
	g.menu.options.get_child(-1).pressed.emit()
	w.sell()
	assert(w.cargo.is_empty() and g.cash==before+1732 and g.bag.size()==12)
	for i in 3: w.buy(0)
	assert(w.freight==3 and g.cash==before+1732-10800)
	g.menu.dismiss()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	w = g.workshop
	assert(w.freight==3 and not w.automatic and w.cargo.is_empty())
	assert(not g.deposits.loose.has(cell) and g.deposits.collected.has(cell))
	assert(g.cash==before+1732-10800 and g.bag.size()==12)
	g.free()
	DirAccess.remove_absolute(path)
	print("WORKSHOP PASS")
	quit()
