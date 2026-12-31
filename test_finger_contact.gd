extends SceneTree

func _initialize(): run.call_deferred()

func audit(mesh):
	var arrays = mesh.surface_get_arrays(0)
	var colors = arrays[Mesh.ARRAY_COLOR]
	var joints = arrays[Mesh.ARRAY_TEX_UV]
	var counts = [0,0,0,0,0]
	var tips = [0,0,0,0,0]
	var pad_y = [0.0,0.0,0.0,0.0,0.0]
	for i in colors.size():
		var weights = colors[i]
		for digit in 5:
			var w = weights[digit] if digit<4 else joints[i].x
			if w>0.75:
				counts[digit] += 1
				pad_y[digit] += arrays[Mesh.ARRAY_VERTEX][i].y
				if joints[i].y>0.75: tips[digit] += 1
	for digit in 5:
		assert(counts[digit]>100 and tips[digit]>20)
		pad_y[digit] /= counts[digit]
		if digit>1: assert(pad_y[digit]<pad_y[digit-1])

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	g.rewarded = true
	var tool = g.tool
	for mesh in tool.GRIPS+tool.SUPPORT_GRIPS+[preload("res://workshop/barrow_grip.res")]:
		audit(mesh)
	for kind in [0,1,2,3,1]:
		g.equip(kind)
		assert(is_instance_valid(tool.trigger)==(kind>=2))
		for quiet in [false,true]:
			tool.reduced = quiet
			for active in [false,true,false]:
				tool.drilling = active and kind>=2
				for i in 24: tool.animate(1.0/60,0,0)
				var glove = tool.rear.get_child(0)
				var fit = glove.get_instance_shader_parameter("handle_fit")
				assert(fit.x>0.02 and fit.y>0.03)
				if kind>=2:
					var offset = glove.get_instance_shader_parameter("hardware").w
					assert(is_equal_approx(offset,0.0 if active else 0.009))
					assert(is_equal_approx(tool.trigger.position.z,-0.032-offset))
				elif kind==1:
					var profile = tool.support.get_child(0).get_instance_shader_parameter("hardware")
					assert(is_equal_approx(profile.x,1.0+tool.support.position.y))
	g.free()
	print("FINGER CONTACT PASS")
	quit()
