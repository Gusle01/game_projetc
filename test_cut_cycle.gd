extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.drill = true
	g.rewarded = true
	g.steel = true
	g.camera.rotation.x = -1.55
	for i in 4: await physics_frame
	var dt = 1.0/60
	for id in 4:
		var last = INF
		for rank in 6:
			g.forge.ranks[id] = rank
			g.workshop.upgrades[id] = int(rank>0)
			g.equip(id)
			g.strike.advance(g,dt,true)
			var prep = g.strike.duration
			assert(prep>0 and prep<last)
			assert(g.dig_interval(0)>0)
			last = prep
			g.strike.cancel(g)
		g.forge.ranks[id] = 0
		g.workshop.upgrades[id] = 0
	g.equip(0)
	var soil = Vector3i(0,0,4)
	var dry = g.cut_interval(soil,0)
	assert(is_equal_approx(dry,0.98))
	assert(g.cut_interval(Vector3i(0,-3,4),0)>dry)
	assert(g.cut_interval(Vector3i(0,-4,4),0)<dry)
	g.village.weather.rain = 1
	assert(g.cut_interval(soil,0)>dry*1.2)
	g.village.weather.rain = 0
	var s = g.forge.service
	s.wear[0] = 180
	g.equip(0)
	assert(is_equal_approx(g.tool.blades[0].get_shader_parameter("wear_level"),0.9))
	g.cash = 1000
	assert(s.repair(g,0) and g.tool.blades[0].get_shader_parameter("wear_level")==0)
	for id in 4:
		var t = load("res://terrain.gd").new()
		root.add_child(t)
		var frame = g.Rules.cut_frame(id,Vector3.UP,Vector3.RIGHT)
		var target = Vector3i(0,-2,0)
		var cells = t.excavate(Vector3(target),g.RADII[id],null,g.Rules.EXTREME,true,frame,target)
		assert(target in cells)
		if id==0:
			assert(target+Vector3i.FORWARD in cells and target+Vector3i.RIGHT not in cells)
			assert(target+Vector3i.DOWN not in cells)
		if id==1: assert(target+Vector3i.RIGHT in cells)
		if id>=2: assert(target+Vector3i.DOWN in cells)
		t.free()
	g.free()
	print("CUT CYCLE PASS")
	quit()
