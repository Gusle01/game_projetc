extends SceneTree

const DT = 1.0/60
func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var tool = g.tool
	tool.reduced = false
	g.player.position = Vector3(0,0.5,5)
	g.camera.rotation.x = -1.36
	for i in 4: await physics_frame
	var body = g.lower_body
	body.update_pose(g,DT)
	var knee = body.pads[0].position
	var sole = body.boots[0].position
	var pose = g.camera.transform
	for i in 30:
		tool.windup = (i+1)/30.0
		tool.animate(DT,0,0)
		body.update_pose(g,DT)
	assert(tool.crouch>0.91 and tool.squeeze>0.5)
	assert(body.pads[0].position.y<knee.y-0.05)
	assert(body.boots[0].position.is_equal_approx(sole))
	assert(g.camera.transform==pose)
	g.steel = true
	g.equip(1)
	tool.windup = 0.35
	for i in 12: tool.animate(DT,0,0)
	assert(tool.twist< -0.13)
	tool.windup = 0.0
	for i in 9: tool.animate(DT,1,0)
	assert(tool.twist>0.09 and tool.shoulder_for(1).z<0.31)
	tool.reduced = true
	tool.animate(DT,1,0)
	assert(tool.shoulder_for(1)==Vector3(0.69,-0.48,0.31) and tool.squeeze==0)
	tool.reduced = false
	g.work_load = 1.0
	g.stamina = g.maximum
	for i in 60: g.update_effort(DT)
	assert(tool.fatigue>0.50)
	for i in 480: g.update_effort(DT)
	assert(tool.fatigue<0.05)
	var r = g.rail
	var board = g.box(g,Vector3(0.43,0.55,5-r.FRONT-0.12),Vector3(0.42,0.14,0.45),"765331",true)
	for i in 3: await physics_frame
	r.toggle()
	assert(r.pushing and r.bank>0.11)
	var wheels = r.barrow.wheels
	assert(absf(wheels[1].global_position.y-wheels[0].global_position.y-0.12)<0.01)
	tool.contact(Color.BROWN,0.75)
	r.push_pose()
	for hand in r.arms.hands:
		assert(hand[2].get_shader_parameter("buildup")==tool.cloth_dust)
		assert(hand[0].get_child(0).mesh==preload("res://workshop/barrow_grip.res"))
		assert(hand[0].global_position.distance_to(r.barrow.body.to_global(Vector3(hand[4]*0.319,1.03,0.754)))<0.001)
	board.queue_free()
	for i in 3: await physics_frame
	for i in 20: r.advance(DT)
	assert(absf(r.bank)<0.001)
	tool.clean()
	r.push_pose()
	assert(r.arms.hands[0][2].get_shader_parameter("buildup")==0.0)
	g.free()
	print("POSTURE PASS")
	quit()
