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
	var path = "user://house_test_%d.save" % Time.get_ticks_usec()
	var game = scene.instantiate()
	game.save_path = path
	root.add_child(game)
	var h = game.lodge
	assert(h.buried.size()==12)
	for cell in h.buried: assert(game.terrain.solid(cell))
	game.player.position = Vector3(0,0.55,7.4)
	press(game,KEY_E)
	for frame in 15: await physics_frame
	assert(h.inside and game.player.is_on_floor() and not game.tool.visible)
	h.befriend()
	assert(not h.adopted)
	for id in [0,1,2,3,6,7,26,27,28]: game.discovered[id] = true
	press(game,KEY_G)
	assert(h.page==1)
	press(game,KEY_E)
	assert(game.menu.shop==-9)
	game.menu.options.get_child(0).pressed.emit()
	assert(h.following and h.pet.visible)
	game.menu.options.get_child(1).pressed.emit()
	assert(game.menu.shop==-10)
	game.bag = [0,0]
	h.craft(0)
	assert(h.made.is_empty() and game.bag.size()==2)
	game.bag = [0,0,0,0,1,2,2,2,3]
	for i in 3: game.menu.options.get_child(i).pressed.emit()
	assert(h.made.size()==3 and game.bag.is_empty())
	game.cash = 10000
	for i in 3: h.furnish(i)
	h.furnish(1)
	assert(game.cash==9150 and not h.furniture[1].visible)
	for i in 5: h.expand(i)
	var balance = game.cash
	h.expand(0)
	assert(game.cash==balance and game.lodge.expanded.has(4) and not game.express and not game.lift)
	game.bag = [0,0]
	assert(game.total()==110)
	game.trade(2)
	assert(game.bread==2)
	game.menu.dismiss()
	press(game,KEY_R)
	assert(not h.inside and game.tool.visible)
	game.player.position = Vector3(h.buried.keys()[0])+Vector3.UP*4
	press(game,KEY_T)
	assert(h.radar=="보물" and h.scan_left>0)
	var cell = Vector3i(h.marker)
	game.drill = true
	game.equip(2)
	game.dig(Vector3(cell))
	assert(h.opened.size()==1 and h.buried.size()==11)
	h.uncover([cell])
	assert(h.opened.size()==1)
	press(game,KEY_T)
	assert(h.radar=="금속" and h.scan_left>0)
	h.enter()
	var left = h.buried.duplicate()
	game.free()
	var loaded = scene.instantiate()
	loaded.save_path = path
	root.add_child(loaded)
	h = loaded.lodge
	assert(h.inside and h.room.visible and not loaded.tool.visible)
	assert(h.opened.size()==1 and h.buried==left)
	assert(h.following and h.adopted and h.made.size()==3)
	assert(h.expanded.size()==5 and not h.furniture[1].visible)
	assert(loaded.bag==[0,0] and loaded.discovered.has(26))
	h.leave()
	loaded.deepest = Vector3(0,-12,4)
	press(loaded,KEY_V)
	assert(loaded.menu.shop==loaded.menu.TRAVEL and loaded.travel.page==1)
	assert(loaded.travel.at_terminal() and loaded.player.position.y>=0)
	loaded.travel.ride(0)
	assert(loaded.player.position.y>=0)
	loaded.travel.tier = 1
	loaded.travel.stations[0] = Vector3(0,-49.5,4)
	loaded.travel.ride(0)
	assert(loaded.player.position==loaded.travel.stations[0])
	loaded.free()
	DirAccess.remove_absolute(path)
	print("HOME PASS")
	quit()
