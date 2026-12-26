extends SceneTree

# External test script only. Exercise the exported resources without touching real mine slots.
func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var game = scene.instantiate()
	game.save_path = ""
	root.add_child(game)
	game.started = false
	game.menu.show_page(-3)
	for i in 8: await process_frame
	if not game.menu.start.is_visible_in_tree():
		quit(1)
		return
	game.menu.confirm()
	for i in 32: await physics_frame
	if not game.started or game.menu.visible or not game.player.is_on_floor():
		quit(2)
		return
	game.camera.rotation.x = -1.55
	game.set_physics_process(false)
	game.cooldown = 0
	game.strike.advance(game,0.016,true)
	for i in 18: game.strike.advance(game,0.016,false)
	if game.terrain.solid(Vector3i(0,0,4)):
		quit(3)
		return
	print("PACKAGED PLAY PASS")
	game.menu.exit_game()
