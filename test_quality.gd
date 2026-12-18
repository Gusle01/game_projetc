extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://quality_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var q = g.quality
	var counts = [0,0,0,0,0]
	for n in 1000: counts[q.grade(n)] += 1
	assert(counts==[650,250,80,19,1])
	assert(q.at(99,Vector3i.ZERO,1)==0)
	g.bag = [0,0,0,0,0,1]
	for grade in [4,2,1,0,3]:
		q.add(0,grade)
		q.log_find(0,grade,20+grade)
	assert(q.first[0][1]==24 and q.record==[0,4])
	assert(q.take(g.bag,0)==0)
	g.lodge.tracked = 0
	assert(g.reserved(0)==2 and g.menu.drop_grade(0)==3)
	assert(g.total()==1000)
	g.trade(0)
	assert(g.cash==1000 and q.bag[0]==[1,2])
	g.lodge.tracked = -1
	g.workshop.freight = 1
	g.workshop.cargo = [0]
	g.player.position.y = -5
	assert(g.workshop.send()==3)
	assert(q.cargo==[0,2,1,0] and q.bag.is_empty())
	assert(g.workshop.quote()==335)
	var body = g.deposits.drop(3,g.player.position,4)
	var id = body.pickup_key
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	q = g.quality
	assert(q.record==[0,4] and q.first[0][1]==24 and g.workshop.quote()==335)
	assert(g.deposits.loose[id].grade==4)
	var old = g.deposits.loose[id].state().slice(0,4)
	g.deposits.restore_drops({900:old})
	assert(g.deposits.loose[900].grade==0)
	g.player.position.y = 0.5
	g.workshop.withdraw()
	assert(g.total()==335 and q.cargo.is_empty() and q.bag[0]==[1,2])
	g.menu.show_page(-1)
	g.menu.discard_one(0)
	assert(q.bag[0]==[1,2] and g.total()==285)
	g.free()
	DirAccess.remove_absolute(path)
	print("QUALITY PASS")
	quit()
