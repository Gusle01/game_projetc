extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.camera.rotation.x = -1.27
	for i in 3: await physics_frame
	var camera_pose = g.camera.transform
	var tool = g.tool
	var legs = g.lower_body
	g.steel = true
	g.drill = true
	g.rewarded = true
	for fps in [30,60,120]:
		var dt = 1.0/fps
		g.equip(0)
		tool.clean()
		tool.reduced = false
		tool.fatigue = 1.0
		var peak = 0.0
		for i in fps:
			tool.animate(dt,0,0)
			peak = maxf(peak,tool.tremor.length())
		assert(peak>0.003 and peak<0.011)
		legs.update_pose(g,dt)
		var soles = [legs.boots[0].transform,legs.boots[1].transform]
		var knee = legs.pads[0].position
		for i in fps:
			tool.windup = float(i+1)/fps
			tool.animate(dt,0,0)
			legs.update_pose(g,dt)
			assert(tool.tremor==Vector2.ZERO)
		assert(tool.stance.y>0.95 and legs.pads[0].position.y<knee.y-0.07)
		for side in 2: assert(legs.boots[side].transform.is_equal_approx(soles[side]))
		tool.contact(Color.BROWN,0.9,4)
		var dust = tool.arm_dust
		assert(dust.y>dust.x)
		g.equip(1)
		assert(tool.sleeve.get_child(0).get_instance_shader_parameter("fallout")==dust.y)
		assert(tool.support.get_child(0).get_instance_shader_parameter("fallout")==dust.x)
		for i in fps:
			tool.windup = float(i+1)/fps
			tool.animate(dt,0,0)
			if i==int(0.4*fps): assert(tool.stance.x>0.3 and tool.stance.z<0.0)
		assert(tool.stance.x< -0.4 and tool.stance.z>0.6)
		tool.windup = 0
		for kind in [2,3]:
			g.equip(kind)
			tool.reduced = false
			tool.drilling = true
			tool.pressure = 1.3
			for i in fps:
				tool.percussion = 10.5*TAU*i*dt
				tool.animate(dt,0,0)
				assert(tool.tremor==Vector2.ZERO)
				if i>fps/3:
					var tip = tool.grip.transform*tool.BIT_TIP
					assert(Vector2(tip.x,tip.y).length()<0.001)
			assert(tool.stance.y>0.36 and tool.arm_load.y>tool.arm_load.x)
			tool.reduced = true
			tool.animate(dt,0,0)
			assert(tool.tremor==Vector2.ZERO and tool.stance==Vector3.ZERO)
		assert(g.camera.transform==camera_pose)
		tool.clean()
		assert(tool.arm_dust==Vector2.ZERO)
		assert(tool.left_sleeve.get_child(0).get_instance_shader_parameter("fallout")==0.0)
	g.free()
	print("BODY BALANCE PASS")
	quit()
