extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var save = "user://switch_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = save
	root.add_child(g)
	g.set_physics_process(false)
	var r = g.rail
	r.set_physics_process(false)
	for i in 4: await physics_frame
	var a = Vector3(0,0.5,5)
	var b = Vector3(0,0.5,-5)
	var end = Vector3(4,0.5,-4)
	var line = r.build_line(a,b)
	var overlap = r.RailPath.new()
	overlap.diverge(line.main,b+Vector3.FORWARD*3)
	assert(not overlap.valid)
	g.player.position = a+Vector3.UP*0.05
	var key = InputEventKey.new()
	key.keycode = KEY_F7
	key.pressed = true
	g._input(key)
	assert(r.branching==line)
	r.cancel()
	assert(not r.branching and not line.branch)
	r.switch_key()
	g.player.position = Vector3(3,0.55,-2)
	g.camera.look_at(end)
	r.rail_key()
	assert(line.branch and line.path==line.branch and line.b.distance_to(end)<0.01)
	assert(line.lamps[1].visible and not line.lamps[0].visible)
	g.player.position = a
	var cargo = Vector2i(4,8)
	g.haul.cargo = cargo
	r.rail_key()
	r.switch_key()
	assert(line.direction==1 and line.path==line.branch)
	for i in 480: r.simulate(1.0/60)
	assert(line.t==0 and g.haul.piles[line.b]==cargo)
	r.switch_key()
	assert(line.path==line.main and line.b==b)
	r.switch_key()
	var c = r.build_line(Vector3(-4,0.5,3),Vector3(-4,0.5,-2),Vector3(-2,0.5,0.5))
	assert(c.path.valid)
	c.load = cargo
	c.direction = 1
	for i in 120: r.simulate(1.0/60)
	assert(c.wreck is RigidBody3D and c.load==cargo)
	for i in 10: await physics_frame
	var pos = c.wreck.global_position
	assert(pos.distance_to(c.path.position_at(c.t*c.path.length))>0.5)
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = save
	root.add_child(g)
	g.set_physics_process(false)
	r = g.rail
	r.set_physics_process(false)
	c = r.lines[1]
	assert(c.wreck and c.wreck.global_position.distance_to(pos)<0.01)
	assert(r.lines[0].branch and r.lines[0].path==r.lines[0].branch)
	for i in 4: await physics_frame
	for i in 3: r._physics_process(1.0/60)
	g.player.position = c.a
	r.switch_key()
	assert(c.safe and not c.wreck and c.load==cargo)
	for i in 540: r.simulate(1.0/60)
	assert(c.direction==0 and not c.safe and g.haul.piles[c.b]==cargo)
	for track in r.lines: track.track.queue_free()
	r.lines.clear()
	var first = r.build_line(a,b)
	var second = r.build_line(Vector3(-5,0.5,0),Vector3(5,0.5,0))
	for car in r.lines:
		car.load = cargo
		car.direction = 1
	for i in 120: r.simulate(1.0/60)
	assert(second.wreck and not first.wreck and second.load==cargo)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(save+suffix)
	print("RAIL SWITCH PASS")
	quit()
