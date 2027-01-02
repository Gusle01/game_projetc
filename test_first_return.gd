extends SceneTree

func _initialize(): run.call_deferred()

func press(g,key):
	var e = InputEventKey.new()
	e.keycode = key
	e.pressed = true
	g._input(e)

func hold(key,down):
	var e = InputEventKey.new()
	e.keycode = key
	e.pressed = down
	Input.parse_input_event(e)

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.started = false
	g.menu.show_page(-3)
	g.menu.confirm()
	var guide = g.guide
	var t = g.travel
	for i in 20: await physics_frame
	assert(guide.teach_craft() and guide.route_step()==0)
	g.keys.custom = {KEY_V:KEY_F9,KEY_Z:KEY_F10,KEY_W:KEY_UP}
	for lang in ["en","ja","ko"]:
		guide.Loc.select(lang)
		var tip = g.keys.text(guide.route_note(0))
		assert(tip.contains("F9") and tip.contains("5") and not tip.contains("V "))
		assert(not guide.Loc.t("귀환").is_empty())
		if lang!="ko": assert(not tip.contains("사다리") and guide.Loc.t("귀환")!="귀환")
	g.building.wood = 0
	assert(not guide.teach_craft() and guide.route_note(0).contains("계단"))
	g.building.wood = 5
	# Dig a short shaft while keeping the normal gravity, menu and climb controls.
	for y in range(0,-5,-1): g.terrain.excavate(Vector3(0,y,4),1.35)
	g.player.position = Vector3(0,-3.6,4)
	for i in 40: await physics_frame
	var ingot = g.deposits.drop(3,g.player.position+Vector3(0,0.87,-0.6))
	ingot.freeze = true
	for i in 12: await physics_frame
	g.camera.look_at(ingot.position)
	for i in 3: await physics_frame
	assert(guide.route_step()==1)
	press(g,KEY_F)
	assert(guide.route_step()==2 and guide.destination()==-1)
	assert(guide.goal().contains("사다리 제작"))
	press(g,KEY_F9)
	assert(g.menu.shop==g.menu.TRAVEL and t.page==0 and g.menu.info.text.contains("8m"))
	var button = g.menu.options.get_child(3).get_child(0)
	button.pressed.emit()
	assert(g.building.wood==0 and t.stock==1 and g.menu.info.text.contains("↑"))
	press(g,KEY_ESCAPE)
	assert(guide.goal().contains("설치"))
	press(g,KEY_F10)
	assert(guide.on_ladder() and t.stock==0 and guide.route_note(2).contains("지상"))
	assert(g.keys.text(guide.goal()).contains("↑"))
	hold(KEY_UP,true)
	for i in 120: await physics_frame
	hold(KEY_UP,false)
	assert(g.player.position.y>=0 and guide.route_step()==3 and guide.destination()==0)
	g.player.position=Vector3(-8,0.56,-7.5)
	g.menu.show_page(0)
	g.menu.confirm()
	assert(g.cash==225 and guide.route_step()==4 and guide.destination()==1)
	g.menu.dismiss()
	g.player.position=Vector3(-4,0.56,-7.5)
	g.menu.show_page(1)
	g.menu.shortcut()
	assert(g.steel and not guide.learning() and g.cash==5)
	assert(g.notice.text.contains("첫 장비 완료"))
	g.free()
	print("FIRST RETURN PASS")
	quit()
