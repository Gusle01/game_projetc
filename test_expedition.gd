extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var path = "user://expedition_%d.save" % Time.get_ticks_usec()
	var game = load("res://main.tscn").instantiate()
	game.save_path = path
	root.add_child(game)
	for tick in 20: await physics_frame
	game.steel = true
	game.forge.ranks[1] = 2
	game.equip(1)
	var durations = []
	var goal = game.expedition.FLOORS[1]-3
	for step in 95:
		if game.player.position.y < goal: break
		var origin = game.camera.global_position
		var query = PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*4,1,[game.player.get_rid()])
		var hit = game.get_world_3d().direct_space_state.intersect_ray(query)
		# On a cave lip the capsule (radius 0.32 m) can stand on an edge
		# while the ray through its center points into empty space.
		if hit.is_empty() and game.player.is_on_floor():
			var normal = game.player.get_floor_normal()
			var offset = Vector3(-normal.x,0,-normal.z).normalized()*0.28
			query.to += offset
			hit = game.get_world_3d().direct_space_state.intersect_ray(query)
		assert(hit and hit.collider==game.terrain,"seed=%d step=%d origin=%s floor=%s hit=%s" % [game.deposits.world_seed,step,origin,game.player.get_floor_normal(),hit])
		var start = Time.get_ticks_usec()
		game.dig(hit.position-hit.normal*0.35)
		durations.append(Time.get_ticks_usec()-start)
		for tick in 65: await physics_frame
		# A shaft can open onto a tall randomized cave. Allow the descent
		# to finish before pickup, but fail if there is no landing.
		for extra in 65:
			if game.player.is_on_floor() or game.player.velocity.y>=0: break
			await physics_frame
		game.pickup()
		assert(game.player.is_on_floor(),"seed=%d step=%d pos=%s velocity=%s" % [game.deposits.world_seed,step,game.player.position,game.player.velocity])
		var i = game.expedition.room()
		if i<0 or game.expedition.opened.has(i): continue
		assert(game.expedition.visited.has(i))
		var landing = game.player.position
		var chest = game.expedition.chests[i]
		game.player.position = chest.global_position+Vector3(0,-0.6,1.6)
		assert(game.expedition.nearby()==i)
		while game.bag.size()<game.capacity: game.bag.append(0)
		assert(game.bag.size()==game.capacity)
		game.expedition.unlock()
		assert(not game.expedition.opened.has(i))
		game.menu.show_page(-1)
		game.menu.discard_one()
		game.menu.dismiss()
		game.expedition.unlock()
		game.expedition.unlock()
		assert(game.bag.count(6+i)==1 and game.discovered.has(6+i))
		game.player.position = landing
	assert(game.expedition.opened.size()==2 and game.player.position.y < goal)
	durations.sort()
	print("dig CPU median / max (us) ", durations[durations.size()/2], " / ", durations.max())
	game.home()
	var earnings = game.cash+game.total()
	game.trade(0)
	game.free()
	var restored = load("res://main.tscn").instantiate()
	restored.save_path = path
	root.add_child(restored)
	assert(restored.cash==earnings and restored.bag.is_empty())
	assert(restored.expedition.opened.size()==2 and restored.expedition.visited.size()==2)
	for i in 2:
		assert(restored.discovered.has(6+i))
		restored.player.position = restored.expedition.chests[i].global_position+Vector3.BACK
		restored.expedition.enter(i)
		restored.expedition.unlock()
		assert(restored.bag.is_empty() and restored.cash==earnings)
	restored.free()
	DirAccess.remove_absolute(path)
	print("EXPEDITION PASS")
	quit()
