extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	game.save_path = ""
	root.add_child(game)
	game.started = false
	game.menu.show_page(-3)
	var title = game.menu.title_scene
	assert(title.visible and not game.menu.center.visible)
	title.get_child(1).pressed.emit()
	assert(game.menu.shop==-4 and not title.visible)
	game.menu.dismiss()
	assert(title.visible)
	game.menu.start.pressed.emit()
	assert(game.started and not game.menu.visible and game.hud.visible)

	var h = game.lodge
	for i in 3: game.discovered[i] = true
	h.befriend()
	assert(h.pet.visible and h.pose=="idle")
	game.player.velocity = Vector3.RIGHT
	h.place_pet(0.05)
	assert(h.pose=="walk" and h.feet[0].position.z*h.feet[1].position.z<0)
	game.player.velocity = Vector3.ZERO
	game.dig(Vector3(0,0,4))
	h.place_pet(0.05)
	assert(h.pose=="dig" and h.body.rotation.x>0)
	h.place_pet(0.6)
	assert(h.pose=="idle" and h.body.rotation.x==0)
	game.cash = 100000
	for i in 5:
		var roof = game.village.crowns[i]
		var y = roof.position.y
		h.expand(i)
		assert(is_equal_approx(roof.position.y,y+1.3))

	var d = preload("res://deposits.gd").new()
	game.add_child(d)
	var cells = [Vector3i.ZERO,Vector3i.RIGHT,Vector3i.RIGHT*2]
	for cell in cells: d.ores[cell] = [2,5,13][cell.x]
	d.reveal(cells)
	assert(d.loose[cells[0]].get_child(1).mesh is ArrayMesh)
	var cluster = d.loose[cells[0]].model
	assert(cluster.get_child_count()==3)
	assert(cluster.get_child(0).material_override==cluster.material_override)
	assert(cluster.get_child(1).material_override==cluster.material_override)
	assert(cluster.get_child(2).material_override==d.host_material)
	d.illuminate(Vector3.ZERO)
	assert(d.pool.size()==2 and d.pool[1].position==Vector3.RIGHT)
	d.take(cells[0])
	d.illuminate(Vector3.ZERO)
	assert(d.pool[0].position==Vector3.RIGHT)
	d.illuminate(Vector3.UP*20)
	assert(not d.pool[0].visible and not d.pool[1].visible)
	print("VISUAL PASS")
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
