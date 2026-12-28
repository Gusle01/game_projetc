extends SceneTree

func _initialize(): run.call_deferred()

func press(g,code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = g.SPAWN
	g.camera.rotation.x = -0.62
	var pos = g.camera.global_position-g.camera.global_basis.z*1.21
	var ore = g.deposits.drop(0,pos,2)
	ore.freeze = true
	var key = ore.pickup_key
	for i in 4: await physics_frame
	var field = g.inspection
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	g._input(click)
	assert(field.visible)
	g._input(click)
	assert(not field.visible and not paused)
	g.keys.restore({g.keys.CANCEL:KEY_F9,KEY_F:KEY_F10})
	press(g,KEY_F9)
	assert(field.visible and paused and not ore.visible and not g.tool.visible)
	assert(field.pivot.get_child(0).visibility_range_begin==0)
	assert(field.lot==g.assay.sample(g.deposits.world_seed,0,2))
	var motion = InputEventMouseMotion.new()
	motion.relative = Vector2(40,17)
	var scroll = InputEventMouseButton.new()
	scroll.button_index = MOUSE_BUTTON_WHEEL_UP
	scroll.pressed = true
	g._input(scroll)
	assert(field.zoom>1.0)
	var aim = g.camera.transform
	g._input(motion)
	assert(field.yaw>0 and g.camera.transform==aim)
	press(g,KEY_ESCAPE)
	assert(not paused and ore.visible and g.tool.visible and g.bag.is_empty())
	g.capacity = 0
	press(g,KEY_F9)
	press(g,KEY_F10)
	assert(g.deposits.loose.has(key) and not paused and ore.visible)
	g.capacity = 10
	press(g,KEY_F9)
	press(g,KEY_F10)
	assert(g.bag==[0] and not g.deposits.loose.has(key) and not paused)
	assert(g.quality.bag[0]==[2])
	var count = 0
	for kind in g.assay.FEED:
		var sample = g.deposits.drop(kind,pos,3)
		sample.freeze = true
		for i in 2: await physics_frame
		press(g,KEY_F9)
		assert(field.visible and field.key==sample.pickup_key)
		assert(field.lot==g.assay.sample(g.deposits.world_seed,kind,3))
		var visual = field.pivot.get_child(0)
		for part in [visual]+visual.get_children():
			assert(part.visibility_range_begin==0)
		press(g,KEY_ESCAPE)
		assert(sample.visible and g.bag==[0])
		g.deposits.take(sample.pickup_key)
		count += 1
	print("checked ",count)
	g.free()
	print("FIELD INSPECTION PASS")
	quit()
