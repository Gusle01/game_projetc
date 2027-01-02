extends SceneTree

func _initialize():
	run.call_deferred()

func key(g,code):
	var event = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	g._input(event)

func approach(g,i):
	g.player.position = g.expedition.chests[i].global_position+Vector3(0,-0.55,1.5)
	key(g,KEY_E)

func run():
	var path = "user://chambers_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	for tick in 12: await physics_frame
	var view = g.camera.rotation
	g.deposits.ores[Vector3i(0,0,4)] = 34
	g.drill = true
	g.equip(2)
	g.dig(Vector3(0,0,4))
	assert(g.guide.hit_ore and g.guide.impact>0 and g.camera.rotation==view)
	for tick in 15: await physics_frame
	g.dig(Vector3(0,-g.terrain.LIMIT-10,0))
	assert(g.guide.impact==0)
	g.sound.muted = true
	approach(g,5)
	assert(g.menu.visible and g.menu.shop==g.menu.DEEP)
	var deep = g.expedition.deep
	var sequence = deep.sequence.duplicate()
	key(g,KEY_1+sequence[0])
	assert(deep.step==0)
	key(g,KEY_ESCAPE)
	approach(g,5)
	key(g,KEY_R)
	for tick in 225: await process_frame
	key(g,KEY_1+sequence[0])
	assert(deep.step==1)
	key(g,KEY_1+(sequence[1]+1)%3)
	assert(deep.step==0 and deep.solved.is_empty())
	while g.bag.size()<g.capacity: g.bag.append(0)
	for n in sequence: key(g,KEY_1+n)
	assert(not g.menu.visible and deep.solved.has(5))
	key(g,KEY_E)
	assert(not g.expedition.opened.has(5))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	deep = g.expedition.deep
	assert(deep.solved.has(5) and deep.sequence==sequence)
	g.bag.clear()
	approach(g,5)
	key(g,KEY_E)
	assert(g.bag==[39])
	approach(g,6)
	assert(g.menu.visible and deep.pressure==3)
	key(g,KEY_2)
	assert(deep.pressure==3)
	key(g,KEY_1)
	assert(deep.pressure==10)
	key(g,KEY_R)
	assert(deep.pressure==3)
	for code in [KEY_1,KEY_1,KEY_1,KEY_2]: key(g,code)
	assert(deep.solved.has(6) and not g.menu.visible)
	key(g,KEY_E)
	key(g,KEY_E)
	assert(g.bag==[39,40])
	g.progress.record = 300
	assert(g.menu.journey.challenges()[6][2]==3)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.expedition.deep.solved.size()==2 and g.bag==[39,40])
	assert(g.expedition.opened.size()==2)
	g.free()
	DirAccess.remove_absolute(path)
	print("DEEP PASS")
	quit()
