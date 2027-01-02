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
	for fps in [30,60,120]:
		var dt = 1.0/fps
		var peak = [0.0,0.0]
		for reduced in [false,true]:
			tool.reduced = reduced
			for moving in [false,true]:
				tool.resistance = 1.0 if moving else 0.0
				var previous = [Vector3.ZERO,Vector3.ZERO]
				for frame in range(-fps,fps+1):
					tool.windup = clampf(1.0+frame*dt/0.38,0,1) if frame<0 else 0.0
					tool.animate(dt,clampf(1.0-frame*dt/0.65,0,1) if frame>=0 else 0.0,4.0 if moving else 0.0)
					for i in 2:
						var hand = tool.rear if i==0 else tool.support
						var arm = tool.sleeve if i==0 else tool.left_sleeve
						var pose = tool.grip.transform*hand.transform
						var elbow = arm.transform*(Vector3.DOWN*0.5)
						var angle = rad_to_deg(pose.basis.z.angle_to(elbow-pose*tool.WRIST))
						peak[i] = maxf(peak[i],angle)
						assert(hand.basis.y.is_equal_approx(Vector3.UP))
						assert(hand.position.x==0 and hand.position.z==0)
						if previous[i]!=Vector3.ZERO:
							assert(previous[i].angle_to(hand.basis.z)<0.48)
						previous[i] = hand.basis.z
		print(fps," Hz rear / guide peak ",peak)
		assert(peak[0]<40 and peak[1]<30)
	g.free()
	print("PICK WRIST PASS")
	quit()
