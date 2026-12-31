extends SceneTree

func _initialize(): run.call_deferred()

var peak = 0.0

func audit_wrists(tool):
	for front in [false,true]:
		var hand = tool.support if front else tool.rear
		var arm = tool.left_sleeve if front else tool.sleeve
		var pose = tool.grip.transform*hand.transform
		var elbow = arm.transform*(Vector3.DOWN*0.5)
		var angle = rad_to_deg(pose.basis.z.angle_to(elbow-pose*tool.WRIST))
		assert(is_finite(angle))
		peak = maxf(peak,angle)

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	g.rewarded = true
	var tool = g.tool
	var camera = g.camera.transform
	for fps in [30,60,120]:
		peak = 0.0
		var dt = 1.0/fps
		g.equip(0)
		tool.reduced = false
		tool.resistance = 0.7
		var heights = []
		for volume in [1,7]:
			tool.contact(Color.BROWN,0.5,volume)
			for i in range(fps/2+1):
				tool.animate(dt,1.0-i*dt,0)
				audit_wrists(tool)
			heights.append((tool.grip.transform*tool.SPADE_EDGE).y)
			for i in range(fps/2+1,fps+1):
				tool.animate(dt,1.0-i*dt,0)
				audit_wrists(tool)
			assert(not tool.loaded_soil)
		print(fps," Hz scoop heights ",heights)
		assert(heights[1]<heights[0]-0.02)
		g.equip(1)
		tool.embedded = true
		tool.resistance = 1.4
		var tips = []
		for side in [-1,1]:
			tool.contact(Color.GRAY,0,0,Vector3(side,0,2).normalized())
			for i in fps:
				tool.animate(dt,1.0-i*dt,0)
				audit_wrists(tool)
				if i==fps/2: tips.append(tool.grip.transform*tool.POINT)
		assert(absf(tips[0].x-tips[1].x)>0.045)
		for kind in [2,3]:
			g.equip(kind)
			tool.drilling = true
			tool.reduced = false
			for i in fps: tool.animate(dt,0,0)
			var shoulder = tool.shoulder_for(1)
			tool.pressure = 1.25
			for i in fps:
				tool.animate(dt,0,0)
				audit_wrists(tool)
				var tip = tool.grip.transform*tool.BIT_TIP
				assert(Vector2(tip.x,tip.y).length()<0.001)
			assert(tool.shoulder_for(1).z<shoulder.z-0.025)
			tool.drilling = false
			tool.pressure = 0.0
			for i in fps/2: tool.animate(dt,0,0)
			assert(tool.drill_brace<0.001)
			tool.reduced = true
			tool.drilling = true
			tool.pressure = 1.25
			tool.animate(dt,0,0)
			assert(tool.drill_brace==0)
		print(fps," Hz peak wrist angle ",peak)
		assert(peak<40.0)
	assert(g.camera.transform==camera)
	g.free()
	print("STROKE WEIGHT PASS")
	quit()
