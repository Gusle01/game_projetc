extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://village_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.village.daylight>0.99 and not g.village.lights.front().visible)
	g.day_time = 0.9
	for tick in 3: await physics_frame
	assert(g.village.daylight==0 and g.village.lights.front().visible)
	var time = g.day_time
	g.menu.show_page(-1)
	for tick in 5: await physics_frame
	assert(g.day_time==time)
	g.menu.dismiss()
	g.steel = true
	g.drill = true
	g.rewarded = true
	for kind in 4:
		g.equip(kind)
		var idle = g.tool.grip.position
		g.tool.animate(0.016,0.12,0)
		assert(g.tool.grip.position!=idle)
		assert(g.tool.sleeve.scale.y>0)
	for key in ["bird","drop","cricket"]:
		assert(g.sound.clips[key].data.size()==g.sound.RATE*2)
	g.SaveData.write(g)
	g.free()
	var loaded = scene.instantiate()
	loaded.save_path = path
	root.add_child(loaded)
	assert(is_equal_approx(loaded.day_time,time) and loaded.village.daylight==0)
	loaded.day_time = 0.999999
	for tick in 3: await physics_frame
	assert(loaded.day_time<0.01)
	loaded.free()
	DirAccess.remove_absolute(path)
	print("VILLAGE PASS")
	quit()
