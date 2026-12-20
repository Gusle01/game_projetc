extends SceneTree

func _initialize():
	run.call_deferred()

func press(game,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._input(key)

func run():
	var scene = load("res://main.tscn")
	var path = "user://town_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var t = g.town
	assert(g.village.kit.attic_window.visible)
	for lot in g.village.kit.lots: assert(lot.visible)
	g.cash = 0
	t.build(0)
	assert(not t.built[0])
	g.cash = 10000
	press(g,KEY_P)
	assert(g.menu.visible and g.menu.shop==g.menu.TOWN)
	t.build(0)
	t.build(0)
	t.build(1)
	for lot in g.village.kit.lots: assert(not lot.visible)
	assert(g.cash==8000 and t.level()==1)
	g._physics_process(10)
	assert(t.mined==0)
	press(g,KEY_P)
	assert(not g.menu.visible)
	for i in 300: t.tick(1)
	assert(t.copper==6)
	g.bag = [2,2,2]
	g.held[2] = true
	t.refine(1)
	assert(t.recipe==-1 and g.bag.size()==3)
	g.held.clear()
	t.refine(1)
	assert(t.recipe==1 and g.bag.is_empty())
	t.toggle()
	t.tick(12)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	t = g.town
	for lot in g.village.kit.lots: assert(not lot.visible)
	assert(t.automatic and t.recipe==1 and t.refined>0.5 and t.copper==6)
	t.tick(11)
	assert(t.stock==[0,1,0] and t.recipe==0 and t.copper==3)
	g.bag = [0,0,0]
	for i in 500: t.tick(1)
	assert(t.stock==[2,1,0] and t.copper==6 and g.bag.size()==3)
	g.player.position.y = -10
	t.sell(false)
	t.build(2)
	for lot in g.village.kit.lots: assert(not lot.visible)
	assert(g.cash==8000 and not t.built[2])
	g.player.position = t.art.FRONT[0]
	press(g,KEY_E)
	assert(g.menu.shop==g.menu.TOWN)
	t.sell(false)
	t.sell(false)
	assert(g.cash==9110 and t.copper==3 and t.recipe==0)
	t.build(2)
	assert(not g.village.kit.attic_window.visible)
	assert(t.capacity()==15 and t.slots()==8)
	t.sell(true)
	assert(g.cash==7460 and t.copper==0)
	t.toggle()
	t.tick(25)
	g.lodge.tracked = 0
	t.refine(0)
	assert(t.recipe==-1 and g.bag.size()==3)
	g.lodge.tracked = -1
	for i in 5: g.lodge.expand(i)
	assert(t.level()==3 and t.art.decorations.get_child_count()==12)
	g.free()
	# v0.20 stores expanded shops but has no town data.
	var file = FileAccess.open(path,FileAccess.READ)
	var previous = file.get_var()
	file.close()
	previous.erase("town")
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_var(previous)
	file.close()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	for lot in g.village.kit.lots: assert(lot.visible)
	for i in 5: assert(g.village.has_node("ShopLoft%d" % i))
	assert(g.resumed and g.town.level()==2 and g.town.built.count(true)==0)
	assert(g.cash==previous.cash and g.bag==previous.bag and g.town.units()==0)
	g.free()
	DirAccess.remove_absolute(path)
	print("TOWN PASS")
	quit()
