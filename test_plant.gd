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
	var tool = g.tool
	var strike = g.strike
	var start = g.terrain.revision
	var energy = g.stamina
	for fps in [30,60,120]:
		var dt = 1.0/fps
		strike.advance(g,dt,true)
		assert(is_equal_approx(strike.duration,g.dig_interval(0)*0.5))
		var planted = false
		var high = 0.0
		while strike.elapsed+dt<strike.duration:
			strike.advance(g,dt,false)
			tool.animate(dt,0,0)
			assert(g.terrain.revision==start and g.stamina==energy and not tool.scoop.visible)
			if tool.windup>=0.74:
				assert(g.mining.clod.visible and g.mining.clod.global_basis.y.length()>0.25)
				assert(strike.planted and g.terrain.mat.get_shader_parameter("spade_cut").w>0.98)
				assert((tool.grip.transform*tool.spade_pivot).distance_to(Vector3(0,0,-1.43))<0.001)
				assert((tool.grip.transform*tool.SPADE_EDGE).z< -1.5)
				if not planted: high = tool.grip.position.y
				planted = true
		assert(planted and tool.grip.position.y<high)
		if fps<120:
			strike.cancel(g)
			tool.animate(dt,0,0)
			assert(g.terrain.mat.get_shader_parameter("spade_cut")==Vector4.ZERO)
			assert(not g.mining.clod.visible)
			assert(tool.spade_pivot==tool.SPADE_EDGE)
		else:
			strike.advance(g,dt,false)
			assert(not g.mining.clod.visible)
			assert(not strike.planted and g.terrain.revision==start+1 and g.stamina<energy)
			tool.animate(dt,g.swing,0)
			assert(tool.scoop.visible and tool.loaded_soil)
	g.free()
	print("PLANT PASS")
	quit()
