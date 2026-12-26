extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://career_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var c = g.career
	var m = g.menu
	var events = []
	c.achievement_unlocked.connect(func(id): events.append(id))
	m.show_page(m.CAREER)
	var stock = g.travel.stock
	c.claim(g,-1)
	assert(not c.first)
	g.guide.sold = true
	g.steel = true
	g.progress.record = 10
	g.player.position.y = -9.5
	c.claim(g,-1)
	assert(not c.first)
	g.player.position.y = 0.5
	c.claim(g,-1)
	c.claim(g,-1)
	assert(c.first and g.travel.stock==stock+1 and events==["FIRST_TRADE","FIRST_SHIFT"])
	c.collect(0,Vector3i(0,-190,0))
	assert(c.samples==0)
	g.progress.record = 500
	assert(not c.land(g))
	c.ended = true
	assert(c.ended)
	c.collect(0,Vector3i(0,-49,0))
	c.collect(1,Vector3i(0,-100,0))
	assert(c.samples==0)
	var cash = g.cash
	for i in 3:
		for j in 6: c.collect(0,Vector3i(j,-c.depth(),0))
		assert(c.samples==3+i)
		g.player.position.y = -10
		c.claim(g,i)
		assert(c.shifts==i)
		g.player.position.y = 0.5
		c.claim(g,i)
		c.claim(g,i)
		assert(c.shifts==i+1 and c.samples==0)
	assert(g.cash==cash+2850 and c.depth()==50 and events.count("SURVEY")==1)
	g.tool.reduced = true
	m.show_page(m.ENDING)
	assert(not m.options.get_child(0).is_processing())
	m.show_page(m.ACHIEVEMENTS)
	m.dismiss()
	g.deposits.drop(0,g.player.position)
	g.pickup()
	assert(g.bag.has(0) and c.samples==0)
	g.deposits.release(Vector3i(0,-60,4),8,g.deposits.model(8),g.player.position)
	c.start_survey(g)
	g.pickup()
	assert(g.bag.has(8) and c.samples==0)
	g.deposits.release(Vector3i(0,-64,4),9,g.deposits.model(9),g.player.position)
	g.pickup()
	assert(g.bag.has(9) and c.samples==1)
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.career.samples==1 and g.career.shifts==3 and g.career.ended and g.career.first)
	assert(g.career.unlocked.has("SURVEY") and g.career.remaining==0)
	# RC3 used the same save format without a career entry.
	var legacy = g.SaveData.read_slot(path)
	legacy.erase("career")
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.resumed and not g.from_backup and g.career.ended)
	assert(g.career.unlocked.has("DEPTH_500") and not g.career.unlocked.has("SURVEY"))
	assert(not g.menu.visible and g.career.remaining==0)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("CAREER PASS")
	quit()
