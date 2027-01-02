extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	for i in 3: await physics_frame
	var body = g.lower_body
	var dt = 1.0/60
	g.camera.rotation.x = -1.55
	body.update_pose(g,dt)
	assert(body.visible and body.boots.size()==2)
	assert(body.find_children("*","CollisionObject3D",true,false).is_empty())
	g.tool.fatigue = 1.0
	for i in 50: body.update_pose(g,dt)
	assert(body.damp>0.2 and g.tool.glove_material.get_shader_parameter("damp")>0.2)
	g.tool.reduced = true
	body.update_pose(g,dt)
	var pose = body.pads[0].transform
	g.tool.stride_phase += PI
	g.tool.transfer = 1.0
	body.update_pose(g,dt)
	assert(body.pads[0].transform.is_equal_approx(pose))
	g.travel.climbing = 0
	body.update_pose(g,dt)
	assert(not body.visible)
	g.travel.climbing = -1
	g.camera.rotation.x = 0
	body.update_pose(g,dt)
	assert(not body.visible)
	g.free()
	print("MINER LEGS PASS")
	quit()
