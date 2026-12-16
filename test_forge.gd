extends SceneTree

func _initialize():
	run.call_deferred()

# Select an actual RNG seed with a known first roll for repeatable boundaries.
func next_roll(f,roll):
	for seed_value in 5000:
		f.rng.seed = seed_value
		if f.rng.randi_range(0,99)==roll:
			f.rng.seed = seed_value
			return
	assert(false)

func run():
	var scene = load("res://main.tscn")
	var path = "user://forge_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var f = g.forge
	var book = g.menu.book
	g.cash = 50000
	g.bag = [0,0,0,0,0,1,1]
	g.lodge.tracked = 0
	g.orders.accept(0)
	f.track(0)
	assert(g.total()==0 and g.reserved(0)==5 and f.available(0)==1)
	g.held[0] = true
	assert(not f.attempt(0) and g.cash==50000)
	g.held.clear()
	assert(not f.attempt(2))
	book.open(0)
	next_roll(f,90)
	book.attempt_button.pressed.emit()
	assert(book.confirming and g.cash==50000)
	book.attempt_button.pressed.emit()
	assert(g.cash==49700 and f.level(0)==0 and g.bag.count(0)==4)
	assert(f.odds(0)==[100,0,0] and not f.attempt(0))
	assert(g.lodge.ready_to_craft(0) and g.orders.ready())
	g.menu.dismiss()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	f = g.forge
	assert(f.target==0 and f.misses[0]==1 and f.odds(0)==[100,0,0])
	g.bag.append(0)
	assert(f.attempt(0) and f.level(0)==1 and f.misses[0]==0)
	assert(g.workshop.stamina_cost()==3 and g.workshop.upgrades[0]==1)
	g.bag = [5,5,3]
	assert(f.attempt(7) and f.charm and g.bag.is_empty())
	assert(not f.attempt(7) and f.odds(0)==[85,15,0])
	g.drill = true
	g.equip(2)
	f.ranks[2] = 4
	g.workshop.upgrades[2] = 3
	g.workshop.selected[2] = 1
	g.bag = [41,41]
	assert(f.odds(2)==[45,50,5])
	for roll in 100:
		assert(f.outcome(f.odds(2),roll)==(1 if roll<45 else (0 if roll<95 else -1)))
	next_roll(f,95)
	assert(f.attempt(2) and f.level(2)==3 and f.misses[2]==1)
	assert(g.equipped==2 and g.workshop.selected[2]==1 and g.bag.is_empty())
	assert(g.tool.rank==3 and g.tool.module==1)
	g.bag = [34,34]
	next_roll(f,0)
	assert(f.attempt(2) and f.level(2)==4)
	for i in range(7,10):
		g.player.position = g.expedition.chests[i].global_position+Vector3(0,-0.55,1.5)
		g.expedition.unlock()
		assert(g.discovered.has(40+i))
		assert(g.expedition.opened.has(i))
		g.expedition.unlock()
	assert(g.bag.size()==3 and f.odds(2)==[55,45,0])
	g.bag.append_array([41,41])
	assert(not f.attempt(2))
	g.home()
	g.trade(0)
	assert(f.odds(2)==[55,45,0])
	g.bag = [41,41]
	next_roll(f,54)
	assert(f.attempt(2) and f.level(2)==5)
	assert(not f.attempt(2))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.forge.charm and g.forge.bonus()==20 and g.forge.level(2)==5)
	assert(g.workshop.selected[2]==1)
	g.free()
	DirAccess.remove_absolute(path)
	print("FORGE PASS")
	quit()
