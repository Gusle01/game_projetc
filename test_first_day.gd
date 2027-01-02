extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://first_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	for tick in 12: await physics_frame
	var guide = g.guide
	assert(guide.learning() and guide.lesson()==0)
	guide.toggle()
	assert(not guide.learning() and guide.goal().is_empty())
	guide.toggle()
	var item = g.deposits.drop(3,g.player.position+Vector3(0,0.25,-0.8))
	for tick in 12: await physics_frame
	g.camera.look_at(item.position)
	for tick in 2: await physics_frame
	assert(guide.lesson()==1 and guide.goal().contains("F"))
	g.pickup()
	assert(g.bag==[3] and guide.lesson()==2 and guide.destination()==0)
	var card = g.hud.discovery
	assert(card.kind==3 and card.visible)
	var time = card.life
	g.home()
	g.menu.show_page(0)
	assert(g.menu.dialogue.speech.text.contains("자물쇠"))
	assert(g.menu.action.text.contains("225원") and not g.menu.info.text.contains("225원"))
	for tick in 10: await process_frame
	assert(card.life==time)
	g.menu.confirm()
	assert(guide.lesson()==3 and guide.destination()==1 and g.cash==225)
	assert(g.menu.dialogue.speech.text.contains("단비"))
	g.menu.dismiss()
	g.player.position=Vector3(-4,0.55,-7.5)
	g.menu.show_page(1)
	assert(g.menu.action.disabled)
	g.menu.steel()
	g.menu.dismiss()
	assert(g.steel and g.cash==5 and not guide.learning())
	g.discover(13)
	assert(card.kind==13)
	g.discover(2)
	assert(card.kind==13)
	card.tick(5)
	g.discover(13)
	assert(not card.visible)
	var s = g.sound
	var depths = [0,3,49,100,150,201,251,301,370,440,500]
	var layers = [0,1,2,3,4,5,6,5,6,7,7]
	for i in depths.size():
		s.next_call = 0
		s.ambience(0.1,depths[i],0.8)
		assert(s.region==layers[i])
		for beat in 32: s.next_beat()
		assert(is_equal_approx(s.clock.wait_time,s.TEMPO[layers[i]]))
		assert(s.clips[s.AMBIENT[s.region]].data.size()==s.RATE*2)
	s.set_mix(0,0)
	assert(s.players[60].volume_db==-80 and s.players.legend.volume_db==-80 and s.players.ripple.volume_db==-80)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(not g.guide.learning() and g.discovered.has(13))
	g.discover(13)
	assert(not g.hud.discovery.visible)
	g.free()
	DirAccess.remove_absolute(path)
	print("FIRST DAY PASS")
	quit()
