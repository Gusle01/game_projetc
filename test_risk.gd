extends SceneTree

func _initialize():
	run.call_deferred()

func press(game,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._input(key)

func run():
	var scene = load("res://main.tscn")
	var path = "user://risk_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var r = g.risk
	var layout = r.rooms.duplicate()
	assert(layout.size()==8 and r.seams.size()==40)
	for cell in r.seams:
		assert(g.terrain.solid(cell) and g.deposits.ores[cell]==r.GEMS[r.seams[cell]])
	press(g,KEY_K)
	press(g,KEY_I)
	assert(g.menu.shop==g.menu.RISK)
	g.cash = 10000
	g.bag = [0,0,0,2]
	g.held[0] = true
	r.craft(0)
	assert(r.gear.is_empty() and g.cash==10000)
	g.held.clear()
	r.craft(0)
	r.craft(0)
	assert(g.bag.is_empty() and g.cash==9750)
	r.switch_tab(true)
	assert(g.menu.options.get_child_count()==9)
	press(g,KEY_I)
	assert(not g.menu.visible)
	g.player.position = Vector3(layout[0])
	r.tick(3.1,0)
	assert(g.stamina==96 and r.prompt()=="")
	g.player.position.x += 1.5
	r.tick(3.0,0)
	assert(g.stamina==96)
	press(g,KEY_E)
	press(g,KEY_E)
	assert(g.cash==10250 and r.paid.has(0))
	g.bag = [8,8,10]
	g.player.position = Vector3(layout[1])
	r.craft(1)
	assert(not r.gear.has(1))
	r.tick(4,0)
	assert(g.stamina==86)
	g.home()
	r.craft(1)
	g.player.position = Vector3(layout[1])
	r.tick(4,0)
	assert(g.stamina==98)
	g.player.position = Vector3(layout[3])
	r.tick(0.1,0)
	var vein = layout[3]+Vector3i(0,1,-3)
	g.drill = true
	g.equip(2)
	g.dig(Vector3(vein))
	for dx in [-1,0,1]:
		assert(g.deposits.loose.has(vein+Vector3i(dx,absi(dx),0)))
	assert(g.bag.is_empty())
	g.bag = [2,3]
	g.player.position = Vector3(layout[5])
	r.tick(13,0)
	assert(g.stamina<90)
	var cash = g.cash
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	r = g.risk
	assert(g.resumed and r.rooms==layout and r.paid.has(0) and r.gear.size()==2)
	assert(r.active==5 and r.elapsed==13 and g.deposits.loose.has(vein))
	assert(r.tick(11,0))
	cash -= ceili(cash*0.2)
	assert(g.player.position.y>0 and g.bag==[2,3] and g.cash==cash and g.stamina==g.maximum)
	g.player.position = Vector3(layout[7])
	r.tick(0.1,0)
	assert(r.prompt()=="")
	for x in [-1.34,1.34,0]:
		g.player.position.x = layout[7].x+x
		press(g,KEY_E)
	assert(r.paid.has(7) and g.cash==cash+4200)
	assert(g.trail.current.survey==4200)
	g.home(true)
	assert(g.trail.last.survey==4200 and g.menu.shop==g.menu.REPORT)
	g.menu.dismiss()
	g.bag = [9,9,16,2,2,2,23,33,33,34,36,36,37]
	for i in range(2,6): r.craft(i)
	assert(r.gear.size()==6 and g.bag.is_empty())
	g.player.position = Vector3(layout[4])
	r.tick(7,0)
	assert(is_equal_approx(g.stamina,93.0))
	g.player.position = Vector3(layout[6])
	r.tick(3.1,0)
	assert(is_equal_approx(g.stamina,86.6))
	g.player.position = Vector3(layout[5])
	r.tick(47,0)
	assert(is_equal_approx(g.stamina,86.6))
	g.player.position = Vector3(layout[3])
	r.tick(0.1,0)
	g.dig(Vector3(vein+Vector3i(2,0,0)))
	for cell in r.seams:
		if r.seams[cell]==3: assert(g.deposits.loose.has(cell))
	g.home()
	g.free()
	# With every candidate mined, even a save without risk metadata must keep its tunnels.
	var data = FileAccess.open(path,FileAccess.READ).get_var()
	data.erase("risk")
	data.erase("layout")
	for x in [-4,4]:
		for z in [-3,0,3]: data.holes[Vector3i(x,-63,z)] = true
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_var(data)
	file.close()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(not g.risk.rooms.has(0) and g.terrain.holes.has(Vector3i(-4,-63,3)))
	g.free()
	DirAccess.remove_absolute(path)
	print("RISK PASS")
	quit()
