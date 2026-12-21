extends SceneTree
var g

func _initialize(): run.call_deferred()

func press(code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	g._input(key)

func click(button):
	var event = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	g._input(event)

func run():
	var path = "user://blast_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var b = g.blasting
	var t = g.terrain
	g.cash = 360
	g.menu.show_page(1)
	for i in 2: g.menu.options.get_child(2).pressed.emit()
	assert(b.stock==2 and g.cash==0 and g.menu.options.get_child(2).disabled)
	g.menu.dismiss()
	press(KEY_X)
	assert(not b.armed)
	# Open a shaft and knock out support under two stacked sand cells.
	var cell = Vector3i(0,-4,2)
	g.steel = true
	g.equip(1)
	g.dig(Vector3(0,-7,2))
	assert(not t.solid(cell) and not t.solid(cell+Vector3i.DOWN))
	assert(b.debris.get_child_count()>0 and b.debris.get_child_count()<=b.MAX_DEBRIS)
	var chunk = b.debris.get_child(0)
	var initial = chunk.position.y
	for tick in 8: await physics_frame
	assert(chunk.position.y<initial)
	for y in [0,-2,-4,-6,-8]:
		g.dig(Vector3(0,y,4))
	g.equip(0)
	g.player.position = Vector3(0,-8.42,4)
	g.player.velocity = Vector3.ZERO
	g.camera.rotation.x = -1.54
	for tick in 85: await physics_frame
	assert(b.debris.get_child_count()==0)
	press(KEY_X)
	await physics_frame
	await physics_frame
	assert(b.ready_to_fire)
	click(MOUSE_BUTTON_RIGHT)
	assert(not b.armed and b.stock==2)
	press(KEY_X)
	g.menu.show_page(-1)
	assert(not b.armed)
	g.menu.dismiss()
	g.camera.rotation.x = 1.44
	for tick in 18: await physics_frame
	press(KEY_X)
	click(MOUSE_BUTTON_LEFT)
	for tick in 2: await physics_frame
	assert(b.armed and b.stock==2 and not b.ready_to_fire)
	g.camera.rotation.x = -1.54
	var hit = b.trace(b.RANGE)
	var blocked = Vector3i((hit.position-hit.normal*0.35).round())
	t.protected_cells[blocked] = true
	click(MOUSE_BUTTON_LEFT)
	for tick in 2: await physics_frame
	assert(b.stock==2 and b.armed and b.status.contains("보호"))
	t.protected_cells.erase(blocked)
	var anchor = Vector3i(1,-11,4)
	t.protected_cells[anchor] = true
	var before = t.holes.size()
	# A buried chest can restore stamina independently of the blast.
	g.lodge.buried.clear()
	# A spring in the first 20 m can also heal on the same strike.
	g.trail.spent[0] = true
	var stamina = g.stamina
	var target = Vector3i(0,-11,4)
	assert(t.solid(target))
	click(MOUSE_BUTTON_LEFT)
	for tick in 3: await physics_frame
	assert(b.stock==1 and not b.armed and g.stamina==stamina)
	assert(t.holes.size()-before>70 and t.solid(anchor))
	assert(g.deposits.loose.has(target) and g.bag.is_empty())
	var after = t.holes.size()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.blasting.stock==1 and not g.blasting.armed)
	assert(g.terrain.holes.size()==after and g.deposits.loose.has(target))
	g.free()
	DirAccess.remove_absolute(path)
	print("BLASTING PASS")
	quit()
