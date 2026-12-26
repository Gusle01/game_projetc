extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://backup_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.cash = 51
	assert(g.SaveData.write(g))
	g.cash = 91
	assert(g.SaveData.write(g))
	assert(g.SaveData.read_slot(path+".bak").cash==51)
	g.free()
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_32(3500)
	file.store_32(0)
	file.close()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.from_backup and g.resumed and g.cash==51)
	assert(g.SaveData.write(g) and not g.from_backup)
	assert(g.SaveData.read_slot(path+".bak").cash==51)
	g.free()
	DirAccess.remove_absolute(path)
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.from_backup and g.cash==51)
	g.free()
	DirAccess.remove_absolute(path+".bak")
	DirAccess.rename_absolute(path+".bad",path)
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.started = false
	g.menu.show_page(-3)
	g.menu.confirm()
	assert(g.unreadable and not g.started and g.menu.start.disabled and not g.SaveData.write(g))
	g.free()
	DirAccess.remove_absolute(path)
	print("RECOVERY PASS")
	quit()
