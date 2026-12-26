extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var path = "user://depth_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var game = scene.instantiate()
	game.save_path = path
	root.add_child(game)
	for tick in 15: await physics_frame
	assert(game.LOOT.size()==54 and game.VALUES.size()==54)
	assert(game.deposits.COLORS.size()==54 and game.Catalog.TIERS.size()==54)
	for i in game.LOOT.size():
		assert(game.Catalog.hint(i)!="")
		if i not in game.Catalog.CHESTS and i not in [30,31,32]: assert(game.deposits.ores.values().has(i))
	game.progress.upgrade(0)
	assert(game.progress.levels[0]==0)
	game.cash = 60000
	var before = game.progress.delay(200)
	for i in 6:
		game.menu.show_page(1 if i<3 else 3)
		if i<3:
			game.forge.misses[i+4] = 1
			game.bag.append(i)
		game.menu.upgrade(i)
		assert(game.progress.levels[i]==1)
		game.menu.dismiss()
	assert(game.progress.delay(200)<before)
	game.drill = true
	game.forge.ranks[2] = 2
	game.equip(2)
	var steps = 0
	var start = Time.get_ticks_usec()
	while game.player.position.y > -500 and steps<270:
		var origin = game.camera.global_position
		var query = PhysicsRayQueryParameters3D.create(origin,origin+Vector3.DOWN*4,1,[game.player.get_rid()])
		var hit = game.get_world_3d().direct_space_state.intersect_ray(query)
		assert(hit and hit.collider==game.terrain)
		game.dig(hit.position-hit.normal*0.35)
		steps += 1
		for tick in 70: await physics_frame
		game.pickup()
		assert(game.player.is_on_floor())
		var i = game.expedition.room()
		if i<0 or i>=5 or game.expedition.opened.has(i): continue
		var landing = game.player.position
		game.player.position = game.expedition.chests[i].global_position+Vector3(0,-0.6,1.6)
		if game.bag.size()==game.capacity: game.menu.discard_one()
		game.expedition.unlock()
		assert(game.discovered.has(game.Catalog.CHESTS[i]))
		game.player.position = landing
	print("depth ",game.player.position.y," steps ",steps," elapsed ms ",(Time.get_ticks_usec()-start)/1000)
	assert(game.player.position.y < -500 and game.player.position.y > -504)
	assert(game.career.ended and game.menu.shop==game.menu.ENDING)
	assert(game.expedition.visited.size()==10)
	assert(game.progress.events.size()==10 and game.expedition.opened.size()==5)
	for k in 10: assert(game.progress.order.has(k) and game.progress.events.has(k))
	game.menu.show_page(-7)
	assert(game.menu.rows[0].text.contains("%dm" % game.progress.DEPTHS[0]))
	game.menu.dismiss()
	assert(game.bag.has(29))
	game.home()
	game.menu.show_page(0)
	var cash = game.cash
	var slots = game.bag.size()
	game.menu.appraise()
	assert(game.cash==cash-80 and game.bag.size()==slots and game.progress.appraisals==1)
	assert(game.discovered.has(30) or game.discovered.has(31) or game.discovered.has(32))
	game.menu.confirm()
	game.menu.dismiss()
	var expected = game.cash
	var levels = game.progress.levels.duplicate()
	game.free()
	var loaded = scene.instantiate()
	loaded.save_path = path
	root.add_child(loaded)
	assert(loaded.cash==expected and loaded.progress.appraisals==1 and loaded.progress.record==500)
	assert(loaded.progress.levels==levels and loaded.expedition.opened.size()==5)
	loaded.progress.cross(500)
	assert(loaded.cash==expected and loaded.progress.events.size()==10)
	assert(loaded.bag.is_empty() and loaded.deepest.y < -500)
	loaded.cash = 0
	loaded.bag = [29]
	loaded.progress.appraise()
	assert(loaded.bag==[29] and loaded.progress.appraisals==1)
	loaded.cash = 50000
	for i in 6:
		for level in 4:
			if i<3:
				loaded.forge.misses[i+4] = 10
				for k in loaded.forge.recipe(i+4): loaded.bag.append_array([k,k])
			loaded.progress.upgrade(i)
		var amount = loaded.cash
		loaded.progress.upgrade(i)
		assert(loaded.progress.levels[i]==4 and amount==loaded.cash)
	loaded.free()
	DirAccess.remove_absolute(path)
	print("DEPTH PASS")
	quit()
