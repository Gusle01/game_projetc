extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var path = "user://guide_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.guide.goal().contains("발밑"))
	g.bag = [0,0,0,0,0,0,0,0,0,0]
	assert(g.guide.goal().contains("매입소"))
	g.player.position.y = -5
	assert(g.guide.goal().contains("사다리 제작"))
	g.travel.stock = 1
	g.travel.stones = 1
	assert(g.guide.goal().contains("사다리") and g.guide.goal().contains("귀환석 5초"))
	g.home()
	assert(g.guide.goal().contains("매입소"))
	g.trade(0)
	assert(g.cash==500 and g.guide.goal().contains("철물점"))
	g.trade(1)
	assert(g.drill and g.guide.goal().contains("연구소"))
	for i in 3:
		var pos = g.guide.actors[i].position + Vector3.BACK*1.55
		g.player.position = pos
		assert(g.guide.nearby()==i)
		g.menu.show_page(-8)
		g.guide.choose(i,false)
		assert(not g.guide.completed.has(i))
		g.menu.dismiss()
		g.player.position = g.expedition.chests[i+2].global_position+Vector3.BACK
		assert(g.guide.nearby()==-1)
		g.expedition.unlock()
		g.trade(0)
		g.player.position = pos
		g.menu.show_page(-8)
		var money = g.cash
		g.menu.help_local(i==1)
		assert(g.guide.completed.has(i))
		assert(g.cash==money+(0 if i==1 else 400+i*250))
		g.menu.help_local(true)
		g.menu.dismiss()
	assert(g.bread==4)
	g.guide.toggle()
	assert(g.guide.goal()=="")
	var cash = g.cash
	g.free()
	var saved = scene.instantiate()
	saved.save_path = path
	root.add_child(saved)
	assert(saved.guide.completed.size()==3 and not saved.guide.enabled and saved.guide.sold)
	saved.guide.choose(2,false)
	assert(saved.cash==cash)
	saved.free()
	DirAccess.remove_absolute(path)
	print("GUIDE PASS")
	quit()
