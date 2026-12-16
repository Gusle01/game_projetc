extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var item = g.deposits.drop(0,g.player.position+Vector3.UP*6)
	for tick in 7: await physics_frame
	assert(item.linear_velocity.y < -0.1)
	var time = g.day_time
	var pos = item.position
	var velocity = item.linear_velocity
	g.recall = 1.9
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(paused and g.menu.shop==-4 and g.recall==0)
	g.menu.show_page(g.menu.HELP)
	for tick in 20: await physics_frame
	assert(item.position.is_equal_approx(pos) and g.day_time==time)
	assert(item.linear_velocity.is_equal_approx(velocity))
	g.menu.dismiss()
	assert(paused and g.menu.shop==-4)
	g.menu.dismiss()
	assert(not paused)
	for tick in 12: await physics_frame
	assert(item.position.y<pos.y-0.1 and g.day_time>time)
	g.menu.show_page(-1)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(g.menu.shop==-1)
	g.free()
	assert(not paused)
	print("PAUSE PASS")
	quit()
