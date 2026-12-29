extends SceneTree

var path = "user://sites_%d.save" % Time.get_ticks_usec()
var g
var s

func _initialize():
	run.call_deferred()

func load_world():
	g = load("res://main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	s = g.sites

func stand(id,x,z):
	g.player.position = s.rooms[id].to_global(Vector3(x,0.04,z))
	g.player.velocity = Vector3.ZERO
	g.player.rotation.y = s.rooms[id].rotation.y

func use():
	var key = InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	g._input(key)

func run():
	load_world()
	var layout = s.sites.duplicate()
	var secret = s.code.duplicate()
	assert(layout.size()==3 and secret.size()==3)
	var cap = g.capacity
	stand(1,0,0.8)
	use()
	assert(g.menu.shop==g.menu.SITE and not g.menu.action.visible)
	g.menu.dismiss()
	stand(0,0,4)
	assert(s.hint().begins_with("↑"))
	g.guide.enabled = false
	assert(s.hint().is_empty())
	g.guide.enabled = true
	stand(0,0,0)
	g.dig(Vector3(layout[0]+Vector3i.DOWN))
	assert(g.notice.text.contains("입구") and g.terrain.solid(layout[0]+Vector3i.DOWN))
	stand(0,0,2)
	for tick in 12: await physics_frame
	assert(s.nearby()==s.DOOR and g.player.is_on_floor())
	use()
	for tick in 26: await physics_frame
	assert(s.done.has(s.DOOR))
	assert(not g.player.test_move(g.player.global_transform,-g.player.basis.z*1.8))
	stand(0,1,0)
	use()
	assert(not g.menu.action.visible)
	g.menu.dismiss()
	stand(0,-1,0)
	use()
	assert(s.done.has(s.DIARY) and g.menu.info.text.contains(s.clue()))
	g.menu.dismiss()
	stand(0,1,0)
	use()
	use()
	assert(g.menu.info.text.contains("잠겨") and not s.done.has(s.SAFE))
	var row = g.menu.options.get_child(0)
	for i in 3:
		for j in secret[(i+2)%3]: row.get_child(i).pressed.emit()
	use()
	assert(s.done.has(s.SAFE) and not s.art.safe_lid.visible)
	g.menu.dismiss()
	g.free()
	load_world()
	assert(s.sites==layout and s.code==secret and s.done.has(s.SAFE))
	assert(not s.art.safe_lid.visible and s.art.door==null)
	stand(1,0,0.8)
	use()
	use()
	assert(g.capacity==cap+2 and not g.menu.visible and s.nearby()<0)
	stand(2,0,0.8)
	use()
	var before = g.deposits.loose.size()
	g.menu.options.get_child(1).pressed.emit()
	assert(g.deposits.loose.size()==before+3 and g.bag.is_empty())
	g.free()
	load_world()
	assert(s.nearby()==-1 and s.done.has(s.CART) and s.done.has(s.VAULT))
	assert(g.deposits.loose.size()==before+3 and g.capacity==cap+2)
	for tick in 55: await physics_frame
	# Crossing 52m can independently grant a sealed relic.
	var count = g.bag.size()
	g.pickup()
	assert(g.bag.size()==count+1 and g.bag.back() in s.freight)
	g.free()
	# Simulate an older world with an excavated shaft through a candidate room.
	var data = FileAccess.open(path,FileAccess.READ).get_var()
	data.erase("sites")
	data.erase("layout")
	data.holes = {layout[0]:true}
	# Keep a restored hollow in the legacy cart band, independent of the seed.
	data.hollows.rooms = {0:[Vector3i(-4,-54,-2),5,3]}
	var out = FileAccess.open(path,FileAccess.WRITE)
	out.store_var(data)
	out.close()
	load_world()
	assert(s.sites.size()==3 and s.sites[0]!=layout[0] and g.terrain.holes.has(layout[0]))
	assert(not g.terrain.protected_cells.has(layout[0]))
	for cell in g.hollows.cells[0]:
		var offset = (cell-s.sites[2])
		assert(abs(offset.x)>2 or abs(offset.z)>2 or offset.y< -1 or offset.y>3)
	stand(2,0,0.8)
	var cash = g.cash
	use()
	g.menu.options.get_child(0).pressed.emit()
	s.claim()
	assert(g.cash==cash+480)
	g.free()
	# Every possible cabin footprint intersects one of these excavations.
	for x in [-4,4]:
		for z in [-2,2]:
			data.holes[Vector3i(x,-12,z)] = true
	out = FileAccess.open(path,FileAccess.WRITE)
	out.store_var(data)
	out.close()
	load_world()
	assert(not s.sites.has(0) and not s.sites.has(1) and s.sites.has(2))
	g.menu.show_page(-5)
	assert(s.objective().is_empty())
	g.free()
	DirAccess.remove_absolute(path)
	print("SITES PASS")
	quit()
