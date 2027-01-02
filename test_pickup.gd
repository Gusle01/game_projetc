extends SceneTree

func _initialize():
	run.call_deferred()

func press(game,code,echo=false):
	var key = InputEventKey.new()
	key.pressed = true
	key.echo = echo
	key.keycode = code
	game._input(key)

func lowest_point(drop):
	var shape = drop.get_child(0).shape
	var bottom = INF
	if shape is SphereShape3D:
		bottom = drop.position.y-shape.radius
	else:
		for vertex in shape.points: bottom = minf(bottom,(drop.transform*vertex).y)
	return bottom

func run():
	var scene = load("res://main.tscn")
	var path = "user://pickup_%d_%d.save" % [OS.get_process_id(),Time.get_ticks_usec()]
	assert(not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"))
	var game = scene.instantiate()
	game.save_path = path
	root.add_child(game)
	for tick in 15: await physics_frame
	var d = game.deposits
	var cell = Vector3i(0,0,4)
	game.dig(Vector3(cell))
	var item = d.loose[cell]
	var kind = item.kind
	assert(d.visible_ores.has(cell+Vector3i.DOWN*2))
	for tick in 9: await physics_frame
	assert(item.linear_velocity.y < -1 and item.position.y < -0.05)
	for tick in 100: await physics_frame
	# A second randomly spawned nugget may still be rolling against the
	# first after 100 ticks. Require sustained rest with a bounded timeout.
	var stable = 0
	for tick in 120:
		await physics_frame
		stable = stable+1 if item.linear_velocity.length()<0.1 else 0
		if stable>=6: break
	assert(stable>=6)
	var rest = item.position
	print("First landing ",rest)
	# A wide specimen can bridge the sloped rim on top of a second ore.
	# Require an actual hull point below the first layer and a stable centre.
	assert(rest.y > -1.6 and rest.y<0.0 and lowest_point(item)< -0.5 and item.linear_velocity.length()<0.1)
	assert(game.bag.is_empty() and game.pickup_target==null)
	game.dig(Vector3(0,-2,4))
	for tick in 110: await physics_frame
	print("Second landing ",item.position)
	assert(item.position.y < rest.y-0.4 and item.position.y > -3.7)
	assert(game.bag.is_empty() and d.loose.size()>=3)
	var target = game.nearest_item()
	var old_pos = d.loose[target].position
	game.bread = 1
	game.stamina = 20
	press(game,KEY_F,true)
	assert(game.bag.is_empty() and game.bread==1)
	game.capacity = 0
	press(game,KEY_F)
	assert(d.loose.has(target) and game.bag.is_empty())
	game.capacity = 10
	game.SaveData.write(game)
	game.free()
	game = scene.instantiate()
	game.save_path = path
	root.add_child(game)
	d = game.deposits
	assert(d.loose[target].position.is_equal_approx(old_pos))
	assert(d.loose[cell].kind==kind)
	for tick in 10: await physics_frame
	target = game.nearest_item()
	kind = d.loose[target].kind
	press(game,KEY_F)
	assert(game.bag==[kind] and game.discovered.has(kind) and game.bread==1)
	assert(d.collected.has(target) and not d.loose.has(target))
	press(game,KEY_B)
	assert(game.bread==0 and game.stamina>70)
	game.home()
	press(game,KEY_F)
	assert(game.bag==[kind])
	game.menu.show_page(-1)
	game.menu.discard_one()
	game.menu.dismiss()
	assert(game.bag.is_empty())
	for tick in 100: await physics_frame
	var key = game.nearest_item()
	assert(key is int and game.bag.is_empty())
	# A graded crystal can rest on its tip or on the host rock.
	# Check the actual contact height, including the rotated convex hull.
	var drop = d.loose[key]
	var bottom = lowest_point(drop)
	assert(absf(bottom-0.5)<0.05,"kind=%d bottom=%f center=%s"%[drop.kind,bottom,drop.position])
	game.SaveData.write(game)
	game.free()
	game = scene.instantiate()
	game.save_path = path
	root.add_child(game)
	assert(not game.deposits.loose.has(target))
	assert(game.deposits.loose.has(key))
	for tick in 10: await physics_frame
	press(game,KEY_F)
	assert(game.bag==[kind] and not game.deposits.loose.has(key))
	# Reach bonuses still require F, and do not allow reaching through solid walls.
	var pos = game.player.position+Vector3.UP*0.6
	game.deposits.drop(1,pos+Vector3.RIGHT*2.1)
	assert(game.nearest_item()==null)
	game.lodge.made[2] = true
	assert(game.nearest_item()!=null)
	game.box(game,pos+Vector3.RIGHT,Vector3(0.2,2,2),"333333",true)
	for tick in 8: await physics_frame
	assert(game.nearest_item()==null)
	game.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	await long_fall()
	print("PICKUP PASS")
	quit()

func long_fall():
	var t = load("res://terrain.gd").new()
	root.add_child(t)
	for y in range(0,-201,-1):
		for x in range(-1,2):
			for z in range(-1,2):
				t.holes[Vector3i(x,y,z)] = true
	t.rebuild()
	var d = load("res://deposits.gd").new()
	root.add_child(d)
	var b = d.drop(3,Vector3.ZERO)
	for tick in 470: await physics_frame
	assert(abs(b.position.y+200.31)<0.06 and b.linear_velocity.length()<0.1)
	d.free()
	t.free()
