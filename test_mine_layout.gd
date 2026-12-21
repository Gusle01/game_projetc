extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://layout_%d.save" % Time.get_ticks_usec()
	var layout = preload("res://mine_layout.gd").new()
	var variants = {}
	for seed_value in 256:
		layout.roll(seed_value)
		var plan = layout.data.duplicate(true)
		variants[plan.capsule] = true
		layout.roll(seed_value)
		assert(plan==layout.data)
		assert(-plan.capsule.y in range(23,28))
		var previous = 0
		for p in plan.caves:
			assert(1-p.y>previous+7 and 1-p.y<500)
			previous = 1-p.y
	assert(variants.size()>100)
	for sample in 3:
		var g = scene.instantiate()
		g.save_path = path
		root.add_child(g)
		var t = g.trail
		var e = g.expedition
		assert(g.terrain.solid(g.layout.data.capsule))
		# Seed 19 places the capsule in the ceiling of the first candidate.
		if sample==0:
			var original = g.layout
			g.layout = layout
			layout.roll(19)
			assert(layout.data.capsule==Vector3i(-3,-27,-3))
			assert(not t.clear(Vector3i(-4,-30,-1)))
			g.layout = original
		assert(not g.resumed and t.rooms.size()==6 and e.floors.size()==10)
		assert(g.risk.rooms.size()==8 and g.sites.sites.size()==3 and g.workshop.centers.size()==3)
		for p in g.terrain.holes:
			assert(p.y<=-26 and absi(p.x)<=6 and absi(p.z)<=6)
			assert(not g.terrain.protected_cells.has(p))
		for p in g.lodge.buried: assert(p.y<=-37 and g.terrain.solid(p))
		for p in g.risk.seams: assert(g.terrain.solid(p))
		for p in t.seams: assert(g.terrain.solid(p))
		for p in g.workshop.veins: assert(g.terrain.solid(p))
		assert(1-t.rooms[0][0].y in range(30,36))
		for i in 10:
			g.player.position = e.chests[i].global_position+Vector3.BACK
			assert(e.room()==i and e.nearby()==i)
			assert(g.Catalog.hint(g.Catalog.CHESTS[i],e).contains("%dm" % e.depth(i)))
		var plan = g.layout.data.duplicate(true)
		var early = []
		g.player.position = Vector3(0,-8,4)
		for y in range(1,21): early.append(Vector3i(0,-y,4))
		t.strike(early)
		assert(t.spent.is_empty() and g.layout.capsule_hint(g.player).is_empty())
		g.steel = true
		g.equip(1)
		g.dig(Vector3(0,-8,4))
		g.dig(Vector3(6,plan.capsule.y,6))
		assert(not g.relic and g.cash==0)
		g.player.position = Vector3(plan.capsule)+Vector3.UP*3
		assert(g.layout.capsule_hint(g.player).contains("타임캡슐"))
		g.dig(Vector3(plan.capsule))
		assert(g.relic and g.cash==300)
		var holes = g.terrain.holes
		var centers = g.workshop.centers
		var rooms = t.rooms
		g.SaveData.write(g)
		g.free()
		g = scene.instantiate()
		g.save_path = path
		root.add_child(g)
		assert(g.resumed and g.layout.data==plan and g.terrain.holes==holes)
		assert(g.workshop.centers==centers and g.trail.rooms==rooms)
		assert(g.relic and g.cash==300)
		g.free()
		DirAccess.remove_absolute(path)
		await process_frame
	print("MINE LAYOUT PASS")
	quit()
