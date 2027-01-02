extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var book = g.menu.book
	var forge = g.forge
	g.cash = 100000
	g.steel = true
	g.drill = true
	g.rewarded = true
	g.progress.levels = [1,2,1,0,0,0]
	g.lodge.expanded[1] = true
	for i in 4:
		g.engraving.tiers[i] = 1
		g.engraving.options[i] = 0
		forge.service.wear[i] = 174
		for rank in 5:
			g.equip((i+1)%4)
			var held = g.equipped
			var price = forge.cost(i)
			var cash = g.cash
			g.bag.clear()
			var needs = forge.recipe(i)
			for k in needs:
				for n in needs[k]: g.bag.append(k)
			var bag = g.bag.duplicate()
			forge.misses[i] = 9
			book.open(i)
			assert(book.view.rank==rank and book.view.size.y>200)
			var predicted = book.tool_stats(rank+1)
			assert(predicted[0]<book.tool_stats(rank)[0])
			book.show_rank(rank+1)
			assert(book.view.rank==rank+1 and forge.level(i)==rank)
			assert(g.equipped==held and g.cash==cash and g.bag==bag)
			for tick in 4: await process_frame
			var before = book.attempt_button.global_position
			book.attempt()
			for tick in 4: await process_frame
			assert(book.confirming and book.view.rank==rank+1 and g.bag==bag)
			assert(before.distance_to(book.attempt_button.global_position)<1)
			book.cancel()
			assert(book.view.rank==rank and g.cash==cash)
			book.attempt()
			book.attempt()
			assert(forge.level(i)==rank+1 and g.cash==cash-price and g.bag.is_empty())
			g.equip(i)
			assert(is_equal_approx(predicted[0],g.dig_interval(0)))
			assert(is_equal_approx(predicted[1],g.dig_radius()))
			assert(predicted[2]==g.workshop.stamina_cost())
			if rank==0: g.workshop.improve(1 if i%2==0 else 2)
		assert(book.attempt_button==null and book.view.rank==5)
		book.inspect(true)
		book.preview(0)
		assert(forge.level(i)==5 and book.view.rank==0)
		book.inspect(false)
		assert(book.view.rank==5)
	g.free()
	print("GEAR COMPARISON PASS")
	quit()
