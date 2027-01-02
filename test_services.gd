extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://service_grid_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var t = g.terrain
	for x in range(-6,7):
		for z in range(-5,6):
			for y in range(-19,-15): t.holes[Vector3i(x,y,z)] = true
	t.rebuild()
	g.player.position = Vector3(0,-19.5,3)
	g.camera.rotation.x = -0.63
	for i in 4: await physics_frame
	var b = g.building
	var s = b.services
	var m = g.menu
	g.cash = 3000
	b.wood = 15
	g.bag = [0,0,0,9,9]
	m.show_page(m.BUILD)
	for frame in 3: await process_frame
	assert(m.card.size.y<=720)
	m.options.get_child(0).get_child(1).pressed.emit()
	assert(m.page==1 and m.options.get_child_count()==6)
	for frame in 3: await process_frame
	assert(m.card.size.y<=720)
	var language = b.Loc.language
	for code in ["en","ja","ko"]:
		b.Loc.select(code)
		m.refresh()
		for frame in 3: await process_frame
		assert(m.card.size.y<=720 and m.card.size.x<=1280)
		assert(b.NAMES[8]=={"en":"Generator","ja":"発電機","ko":"발전기"}[code])
	b.Loc.select(language)
	var gen = Vector3(-3,-19.5,0)
	var pump = Vector3(-1,-19.5,0)
	var intake = Vector3(1,-19.5,0)
	var fan = Vector3(2,-19.5,-2)
	var lamp = Vector3(0,-19.5,-2)
	var other = Vector3(-4,-19.5,-2)
	var far_pipe = Vector3(4,-19.5,0)
	var layout = {gen:8,pump:9,intake:10,fan:11,lamp:12,other:12,far_pipe:10}
	for p in layout:
		var k = layout[p]
		if k!=8: b.kits[k] = 1
		g.player.position = p+Vector3.BACK*2.3
		g.camera.look_at(p)
		for i in 3: await physics_frame
		b.choose(k)
		assert(b.ready_to_place and b.preview.position.distance_to(p)<0.04)
		b.confirm()
		assert(b.selecting<0)
		if k==9: assert(s.power.size()==1)
	assert(s.placement_hint(12,gen+Vector3.BACK).contains("0 kW"))
	assert(s.links.size()==5)
	assert(g.cash==2350 and g.bag.is_empty() and b.wood==13)
	var points = b.placed.keys()
	assert(s.power[points[0]]==4 and s.outlets.size()==2)
	assert(s.status[points[5]]=="전력 부족" and not s.power.has(points[5]))
	g.player.position = Vector3(0,-19.5,1)
	s.tick(0.25)
	b.lighting(0.25)
	assert(s.ventilated and b.lights[points[4]].visible and not b.lights[points[5]].visible)
	b.selected = points[0]
	m.show_page(m.FACILITY)
	assert(s.load_kw==4 and g.office.fuel==2879.0)
	s.tick(720)
	assert(g.office.fuel==0 and s.power.is_empty() and s.load_kw==0)
	assert(s.status[b.selected]=="연료 부족")
	g.office.refill()
	assert(g.office.fuel==1440 and g.cash==2230 and s.load_kw==4)
	s.toggle()
	assert(s.power.is_empty() and s.outlets.is_empty())
	m.dismiss()
	s.tick(0.25)
	assert(not s.ventilated and g.office.fuel==1440)
	# A wet cut feeds the actual seepage simulation, including in low FX mode.
	var water = g.atmosphere.seepage
	g.tool.reduced = true
	water.expose([Vector3i(0,-19,1)])
	assert(water.pulses==4)
	for pulse in 4: water.flow(0.7,true)
	assert(b.floods.size()==1)
	var pos = b.floods.keys()[0]
	assert(is_equal_approx(b.floods[pos],0.42))
	for i in 4: b.inflow(pos)
	b.water_tick(1)
	assert(b.water_depth>0.64 and b.water_depth<=0.65 and not b.draining)
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	for i in 3: await physics_frame
	b = g.building
	s = b.services
	assert(g.resumed and s.power.is_empty() and b.floods.has(pos))
	assert(g.office.fuel==1440 and g.office.report.upkeep==20)
	b.selected = points[0]
	g.menu.show_page(g.menu.FACILITY)
	s.toggle()
	g.menu.dismiss()
	b.water_tick(1)
	assert(b.draining and b.water_depth<0.57)
	b.water_tick(7)
	assert(b.water_models.is_empty() and b.floods.is_empty())
	b.selected = points[2]
	g.menu.show_page(g.menu.FACILITY)
	b.dismantle()
	assert(s.outlets.is_empty() and not s.power.has(points[1]) and s.power.has(points[5]))
	assert(b.kits[10]==1)
	# A blocked line cannot power devices on the other side of a pillar.
	assert(not s.clear_path(Vector3(0,-18,0),Vector3(0,-18,9),8.0))
	g.terrain.holes.erase(Vector3i(-2,-19,0))
	g.terrain.rebuild()
	for i in 3: await physics_frame
	assert(not s.clear_path(gen+Vector3.UP*0.4,pump+Vector3.UP*0.4,8.0))
	g.terrain.excavate(Vector3(-2,-19,0),0.49)
	for i in 3: await physics_frame
	assert(s.clear_path(gen+Vector3.UP*0.4,pump+Vector3.UP*0.4,8.0))
	# Reproduce a spore room tick with and without airflow.
	g.player.position = Vector3(g.risk.rooms[1])
	s.ventilated = false
	g.stamina = 100
	g.risk.tick(3.0,0.0)
	assert(g.stamina==95)
	s.ventilated = true
	g.risk.tick(1.0,0.0)
	assert(g.stamina==92.5)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("SERVICES PASS")
	quit()
