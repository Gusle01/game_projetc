extends SceneTree

# 30 minutes at --fixed-fps 60. Alternate stable scenes after warm-up.
func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	seed(193092)
	root.add_child(g)
	g.set_process_input(false)
	g.bag = [0,0,1,2,5,8,9,10,11,13,29]
	g.held[2] = true
	var before = 0
	var high = 0
	var nodes = 0
	var orphans = 0
	var tick = Time.get_ticks_msec()
	for cycle in 31:
		for location in [g.SPAWN,g.expedition.chests[0].global_position+Vector3.BACK*1.7]:
			g.player.position = location
			g.player.velocity = Vector3.ZERO
			for frame in 1800:
				if frame%300==0:
					g.menu.show_page(-1 if frame%600==0 else 0)
					g.menu.filter_sale()
					g.menu.sort_inventory((frame/300)%4)
					g.menu.dismiss()
				if frame%60==0: g.sound.impact(1,-30,false,1,0,frame%120==0)
				await physics_frame
		var mem = OS.get_static_memory_usage()
		var count = get_node_count()
		var lost = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		if cycle==0:
			before = mem
			nodes = count
			orphans = lost
		high = maxi(high,mem)
		if cycle%5==0: print("minute ",cycle," bytes ",mem," nodes ",count," orphan ",lost," elapsed ms ",Time.get_ticks_msec()-tick)
		assert(not paused and not g.menu.visible and count<=nodes+100 and lost<=orphans+4)
	assert(high-before<32*1024*1024)
	print("SOAK PASS")
	g.free()
	quit()
