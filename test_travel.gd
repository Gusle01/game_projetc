extends SceneTree

func _initialize():
	run.call_deferred()

func press(game,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._input(key)

func hold(code,down):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func run():
	var path = "user://travel_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var t = g.travel
	var m = g.menu
	var k = g.keys
	assert(t.stock==0 and t.stones==0)
	m.show_page(-4)
	k.open(m)
	k.select(KEY_E)
	press(g,KEY_F)
	assert(k.conflict==KEY_F and k.custom.is_empty())
	press(g,KEY_ENTER)
	assert(k.action(KEY_E)==KEY_F and k.text("E 대화 · F로 줍기")=="F 대화 · E로 줍기")
	k.select(KEY_Z)
	press(g,KEY_ESCAPE)
	assert(not k.waiting and k.key(KEY_Z)=="Z")
	k.select(KEY_Z)
	press(g,KEY_O)
	assert(k.conflict==KEY_O)
	press(g,KEY_ENTER)
	assert(k.action(KEY_Z)==KEY_O and k.action(KEY_O)==KEY_Z)
	k.select(KEY_W)
	press(g,KEY_UP)
	k.select(KEY_B)
	k.capture(-MOUSE_BUTTON_MIDDLE)
	press(g,KEY_ESCAPE)
	press(g,KEY_ESCAPE)
	assert(not m.visible)
	g.bread = 1
	g.stamina = 20
	var button = InputEventMouseButton.new()
	button.pressed = true
	button.button_index = MOUSE_BUTTON_MIDDLE
	g._input(button)
	assert(g.bread==0 and g.stamina==80)
	g.cash = 920
	m.show_page(1)
	t.buy(true)
	t.buy(true)
	t.buy(false,3)
	t.buy(false)
	assert(t.stock==4 and t.stones==2 and g.cash==0)
	m.dismiss()
	for y in range(0,-14,-2): g.terrain.excavate(Vector3(0,y,4),1.7)
	g.player.position = Vector3(0,-12,4)
	for f in 40: await physics_frame
	press(g,KEY_Z)
	assert(t.climbing<0)
	press(g,KEY_O)
	assert(t.climbing==0 and t.stock==3)
	hold(KEY_UP,true)
	for f in 150: await physics_frame
	assert(g.player.position.y> -7 and g.player.position.y< -3)
	press(g,KEY_O)
	assert(t.climbing==1 and t.stock==2)
	for f in 130: await physics_frame
	hold(KEY_UP,false)
	assert(g.player.position.y>=0 and t.climbing<0)
	# Keep random milestone gifts out of the repair ledger.
	for event in g.progress.DEPTHS.size(): g.progress.events[event] = "완료"
	# The 400m stop shares space with the cavern whose first visit can pay 150.
	for room in g.expedition.FLOORS.size(): g.expedition.visited[room] = 0
	g.cash = 2500
	for i in t.ROUTE:
		var pos = Vector3(0,3-t.DEPTHS[i],4)
		# A random cavern can replace the intended station floor with open air.
		if not g.terrain.solid(Vector3i(pos)+Vector3i.DOWN*3):
			pos = Vector3(5,pos.y,-6)
		g.terrain.excavate(pos,2.7)
		g.player.position = pos
		g.player.velocity = Vector3.ZERO
		for f in 55: await physics_frame
		assert(t.station()==i and g.player.is_on_floor())
		press(g,KEY_V)
		assert(m.shop==m.TRAVEL)
		t.tier = 0
		t.install_stop(i)
		assert(not t.stations.has(i))
		t.tier = 4
		t.install_stop(i)
		assert(t.stations.has(i))
		t.install_stop(i)
		m.dismiss()
	assert(g.cash==2500 and g.bag.is_empty())
	for id in [1,4,0,5,3,2]:
		t.open()
		t.ride(id)
		assert(g.player.position==t.stations[id] and t.docked and t.station()==id)
	t.open()
	t.ride(-1)
	assert(g.player.position.y>0)
	if m.visible: m.dismiss()
	g.player.position = g.shops[4]+Vector3.BACK*2
	t.open()
	t.ride(1)
	assert(g.player.position==t.stations[1])
	assert(not t.charge(2.1,true,false) and g.player.position.y<0)
	assert(not t.charge(3,true,true) and g.recall==0 and t.stones==2)
	t.charge(0,false,false)
	assert(t.charge(5,true,false) and t.stones==1)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	t = g.travel
	assert(t.stones==1 and t.stock==2 and t.stations.size()==7 and t.ladders.size()==2)
	assert(g.keys.key(KEY_Z)=="O" and g.keys.action(-MOUSE_BUTTON_MIDDLE)==KEY_B)
	g.player.position = Vector3(0,-12,4)
	t.stones = 0
	assert(not t.charge(6,true,false) and g.player.position.y<0)
	g.bag = [2]
	t.open()
	t.request()
	assert(g.cash==2500 and g.player.position.y<0)
	t.request()
	assert(g.cash==2000 and g.bag==[2] and g.player.position.y>=0)
	g.keys.open(g.menu)
	g.keys.defaults()
	assert(g.keys.custom.is_empty() and g.keys.action(KEY_Z)==KEY_Z)
	g.free()
	DirAccess.remove_absolute(path)
	print("TRAVEL PASS")
	quit()
