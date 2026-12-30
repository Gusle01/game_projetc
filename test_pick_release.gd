extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.equip(1)
	var tool = g.tool
	var aim = Vector3(0.09,-0.05,0)
	var camera = g.camera.transform
	# At the same point in a stroke a soft face has let go, while the
	# harder one is still holding the point on the original aiming ray.
	tool.embedded = true
	for hardness in [0.6,1.39]:
		tool.resistance = hardness
		tool.aim_offset = aim
		tool.animate(1.0/60,0.64,0)
		var tip = tool.grip.transform*tool.POINT
		if hardness<1.0: assert(tip.z> -1.34)
		else: assert(tip.z< -1.38)
	for fps in [30,60,120]:
		var peak = 0.0
		for hardness in [0.6,1.0,1.39]:
			tool.resistance = hardness
			tool.embedded = true
			tool.aim_offset = aim
			var previous = Vector3.ZERO
			var handle = Vector3.ZERO
			var freed = false
			for frame in fps+1:
				var phase = frame/float(fps)
				tool.animate(1.0/fps,1.0-phase,3.0)
				var point = tool.grip.transform*tool.POINT
				if frame==0: handle = tool.grip.position
				if phase<=0.22+0.11*hardness:
					assert((point*(-1.32/point.z)).distance_to(aim+Vector3.FORWARD*1.32)<0.0001)
					if phase>=0.1: assert(point.z< -1.37)
					if phase>=0.24: assert(handle.distance_to(tool.grip.position)>0.06)
				if phase>=0.40 and phase<=0.57 and point.z> -1.24: freed = true
				if frame>0: assert(previous.distance_to(point)<0.18)
				previous = point
				for i in 2:
					var hand = tool.rear if i==0 else tool.support
					var pose = tool.grip.transform*hand.transform
					var arm = tool.sleeve if i==0 else tool.left_sleeve
					var elbow = arm.transform*(Vector3.DOWN*0.5)
					peak = maxf(peak,rad_to_deg(pose.basis.z.angle_to(elbow-pose*tool.WRIST)))
			assert(freed)
		print(fps," Hz embedded wrist peak ",peak)
		assert(peak<40)
	tool.embedded = false
	tool.animate(0.016,0.84,0)
	assert((tool.grip.transform*tool.POINT).z< -1.35)
	tool.reduced = true
	tool.animate(0.016,0.68,0)
	var reduced = tool.grip.transform
	tool.embedded = true
	tool.animate(0.016,0.68,0)
	assert(tool.grip.transform.is_equal_approx(reduced))
	assert(g.camera.transform==camera)
	g.free()
	print("PICK RELEASE PASS")
	quit()
