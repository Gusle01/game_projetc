extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = Vector3(0,0.5,4)
	g.camera.rotation.x = -1.16
	for i in 4: await physics_frame
	var h = g.haul
	var tool = g.tool
	var dt = 1.0/60
	g.strike.advance(g,dt,true)
	var point = g.strike.point
	g.camera.rotation.y = 0.065
	while g.strike.duration>0:
		g.strike.advance(g,dt,false)
		tool.animate(dt,g.swing,0)
		if tool.windup>0.75:
			var lip = tool.grip.transform*tool.spade_pivot
			assert(absf(lip.x)>0.01)
			assert(lip.normalized().distance_to(tool.to_local(point).normalized())<0.001)
		await physics_frame
	assert(h.carried.size()==1)
	var amount = h.carried[0][1]
	for i in 60:
		g.swing = maxf(0,g.swing-dt/g.stroke_time)
		tool.animate(dt,g.swing,0)
		if not h.airborne.is_empty(): break
		await physics_frame
	assert(h.airborne.size()==1 and h.piles.is_empty() and h.carried.is_empty())
	var f = h.airborne[0]
	var landing = f.pos+f.velocity*f.left+Vector3.DOWN*4.905*f.left*f.left
	assert(landing.distance_to(f.target)<0.001)
	var save = h.state()
	assert(save.entries.size()==1 and save.entries[0][1]==amount)
	var restored = load("res://haulage.gd").new()
	restored.restore(save)
	assert(restored.pending==save.entries)
	restored.free()
	for i in 65: await physics_frame
	assert(h.airborne.is_empty() and h.piles.size()==1 and h.piles.values()[0]==amount)
	assert(h.piles.keys()[0].distance_to(landing)<0.18)
	tool.reduced = true
	tool.track_contact(point,Vector3.UP)
	assert(tool.aim_offset==Vector3.ZERO and tool.slope_roll==0)
	for key in ["earth_fall","stone_skip"]:
		assert(g.sound.players[key].bus==g.sound.cave_bus and g.sound.clips[key].get_length()>0.1)
	g.free()
	print("REALISM PASS")
	quit()
