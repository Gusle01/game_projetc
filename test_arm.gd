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
	var aim = g.camera.transform
	for fps in [30,60,120]:
		var dt = 1.0/fps
		var previous = tool.grip.basis
		var peak = 0.0
		for frame in range(-ceili(0.155*fps),ceili(0.28*fps)+1):
			tool.windup = clampf(1.0+frame*dt/0.155,0,1) if frame<0 else 0.0
			tool.animate(dt,clampf(1.0-frame*dt/0.28,0,1) if frame>=0 else 0.0,0)
			var wrist = tool.grip.transform*tool.rear.transform*tool.WRIST
			var elbow = tool.sleeve.transform*(Vector3.DOWN*0.5)
			assert(is_equal_approx(wrist.distance_to(elbow),tool.FOREARM))
			assert(is_equal_approx(elbow.distance_to(tool.shoulder_for(1)),tool.UPPER_ARM))
			var q = tool.grip.basis.get_rotation_quaternion()
			peak = maxf(peak,previous.get_rotation_quaternion().angle_to(q))
			previous = tool.grip.basis
			if frame==0:
				var point = tool.grip.transform*tool.POINT
				assert(Vector2(point.x,point.y).length()<0.006 and point.z< -1)
		print("Arm ",fps," Hz peak degrees ",rad_to_deg(peak))
		assert(peak<0.55 and g.camera.transform==aim)
	g.free()
	print("ARM PASS")
	quit()
