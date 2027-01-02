extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	for i in 4: await physics_frame
	var fx = g.mining
	var pos = Vector3(2,0.56,3)
	fx.scatter(pos,Vector3.UP,0,Color.BROWN,Vector3.DOWN)
	fx.scatter(pos,Vector3.UP,1,Color.GRAY)
	for i in range(4,7): assert(fx.chips[i].size>fx.chips[i+1].size)
	var dirt = fx.chips[0]
	var stone = fx.chips[4]
	assert(dirt.earth and not stone.earth)
	# Same size, angle and speed isolate the material response.
	for chip in [dirt,stone]:
		chip.size = 0.7
		chip.velocity = Vector3(1,-4,0)
	fx._physics_process(1.0/60)
	assert(dirt.velocity.y>=0 and stone.velocity.y>dirt.velocity.y*3)
	assert(stone.velocity.x>dirt.velocity.x)
	fx._process(2)
	assert(not fx.is_physics_processing())
	g.free()
	print("DEBRIS PASS")
	quit()
