extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var a = g.atmosphere
	var t = g.terrain
	var water = a.seepage
	assert(g.sound.players.drip.bus==g.sound.cave_bus)
	assert(g.sound.clips.drip.data.size()>8000)
	assert(not t.mat.get_shader_parameter("groundwater"))
	var center = Vector3(0,-16,3)
	for z in range(1,6):
		for x in [-1,1]:
			t.excavate(Vector3(x,-16,z),1.6)
	g.player.position = center+Vector3(0,-1.45,1)
	a.update(0)
	assert(t.mat.get_shader_parameter("groundwater"))
	var wide = a.beam.spot_angle
	var reach = a.beam.spot_range
	a.focus_lamp(0.6,true)
	assert(a.beam.spot_angle<wide and a.beam.spot_range>reach)
	a.update(0.6)
	assert(absf(a.spot)<0.01)
	for i in 3: await physics_frame
	var eye = g.camera.global_position
	assert(not water.start(eye,center+Vector3.RIGHT*5))
	assert(water.start(eye,center))
	var first = water.drop
	var height = water.origin.y-water.floor_point.y
	assert(height>2.0 and is_equal_approx(water.flight,sqrt(2*height/9.81)))
	water.update(0.23+water.flight*0.5,true)
	assert(absf(water.origin.y-first.global_position.y-height*0.25)<0.03)
	water.update(water.flight*0.51,true)
	assert(not first.visible and t.mat.get_shader_parameter("splash").w>1)
	assert(water.pools.size()==1)
	var radius = water.pools[0].radius
	water.accumulate(water.floor_point)
	assert(water.pools.size()==1 and water.pools[0].radius>radius)
	water.update(1.4,true)
	assert(t.mat.get_shader_parameter("splash")==Vector4.ZERO)
	assert(water.start(eye,center) and first==water.drop)
	water.update(0,false)
	assert(not first.visible)
	# A fresh hole must not trigger a ripple in mid-air.
	assert(water.start(eye,center))
	water.source = center
	water.pulses = 1
	water.flow(1.0,true)
	assert(water.pulses==0 and water.mud_at(water.floor_point)>0.99)
	assert(water.mud_at(water.floor_point+Vector3.UP)==0)
	var floor_point = water.floor_point
	t.excavate(floor_point,1.21)
	for i in 3: await physics_frame
	water.update(0.3+water.flight,true)
	assert(not first.visible and water.splash_age<0)
	assert(water.pools.is_empty() or water.pools[0].center.y<floor_point.y-0.45)
	for i in 10: water.accumulate(Vector3(i,-16,0))
	assert(water.pools.size()==water.MAX_POOLS)
	water.basins(60)
	assert(water.pools.is_empty())
	var fx = g.mining
	fx.scatter(center,Vector3.DOWN,1,Color.GRAY)
	var chip = fx.chips[0]
	chip.velocity = Vector3.DOWN*2
	var hit = water.trace(center,center+Vector3.DOWN*5)
	assert(hit and hit.position.y<floor_point.y-0.45)
	var bounced = false
	for i in 60:
		fx._physics_process(1.0/60.0)
		if chip.velocity.y>0:
			bounced = true
			break
	assert(bounced and chip.node.position.y>=hit.position.y)
	# Verify reflection against a non-axis-aligned tunnel wall.
	var wall = water.trace(center,center+Vector3.RIGHT*5)
	assert(wall and absf(wall.normal.x)<1.0)
	chip.node.position = wall.position+wall.normal*0.075
	chip.velocity = -wall.normal*5
	chip.resting = false
	fx._physics_process(1.0/60.0)
	assert(chip.velocity.dot(wall.normal)>0)
	g.player.position = Vector3.ZERO
	a.update(0)
	assert(not t.mat.get_shader_parameter("groundwater"))
	g.free()
	for i in 5: await process_frame
	print("SEEPAGE PASS")
	quit()
