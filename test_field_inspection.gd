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
	assert(not g.lower_body.visible)
	for part in field.rig.find_children("*","MeshInstance3D",true,false):
		assert(part.mesh not in g.tool.GRIPS and part.mesh!=g.tool.canvas_shape())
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
	assert(field.zoom>1.0 and not field.lens.visible)
	g._input(scroll)
	assert(field.lens.visible)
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
	# Field brushing must follow the remapped action and stay per drop.
	g.keys.restore({g.keys.DIG:KEY_F8,g.keys.CANCEL:KEY_F9,KEY_F:KEY_F10})
	var first = g.deposits.drop(2,pos)
	first.freeze = true
	var other = g.deposits.drop(2,pos+Vector3.RIGHT*2)
	other.freeze = true
	for i in 3: await physics_frame
	press(g,KEY_F9)
	assert(field.visible and field.key==first.pickup_key)
	var sample_lot = field.lot
	press(g,KEY_F8)
	motion.relative = Vector2(180,0)
	g._input(motion)
	assert(field.brush.visible and field.yaw==0 and first.brushed==0.25 and other.brushed==0)
	var release = InputEventKey.new()
	release.keycode = KEY_F8
	release.pressed = false
	g._input(release)
	g._input(motion)
	assert(not field.brush.visible and field.yaw>0 and first.brushed==0.25)
	press(g,KEY_ESCAPE)
	var saved = first.state()
	var id = first.pickup_key
	g.deposits.take(id)
	g.deposits.restore_drops({id:saved})
	first = g.deposits.loose[id]
	first.freeze = true
	for i in 3: await physics_frame
	press(g,KEY_F9)
	assert(field.visible and first.brushed==0.25)
	press(g,KEY_F8)
	for i in 4: g._input(motion)
	assert(first.brushed==1.0 and not field.brush.visible and other.brushed==0)
	assert(field.lot==sample_lot and first.grade==0 and g.bag==[0])
	press(g,KEY_ESCAPE)
	g.deposits.take(id)
	g.deposits.take(other.pickup_key)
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
		for i in 6: g._input(scroll)
		var frame = -field.pivot.position.z*tan(deg_to_rad(g.camera.fov)*0.5)
		for part in [visual]+visual.get_children():
			var xform = field.pivot.transform*visual.transform
			if part!=visual: xform *= part.transform
			for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var point = xform*v
				assert(-point.z*field.rig.scale.z>g.camera.near)
				assert(absf(point.y/point.z)<0.61*frame/-field.pivot.position.z)
		press(g,KEY_ESCAPE)
		assert(sample.visible and g.bag==[0])
		g.deposits.take(sample.pickup_key)
		count += 1
	print("checked ",count)
	g.free()
	print("FIELD INSPECTION PASS")
	quit()
