extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://contacts_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.equip(1)
	var cell = Vector3i(0,-16,0)
	g.terrain.ores[cell] = 43
	# Use a single point of damage to exercise all three intermediate cuts.
	var left = Vector3(cell)+Vector3.LEFT*0.21
	var right = Vector3(cell)+Vector3.RIGHT*0.21
	assert(g.strike.chip(g,cell,3,left,Vector3.BACK))
	assert(g.strike.chip(g,cell,3,right,Vector3.BACK))
	var cut = g.terrain.fractures[cell]
	assert(cut.point.x>0 and cut.history.size()==1 and cut.history[0].point.x<0)
	assert(g.strike.chip(g,cell,3,right+Vector3.FORWARD*0.05,Vector3.BACK))
	assert(g.terrain.fractures[cell].history.size()==1)
	assert(g.terrain.fractures[cell].damage==3)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	assert(g.terrain.fractures[cell].history[0].point==cut.history[0].point)
	assert(g.terrain.mat.get_shader_parameter("scar_count")==2)
	var fx = g.mining
	assert(fx.material_layer(43,1)==5 and fx.material_layer(53,1)==2)
	fx.scatter(Vector3.UP,Vector3.UP,1,Color.GRAY)
	g.tool.reduced = false
	g.equip(1)
	g.strike.kick(g.tool,false,false,5,Vector3.BACK)
	var low = g.strike.frequency
	g.sound.impact(1,-16,false,5)
	var stone_pitch = g.sound.players.steel.pitch_scale
	g.strike.kick(g.tool,false,false,2,Vector3.BACK)
	g.sound.impact(1,-16,false,2)
	assert(g.strike.frequency>low and g.sound.players.steel.pitch_scale>stone_pitch)
	g.strike.cancel(g)
	var big = fx.chips[0]
	var small = fx.chips[1]
	big.size = 1.0
	small.size = 0.5
	small.node.position.x = 0.05
	big.velocity = Vector3.RIGHT
	small.velocity = Vector3.LEFT
	for i in [2,3]: fx.chips[i].life = 0
	fx.collide_stones()
	assert(small.velocity.x>big.velocity.x and big.velocity.x>0)
	assert(is_equal_approx(big.velocity.x+0.125*small.velocity.x,0.875))
	var speed = small.velocity
	fx.collide_stones()
	assert(small.velocity==speed)
	g.equip(0)
	g.tool.reduced = false
	var events = []
	g.tool.soil_sifted.connect(func(_p,_v,_c,_m): events.append("sift"))
	g.tool.soil_released.connect(func(_p,_v,_c): events.append("release"))
	g.tool.contact(Color.BROWN,0.0)
	var dry = g.tool.release_phase
	for rate in [30,60,120]:
		g.tool.contact(Color.BROWN,0.55)
		assert(g.tool.release_phase>dry)
		for frame in rate:
			g.tool.animate(1.0/rate,1.0-float(frame)/rate,0)
		assert(events==["sift","release"])
		events.clear()
	g.tool.reduced = true
	g.tool.contact(Color.BROWN)
	g.tool.animate(0.02,0.1,0)
	assert(events.is_empty())
	g.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("CONTACT PHYSICS PASS")
	quit()
