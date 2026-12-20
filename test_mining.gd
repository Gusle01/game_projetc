extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://mining_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	for tick in 4: await physics_frame
	var fx = g.mining
	var sounds = {}
	for depth in [0,12,30,66,130,280,335,480]:
		var layer = fx.surface(-depth)
		var sample = g.sound.clips[fx.SURFACES[layer]]
		assert(sample.data.size()>0 and not sounds.has(sample))
		sounds[sample] = true
		assert(fx.shard(layer)==fx.shard(layer))
	assert(fx.surface(-226)==fx.surface(-30) and fx.surface(-402)==fx.surface(-280))
	for i in 8: fx.scatter(Vector3.UP,Vector3.UP,1,Color.WHITE)
	assert(fx.chips.size()==16)
	for tick in 100: fx._process(1.0/60.0)
	for chip in fx.chips:
		assert(not chip.node.visible and chip.node.position.y>=0.5)
	assert(not fx.is_processing())
	g.drill = true
	g.steel = true
	g.rewarded = true
	g.tool.reduced = false
	var aim = g.camera.transform
	for kind in 4:
		g.equip(kind)
		var rest = g.tool.grip.position
		g.tool.animate(0,0.8,0)
		var reach = rest.distance_to(g.tool.grip.position)
		assert(reach>0.04)
		g.tool.reduced = true
		g.tool.animate(0,0.8,0)
		assert(rest.distance_to(g.tool.grip.position)<reach)
		g.tool.reduced = false
		g.tool.animate(0,0,0)
		assert(rest.is_equal_approx(g.tool.grip.position) and aim==g.camera.transform)
	var w = g.workshop
	var center = Vector3(w.centers[0][0])
	g.player.position = center+Vector3(0,-1.15,2.7)
	g.camera.rotation.x = 0
	w.observe(1)
	assert(w.found.is_empty())
	g.player.position = center+Vector3(0,-1.15,0.8)
	g.player.rotation.y = PI
	w.observe(1)
	assert(w.found.is_empty())
	g.player.rotation.y = 0
	w.observe(1)
	assert(w.banner==0 and w.found.size()==1 and g.discovered.is_empty())
	w.observe(3)
	assert(w.banner_left==0)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	w = g.workshop
	w.observe(1)
	assert(w.found.has(0) and w.banner_left==0)
	var cell = w.centers[1][0]+Vector3i(-1,0,-2)
	g.tool.reduced = true
	g.dig(Vector3(cell),Vector3.BACK)
	assert(w.banner==1 and w.found.size()==2)
	assert(g.deposits.loose.has(cell) and g.bag.is_empty())
	assert(g.stroke_time<=g.cooldown and g.swing==1.0)
	g.home()
	assert(w.banner_left==0)
	g.free()
	DirAccess.remove_absolute(path)
	print("MINING PASS")
	quit()
