extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var save = "user://routes_%d.save"%Time.get_ticks_usec()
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
	var mid = Vector3(2,0.5,0)
	assert(r.can_build(a,b,mid))
	assert(not r.can_build(a,b,Vector3(0,0.5,7)))
	# Use the remappable construction controls, including a bend in the preview.
	g.player.position = Vector3(0,0.55,4)
	g.camera.look_at(a)
	r.rail_key()
	g.player.position = Vector3(2,0.55,2)
	g.camera.look_at(mid)
	var key = InputEventKey.new()
	key.keycode = KEY_F4
	key.pressed = true
	g._input(key)
	assert(r.via.distance_to(mid)<0.001)
	g.player.position = Vector3(0,0.55,-3)
	g.camera.look_at(b)
	r.update_preview()
	assert(r.valid_end and r.preview.mesh.get_surface_count()>0)
	r.rail_key()
	assert(r.lines.size()==1 and r.start==null)
	var curved = r.lines[0]
	assert(curved.path.length>10 and curved.path.position_at(curved.path.length/2).distance_to(mid)<0.01)
	var c = Vector3(-3,0.5,0)
	var d = Vector3(6,0.5,0)
	assert(r.can_build(c,d))
	var crossing = r.build_line(c,d)
	var cargo1 = Vector2i(4,8)
	var cargo2 = Vector2i(3,1)
	curved.load = cargo1
	crossing.load = cargo2
	curved.direction = 1
	crossing.direction = 1
	var smallest = 100.0
	for i in 180:
		r.simulate(1.0/60)
		smallest = minf(smallest,curved.car.body.position.distance_to(crossing.car.body.position))
		if r.collisions>0: break
	print("Impact ",r.collisions," closest ",smallest," velocities ",curved.speed," ",crossing.speed)
	assert(r.collisions==1 and smallest>1.31 and minf(curved.speed,crossing.speed)<0.0)
	assert(curved.load==cargo1 and crossing.load==cargo2)
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = save
	root.add_child(g)
	g.set_physics_process(false)
	r = g.rail
	r.set_physics_process(false)
	for i in 4: await physics_frame
	curved = r.lines[0]
	crossing = r.lines[1]
	assert(curved.via.distance_to(mid)<0.001 and crossing.wait_time>0)
	for i in 480:
		r._physics_process(1.0/30)
		assert(curved.car.body.position.distance_to(crossing.car.body.position)>1.31)
	print("return ",curved.t," ",crossing.t," ",g.haul.piles)
	assert(curved.t==0.0 and crossing.t==0.0 and curved.direction==0 and crossing.direction==0)
	assert(g.haul.piles[curved.b]==cargo1 and g.haul.piles[d]==cargo2)
	for line in r.lines: line.track.queue_free()
	r.lines.clear()
	# Carve a stepped incline to test real terrain, not just the curve math.
	for z in range(-6,4):
		for x in range(-2,3):
			for depth in (6-z)/3: g.terrain.excavate(Vector3(x,-depth,z),0.51)
	for i in 5: await physics_frame
	var ramp_a = Vector3(0,0.5,3.5)
	var ramp_b = Vector3(0,-2.5,-5.5)
	print("Ramp ",r.can_build(ramp_a,ramp_b))
	assert(r.can_build(ramp_a,ramp_b))
	var planned = r.RailPath.new()
	planned.plan(ramp_a,ramp_b)
	assert(r.permitted(planned) and not planned.supports.is_empty())
	var slope = r.build_line(ramp_a,ramp_b,null,planned)
	slope.direction = 1
	slope.load = cargo1
	for i in 60: r.simulate(1.0/60)
	assert(slope.car.body.position.y<0 and slope.car.body.basis.z.y>0.25 and slope.speed>4)
	for i in 510: r.simulate(1.0/60)
	assert(slope.t==0 and slope.direction==0)
	# RC12 saves have only endpoints, progress, direction and load.
	r.restore({"lines":[[Vector3(-4,0.5,4),Vector3(-4,0.5,0),0.25,1,cargo2]]})
	var legacy = r.lines[-1]
	assert(legacy.via==null and legacy.load==cargo2)
	assert(legacy.car.body.position.is_equal_approx(Vector3(-4,0.5,3)))
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(save+suffix)
	print("RAIL PATHS PASS")
	quit()
