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
	var path = "user://trail_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var t = g.trail
	assert(t.rooms.size()==6 and t.seams.size()==30)
	var layout = t.rooms.duplicate(true)
	var p = t.rooms[0][0]
	g.player.position = Vector3(p)
	assert(t.nearby()==0)
	var before = g.cash
	g.tool.reduced = true
	press(g,KEY_E)
	press(g,KEY_E)
	assert(t.opened.size()==1 and g.cash==before+180)
	assert(not t.treasure[0].visible and t.lids[0].rotation.x< -1.8)
	var cell = p+Vector3i(0,1,-3)
	assert(g.deposits.ores[cell]==3)
	g.steel = true
	g.equip(1)
	g.dig(Vector3(cell))
	assert(g.deposits.loose.has(cell) and g.bag.is_empty())
	# Aim directly at the test ingot even when the same strike released other ore.
	var ingot = g.deposits.loose[cell].position
	g.player.position = ingot+Vector3(0,-0.6,0.77)
	g.camera.look_at(ingot)
	assert(g.nearest_item()==cell)
	press(g,KEY_F)
	assert(g.bag.has(3) and t.current.count==1)
	g.stamina = 40
	for band in [1,2]:
		var cells = []
		for depth in range(10,19): cells.append(Vector3i(0,-20*band-depth,0))
		t.strike(cells)
		t.strike(cells)
		if t.warning>0:
			g.player.position.x += 2
			t.tick(2.1)
	assert(t.current.water==1 and t.current.rocks==1 and g.stamina==65)
	t.warning = 1
	t.target = g.player.position
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	t = g.trail
	assert(t.rooms==layout and t.opened.has(0) and t.spent.size()==2)
	assert(g.deposits.collected.has(cell) and not g.deposits.loose.has(cell))
	press(g,KEY_Y)
	g._physics_process(2)
	assert(t.warning==1 and g.menu.shop==g.menu.REPORT)
	press(g,KEY_Y)
	t.tick(1.1)
	assert(g.stamina==53)
	g.home(true)
	assert(g.menu.shop==g.menu.REPORT and g.menu.visible)
	assert(t.current.is_empty() and t.last.value==g.quality.sell_amount(3,1) and t.last.coins==180)
	assert(g.cash==before+180 and g.bag.has(3))
	g.menu.dismiss()
	press(g,KEY_Y)
	assert(g.menu.title.text=="귀환 정산" and g.cash==before+180)
	g.menu.dismiss()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.trail.last.count==1 and g.trail.current.is_empty())
	assert(g.trail.rooms==layout and g.trail.opened.has(0))
	g.free()
	DirAccess.remove_absolute(path)
	print("TRAIL PASS")
	quit()
