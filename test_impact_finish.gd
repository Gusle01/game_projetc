extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var fx = g.mining
	var stone = MeshInstance3D.new()
	fx.add_child(stone)
	for layer in [1,2,3,5,7]:
		for index in 4:
			stone.mesh = fx.shard(layer,index)
			assert(stone.mesh==fx.shard(layer,index))
			if index: assert(stone.mesh.get_faces()!=fx.shard(layer).get_faces())
			stone.rotation = Vector3(0.72,index*1.15,0.18*layer)
			stone.scale = Vector3.ONE*(0.51+index*0.43)
			var point = Vector3(0.5,-12,0.3)
			var normal = Vector3(0.31,1,0.49).normalized()
			fx.seat_stone(stone,point,normal)
			var clearance = INF
			for v in stone.mesh.get_faces():
				clearance = minf(clearance,(stone.global_transform*v-point).dot(normal))
			assert(absf(clearance-0.001)<0.00001)
	var t = g.tool
	g.steel = true
	g.equip(1)
	t.resistance = 1.2
	t.animate(1.0/60,0.89,0)
	assert(t.arm_load.y>t.arm_load.x and t.arm_load.x>0.0)
	t.reduced = true
	t.animate(1.0/60,0.89,0)
	assert(t.arm_load==Vector2.ZERO)
	g.free()
	print("IMPACT FINISH PASS")
	quit()
