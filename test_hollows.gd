extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://hollow_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var h = g.hollows
	assert(h.rooms.size()>=6 and h.seams.size()==3*h.rooms.size())
	for i in h.rooms:
		for c in h.cells[i]:
			assert(c.x!=0 and c.y< -43 and g.terrain.holes.has(c))
			assert(not g.terrain.protected_cells.has(c))
		assert(not g.atlas.visited.has("hollow%d"%i))
	for c in h.seams: assert(g.terrain.solid(c))
	var p = h.rooms[1][0]
	g.player.position = Vector3(p)+Vector3.BACK*5
	h.tick(0.1)
	assert(h.hint().contains("물소리") and h.visited.is_empty())
	g.player.position = Vector3(p)
	h.tick(0.1)
	assert(g.atlas.visited.has("hollow1") and h.nearby()==1)
	h.claim()
	var cash = g.cash
	h.claim()
	assert(g.cash==cash and cash>0)
	var seam = p+Vector3i(0,1,-3)
	g.steel = true
	g.equip(1)
	g.dig(Vector3(seam))
	for x in [-1,0,1]: assert(g.deposits.loose.has(seam+Vector3i(x,0,0)))
	var grade = g.deposits.loose[seam].grade
	var plan = h.rooms.duplicate(true)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	h = g.hollows
	assert(h.rooms==plan and h.opened.has(1) and h.visited.has(1) and h.nearby()<0)
	assert(g.deposits.loose[seam].grade==grade and g.cash==cash)
	# Released pieces can start on the exposed face, offset from the cell center.
	var target = g.deposits.loose[seam].global_position
	g.player.position = target+Vector3(0,-0.6,0.35)
	g.camera.look_at(target)
	g.pickup()
	assert(g.bag==[2] and g.quality.best[2]==grade)
	g.player.position = Vector3(plan[2][0])
	var count = g.deposits.loose.size()
	h.claim()
	h.claim()
	assert(g.deposits.loose.size()==count+1 and g.trail.current.chests==2)
	var gold = false
	for world in 200:
		h.rooms.clear()
		h.roll(world)
		if h.rooms.has(6):
			gold = true
			break
	assert(gold)
	g.free()
	DirAccess.remove_absolute(path)
	print("HOLLOWS PASS")
	quit()
