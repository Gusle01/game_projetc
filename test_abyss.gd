extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var abyss = g.expedition.abyss
	g.stamina = 50
	for i in [0,2]:
		g.player.position = abyss.pools[i].position
		var initial = g.stamina
		for tick in 16: await physics_frame
		assert(g.expedition.room()==7+i/2)
		assert(g.stamina>initial if i==0 else g.stamina<initial)
		g.menu.book.open(0)
		var still = g.stamina
		for tick in 6: await process_frame
		assert(g.stamina==still)
		g.menu.dismiss()
	g.player.position = g.expedition.chests[9].global_position+Vector3.BACK
	g.progress.record = 500
	for id in [47,48,49]:
		g.discovered[id] = true
		var obj = g.lodge.replica(id)
		assert(obj.get_child_count()==2)
		obj.free()
	assert(g.menu.journey.challenges()[7][2]==4)
	g.free()
	print("ABYSS PASS")
	quit()
