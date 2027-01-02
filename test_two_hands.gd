extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	g.rewarded = true
	for kind in [0,1,2,3,1]:
		g.equip(kind)
		var tool = g.tool
		assert(tool.kind==kind)
		assert(tool.support.get_child(0).mesh==tool.SUPPORT_GRIPS[kind])
		for reduced in [false,true]:
			tool.reduced = reduced
			tool.resistance = 1.0
			for frame in range(-64,129):
				tool.windup = clampf(1.0+frame/32.0,0,1) if frame<0 else 0.0
				tool.animate(1.0/60,clampf(1.0-frame/128.0,0,1) if frame>=0 else 0.0,4.0)
				var hand = tool.grip.transform*tool.support.transform
				var arm = tool.left_sleeve.transform
				var elbow = arm*(Vector3.DOWN*0.5)
				assert(is_equal_approx(hand.basis.determinant(),-1.0))
				assert(is_equal_approx((hand*tool.WRIST).distance_to(elbow),tool.FOREARM))
				assert(is_equal_approx(elbow.distance_to(tool.shoulder_for(-1)),tool.UPPER_ARM))
				assert((arm*(Vector3.UP*0.5)).is_equal_approx(hand*(tool.left_cuff.transform*(Vector3.UP*0.067))))
				if kind>=2:
					assert(tool.support.position==tool.SIDE_HANDLE)
				else:
					assert(tool.support.position.y>=0.165 and tool.support.position.y<0.32)
					if kind==1 and not reduced and frame==0:
						assert(tool.support.position.y<0.19)
	g.free()
	print("TWO HANDS PASS")
	quit()
