extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	for tick in 12: await physics_frame
	var m = g.menu
	var speech = m.dialogue
	for i in 5:
		m.show_page(i)
		assert(speech.visible and speech.speaker.text==m.PEOPLE[i])
		assert(m.title.text==g.SHOPS[i] and speech.more.visible)
		var initial = speech.speech.text
		var info = m.info.text
		speech.more.pressed.emit()
		assert(initial!=speech.speech.text and m.info.text==info)
		speech.more.pressed.emit()
		assert(initial==speech.speech.text)
		m.dismiss()
	var spawn = g.player.position
	g.player.position = g.guide.actors[0].position+Vector3.BACK*1.5
	m.show_page(-8)
	assert(speech.speaker.text==g.guide.NAMES[0] and not speech.more.visible)
	assert(not g.guide.nameplates[0].visible and m.options.get_child_count()==0)
	g.discovered[26]=true
	m.refresh()
	assert(m.options.get_child_count()==2)
	m.options.get_child(0).pressed.emit()
	assert(m.title.text=="의뢰 완료" and m.options.get_child_count()==0)
	m.dismiss()
	assert(g.guide.nameplates[0].visible)
	m.show_page(-1)
	assert(not speech.visible)
	m.dismiss()

	g.player.position = spawn
	var d = g.deposits
	var near = d.drop(0,spawn+Vector3(0.53,0.22,-0.28))
	var aimed = d.drop(5,spawn+Vector3(0,0.22,-1.25))
	for tick in 30: await physics_frame
	assert(g.pickup_target==null and g.nearest_item()==near.pickup_key)
	g.camera.look_at(aimed.global_position)
	for tick in 2: await physics_frame
	assert(g.pickup_target==aimed.pickup_key and g.pickup_in_reach)
	assert(g.hint.text.is_empty())
	var f = InputEventKey.new()
	f.keycode = KEY_F
	f.pressed = true
	g._input(f)
	assert(g.bag==[5] and d.loose.has(near.pickup_key))
	var far = d.drop(2,spawn+Vector3(0,0.22,-2.15))
	for tick in 15: await physics_frame
	g.camera.look_at(far.global_position)
	for tick in 2: await physics_frame
	assert(g.pickup_target==far.pickup_key and not g.pickup_in_reach)
	g._input(f)
	assert(g.bag==[5])
	g.lodge.made[2]=true
	g.capacity = 1
	g._input(f)
	assert(g.pickup_in_reach and g.bag==[5])
	g.capacity = 10
	g._input(f)
	assert(g.bag==[5,2])
	g.camera.look_at(near.global_position)
	g.box(g,g.camera.global_position.lerp(near.global_position,0.5),Vector3(1.2,0.1,1.2),"555555",true)
	for tick in 3: await physics_frame
	assert(g.pickup_target==null)
	# A ray above the thin face of a coin should hit the crystal behind it.
	g.player.position = Vector3(4,0.5,4)
	g.camera.rotation = Vector3.ZERO
	var eye = g.camera.global_position
	var coin = d.drop(1,eye+Vector3(0,-0.11,-0.55))
	coin.freeze = true
	coin.rotation = coin.get_child(1).basis.inverse().get_euler()
	var shard = d.drop(2,eye+Vector3.FORWARD*1.1)
	shard.freeze = true
	for tick in 4: await physics_frame
	assert(g.pickup_target==shard.pickup_key)
	g.camera.look_at(coin.global_position)
	for tick in 3: await physics_frame
	assert(g.pickup_target==coin.pickup_key)
	g.free()
	print("INTERACTION PASS")
	quit()
