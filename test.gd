extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.rng.seed = 42
	for tick in 20: await physics_frame
	assert(game.player.is_on_floor())
	for step in 14:
		var origin = game.camera.global_position
		var query = PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*4,1,[game.player.get_rid()])
		var hit = game.get_world_3d().direct_space_state.intersect_ray(query)
		assert(hit and hit.collider == game.terrain)
		game.dig(hit.position-hit.normal*0.35)
		for tick in 32: await physics_frame
		print("depth ",game.player.position.y)
	assert(game.player.position.y < -8 and game.relic)
	assert(game.bag.size()==10)
	var value = game.total()
	var last = game.player.position
	game.home()
	for tick in 15: await physics_frame
	assert(game.nearby()==0 and game.player.is_on_floor())
	game.trade(game.nearby())
	assert(game.bag.is_empty() and game.cash==value+300)
	game.cash = 1100
	for shop in [1,2,3,4,4]: game.trade(shop)
	assert(game.player.position==last and game.cash==0 and game.maximum==120)
	assert(game.bread==1 and game.drill)
	game.trade(2)
	assert(game.bread==1)
	print("PASS")
	quit()
