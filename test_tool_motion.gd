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
	g.player.position = Vector3(0,0.5,4)
	g.camera.rotation.x = -1.55
	for i in 4: await physics_frame
	var tool = g.tool
	var dt = 1.0/60
	for kind in [0,1]:
		g.equip(kind)
		var rest = tool.grip.position
		tool.windup = 0.31
		tool.animate(dt,0,0)
		var rise = tool.grip.position.y-rest.y
		assert(rise<0 if kind==0 else rise>0.10)
		tool.windup = 0.0
		if kind==0:
			tool.animate(dt,0.30,0)
			assert(tool.scoop.visible and tool.grip.basis.z.x< -0.6)
			tool.animate(dt,0.0,0)
			assert(not tool.scoop.visible)
	for kind in [2,3]:
		g.player.position.x = 3.0 if kind==3 else 0.0
		for i in 3: await physics_frame
		g.equip(kind)
		var rest = tool.grip.position
		g.cooldown = 0.3
		g.strike.advance(g,dt,true)
		assert(not tool.drilling)
		g.cooldown = 0.0
		g.strike.advance(g,dt,true)
		assert(tool.drilling and g.strike.duration>0)
		while g.strike.duration>0: g.strike.advance(g,dt,true)
		assert(g.cooldown>0)
		for i in 24:
			g.strike.advance(g,dt,true)
			tool.animate(dt,maxf(0,1.0-i/10.0),0)
		assert(tool.feed==1.0 and tool.spin==1.0 and tool.grip.position.z<rest.z-0.10)
		var tip = tool.grip.transform*Vector3(0,0.18,-0.615)
		assert(Vector2(tip.x,tip.y).length()<0.025)
		if kind==3:
			assert(tool.fins.rotation.y<0 and tool.grip.rotation.z>0.2)
		else:
			assert(tool.fins==null and tool.grip.rotation.z<0)
		g.strike.advance(g,dt,false)
		tool.animate(dt,0,0)
		assert(not tool.drilling and tool.spin>0 and tool.feed<1)
		for i in 20: tool.animate(dt,0,0)
		assert(tool.spin==0 and tool.feed==0)
		tool.drilling = true
		g.strike.cancel(g)
		assert(not tool.drilling)
	g.free()
	print("TOOL MOTION PASS")
	quit()
