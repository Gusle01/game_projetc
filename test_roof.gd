extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://roof_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var t = g.terrain
	var r = g.trail.roof
	var p = Vector3i(0,-24,0)
	var cell = p+Vector3i.DOWN
	for x in range(-2,3):
		for z in range(-2,3):
			var q = p+Vector3i(x,0,z)
			t.ores.erase(q)
			for h in range(1,4):
				t.holes[q+Vector3i.DOWN*h] = true
	g.player.position = Vector3(p)+Vector3.DOWN*3.4
	t.rebuild()
	assert(r.wide(t,p))
	g.player.position.y = -19
	r.inspect(g,[cell])
	assert(r.remaining==0)
	g.player.position.y = -27.4
	r.inspect(g,[cell])
	assert(r.anchor==p and r.remaining==8 and r.exposed(g))
	r.tick(g,2.5)
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	t = g.terrain
	t.ores.erase(p)
	r = g.trail.roof
	assert(r.remaining==5.5 and r.anchor==p)
	var support = Vector3(p)+Vector3(1,-3.5,0)
	g.building.placed[support] = {"kind":6}
	r.tick(g,1)
	assert(t.solid(p) and r.remaining==0)
	r.inspect(g,[cell])
	assert(r.remaining==0)
	var obstruction = p+Vector3i(1,-1,0)
	t.holes.erase(obstruction)
	assert(not r.supported(g,p))
	t.holes[obstruction] = true
	g.building.placed.clear()
	t.ores[p+Vector3i.LEFT] = 53
	t.protected_cells[p+Vector3i.RIGHT] = true
	r.recheck(g,support)
	assert(r.remaining>0 and r.anchor==p)
	var before = g.stamina
	r.tick(g,9)
	assert(not g.haul.pending.is_empty())
	assert(not t.solid(p) and t.solid(p+Vector3i.LEFT) and t.solid(p+Vector3i.RIGHT))
	assert(g.stamina==before-16 and g.trail.current.rocks==1)
	assert(not g.deposits.loose.has(p+Vector3i.LEFT))
	r.inspect(g,[cell])
	assert(r.remaining==0)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("ROOF PASS")
	quit()
