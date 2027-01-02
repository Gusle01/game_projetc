extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var d = g.deposits
	var t = g.terrain
	var p = Vector3i(0,-18,0)
	var side = Vector3i.BACK
	var other = p+Vector3i.RIGHT
	for dir in d.veins.DIRECTIONS:
		d.veins.members.erase(p+dir)
	for c in [p,other,p+Vector3i.UP,p+Vector3i.LEFT]:
		t.holes.erase(c)
		t.holes.erase(c+side)
		t.protected_cells.erase(c)
		t.ores[c] = 2
		d.veins.members[c] = 2
	t.holes[p+side] = true
	d.reveal([p+side])
	var old = []
	d.append_face(old,p,side,0.24)
	t.holes[other+side] = true
	d.reveal([other+side])
	assert(d.junction(p,other,side).is_equal_approx(d.junction(other,p,side)))
	var tips = []
	d.append_face(tips,p,side,0.24)
	assert(tips.size()==15)
	var repeat = []
	d.append_face(repeat,p,side,0.24)
	assert(tips==repeat)
	var group = d.clusters[p].multimesh
	assert(tips!=old and group.instance_count==tips.size())
	if DisplayServer.get_name()!="headless":
		for i in tips.size(): assert(group.get_instance_transform(i).is_equal_approx(tips[i]))
	var before = group.instance_count
	t.holes[other] = true
	d.reveal([other])
	assert(group.instance_count>before)
	var roots = []
	d.append_face(roots,p,side,0.47)
	assert(roots.size()==tips.size())
	var edge = func(tip): return tip.origin.x
	assert(roots.map(edge).max()<tips.map(edge).max())
	assert(not d.clusters.has(other))
	var site = Vector3(p)+Vector3.BACK*0.5
	assert(g.strike.chip(g,p,2,site-Vector3.BACK*0.35,Vector3.BACK))
	var hit = d.visible_ores[p].get_instance_shader_parameter("ore_hit")
	assert(Vector3(hit.x,hit.y,hit.z).is_equal_approx(site))
	assert(hit.w>0 and hit==d.clusters[p].get_instance_shader_parameter("ore_hit"))
	t.holes[p] = true
	d.reveal([p])
	assert(d.loose[p].model.get_instance_shader_parameter("ore_hit")==Vector4.ZERO)
	assert(not d.clusters.has(p))
	assert(g.mining.mineral_load(8)<g.mining.mineral_load(2))
	assert(g.mining.mineral_load(2)<g.mining.mineral_load(53))
	# Same grade and shape, different mass. Neither hull may leak into the other.
	var samples = {}
	for y in range(12,490):
		var source = Vector3i(1,-y,0)
		if d.natural_form(2,source)!=1: continue
		var band = d.mass_band(2,1,source)
		samples[band] = source
	assert(samples.has(0) and samples.has(3))
	var small = d.drop(2,Vector3.ZERO,1,0,samples[0])
	var large = d.drop(2,Vector3.ZERO,1,0,samples[3])
	assert(small.mass<large.mass and small.model.scale.x<large.model.scale.x)
	assert(small.get_child(0).shape!=large.get_child(0).shape)
	g.free()
	print("SEAM GROWTH PASS")
	quit()
