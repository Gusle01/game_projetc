extends SceneTree

func _initialize(): run.call_deferred()

func press(g,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	g._input(key)

func run():
	var save = "user://driver_%d.save"%Time.get_ticks_usec()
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
	var line = r.build_line(a,b)
	g.player.position = a
	g.keys.custom = {KEY_F8:KEY_F9}
	press(g,KEY_F9)
	var driver = r.driver
	assert(driver.line==line and not g.tool.visible)
	press(g,KEY_F4)
	assert(r.lines.size()==1)
	driver.throttle = true
	for i in 36: r.simulate(1.0/60)
	assert(line.speed>3 and g.player.position.distance_to(line.car.body.position)<0.01)
	press(g,KEY_F9)
	assert(driver.line==line)
	driver.brake = true
	for i in 30: r.simulate(1.0/60)
	assert(line.speed==0)
	driver.brake = false
	for i in 20: r.simulate(1.0/60)
	assert(g.SaveData.write(g))
	var t = line.t
	g.free()
	g = scene.instantiate()
	g.save_path = save
	root.add_child(g)
	g.set_physics_process(false)
	r = g.rail
	r.set_physics_process(false)
	driver = r.driver
	line = r.lines[0]
	assert(driver.line==line and line.t==t and line.speed==0)
	for i in 4: await physics_frame
	for i in 4: r._physics_process(1.0/60)
	driver.throttle = true
	for i in 180: r.simulate(1.0/60)
	assert(not driver.line and g.player.position.is_equal_approx(b) and g.tool.visible)
	driver.toggle()
	assert(line.direction==-1)
	driver.throttle = true
	for i in 200: r.simulate(1.0/60)
	assert(not driver.line and g.player.position.is_equal_approx(a))
	var other = r.build_line(Vector3(-4,0.5,0),Vector3(4,0.5,0))
	other.direction = 1
	other.load = Vector2i(2,1)
	driver.toggle()
	driver.throttle = true
	var red = false
	for i in 400:
		r.simulate(1.0/60)
		if driver.stops.has(line.track): red = true
		assert(line.car.body.position.distance_to(other.car.body.position)>1.31)
	assert(red and r.collisions==0 and not driver.line and line.t==1 and other.t==0)
	for car in r.lines: car.track.queue_free()
	r.lines.clear()
	line = r.build_line(Vector3(0,0.5,3),Vector3(0,0.5,-2),Vector3(2,0.5,0.5))
	g.player.position = line.a
	driver.toggle()
	driver.throttle = true
	var warned = false
	for i in 120:
		r.simulate(1.0/60)
		if driver.warning and driver.line: warned = true
	assert(warned and line.wreck and not driver.line and g.tool.visible)
	# On the same ramp a released brake lets gravity accelerate the car downhill.
	line.track.queue_free()
	r.lines.clear()
	line = r.build_line(Vector3(0,0.5,4),Vector3(0,-2.5,-5))
	line.direction = 1
	driver.board(line)
	driver.holding = false
	for i in 30: r.simulate(1.0/60)
	assert(line.speed>1.0)
	driver.brake = true
	for i in 30: r.simulate(1.0/60)
	assert(line.speed==0 and driver.holding)
	driver.toggle()
	assert(not driver.line and line.safe)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(save+suffix)
	print("RAIL DRIVER PASS")
	quit()
