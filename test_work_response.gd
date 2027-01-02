extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var tool = preload("res://equipment.gd").new()
	root.add_child(tool)
	tool.equip(1)
	for fps in [30,60,120]:
		var dt = 1.0/fps
		tool.clean()
		tool.equip(1)
		tool.fatigue = 1.0
		for i in fps*4: tool.update_workwear(dt)
		assert(is_equal_approx(tool.perspiration,1.0-exp(-0.76)))
		var wet = tool.perspiration
		tool.equip(0)
		tool.update_workwear(0)
		assert(tool.perspiration==wet)
		assert(tool.left_glove.get_shader_parameter("perspiration")>0.5)
		tool.fatigue = 0.0
		for i in fps: tool.update_workwear(dt)
		assert(tool.perspiration<wet and tool.perspiration>0.4)
		tool.clean()
		tool.update_workwear(dt)
		assert(tool.glove_material.get_shader_parameter("perspiration")==0)
		tool.equip(1)
		tool.windup = 0.33
		for i in fps/5: tool.animate(dt,0,0)
		assert(tool.arm_load.y>tool.arm_load.x)
		tool.windup = 0.95
		for i in fps/5: tool.animate(dt,0,0)
		assert(tool.arm_load.x>tool.arm_load.y)
		tool.windup = 0.0
		var peaks = []
		for kind in [2,3]:
			tool.equip(kind)
			tool.reduced = false
			tool.drilling = true
			tool.pressure = 1.1
			var peak = 0.0
			for i in fps:
				tool.percussion = 10.5*TAU*i*dt
				tool.animate(dt,1.0-fmod(i*dt*3,1.0),0)
				if i<fps/3: continue
				var point = tool.grip.transform*tool.BIT_TIP
				assert(Vector2(point.x,point.y).length()<0.001)
				peak = maxf(peak,tool.motor_pulse.length())
			peaks.append(peak)
			tool.reduced = true
			tool.animate(dt,0,0)
			assert(tool.motor_pulse==Vector2.ZERO)
		assert(peaks[0]>peaks[1]*2 and peaks[1]>0.2)
		tool.reduced = false
		tool.drilling = false
	tool.free()
	print("WORK RESPONSE PASS")
	quit()
