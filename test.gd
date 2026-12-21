extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://test_%d.save" % Time.get_ticks_usec()
	root.add_child(game)
	for tick in 20: await physics_frame
	assert(game.player.is_on_floor())
	game.steel = true
	game.equip(1)
	for step in 14:
		var origin = game.camera.global_position
		var query = PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*4,1,[game.player.get_rid()])
		var hit = game.get_world_3d().direct_space_state.intersect_ray(query)
		assert(hit and hit.collider == game.terrain)
		game.dig(hit.position-hit.normal*0.35)
		for tick in 32: await physics_frame
		game.pickup()
		print("depth ",game.player.position.y)
	assert(game.player.position.y < -8 and not game.relic)
	assert(game.bag.size()==10)
	var value = game.total()
	game.dig(Vector3(game.layout.data.capsule))
	assert(game.relic and game.cash==300)
	var last = game.player.position
	game.home()
	for tick in 15: await physics_frame
	assert(game.nearby()==0 and game.player.is_on_floor())
	game.menu.show_page(game.nearby())
	game.menu.confirm()
	game.menu.dismiss()
	assert(game.bag.is_empty() and game.cash==value+300)
	game.cash = 800
	for shop in [1,2,3]: game.trade(shop)
	game.lift = true
	game.player.position = game.shops[4]+Vector3.BACK*2
	game.legacy_return(false)
	assert(game.player.position==last and game.cash==0 and game.maximum==120)
	assert(game.bread==1 and game.drill)
	game.trade(2)
	assert(game.bread==1)
	game.pickup()
	assert(not game.bag.is_empty())
	game.cash = 400
	game.trade(1)
	game.express = true
	game.player.position = game.shops[4]+Vector3.BACK*2
	game.legacy_return(true)
	assert(game.express and game.capacity==20 and game.cash==0)
	var holes = game.terrain.holes
	var ores = game.deposits.ores
	var taken = game.deposits.collected
	var inventory = game.bag.duplicate()
	var path = game.save_path
	game.free()
	var loaded = load("res://main.tscn").instantiate()
	loaded.save_path = path
	root.add_child(loaded)
	assert(loaded.terrain.holes==holes and loaded.deposits.ores==ores)
	assert(loaded.deposits.collected==taken and loaded.bag==inventory)
	assert(loaded.player.position==last and loaded.deepest==last)
	assert(loaded.express and loaded.relic and loaded.drill and loaded.capacity==20)
	assert(loaded.maximum==120 and loaded.bread==1 and loaded.lift)
	for p in taken: assert(not loaded.deposits.visible_ores.has(p))
	for tick in 15: await physics_frame
	assert(loaded.player.is_on_floor())
	loaded.stamina = 10
	loaded.menu.show_page(-1)
	loaded.menu.confirm()
	assert(loaded.bread==0 and loaded.stamina==70)
	loaded.menu.dismiss()
	loaded.player.position = Vector3(0,-3,4)
	loaded.home()
	assert(loaded.deepest==last and loaded.checkpoint.y==-3)
	loaded.player.position = loaded.shops[4]+Vector3.BACK*2
	loaded.legacy_return(true)
	assert(loaded.player.position==last)
	loaded.free()
	DirAccess.remove_absolute(path)
	print("PASS")
	quit()
