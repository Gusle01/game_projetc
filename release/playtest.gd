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
		printerr("Spawn check failed: started=",game.started," menu=",game.menu.visible,
			" grounded=",game.player.is_on_floor()," position=",game.player.position,
			" velocity=",game.player.velocity," seed=",game.deposits.world_seed)
		quit(2)
		return
	game.camera.rotation.x = -1.55
	game.set_physics_process(false)
	game.cooldown = 0
	game.strike.advance(game,0.016,true)
	if game.strike.duration<0.4 or game.strike.duration>0.55:
		quit(8)
		return
	for i in ceili(game.strike.duration/0.016)+1: game.strike.advance(game,0.016,false)
	if game.terrain.solid(Vector3i(0,0,4)):
		quit(3)
		return
	game.menu.show_page(-4)
	var settings = game.menu.settings
	settings.select_quality(0)
	for i in 5: await process_frame
	if game.village.sun.shadow_enabled or not is_equal_approx(root.scaling_3d_scale,0.7):
		quit(4)
		return
	settings.select_quality(2)
	game.bag = [0,0,53]
	game.menu.show_page(-1)
	game.menu.sort_inventory(1)
	if game.menu.inventory[0].kind!=53:
		quit(5)
		return
	game.held[53] = true
	game.menu.filter_sale()
	if game.menu.inventory[0].kind!=0 or game.menu.inventory[1].visible:
		quit(7)
		return
	game.menu.show_page(game.menu.CAREER)
	if game.menu.options.get_child_count()<3:
		quit(6)
		return
	# Exercise the packaged water and sieve shaders in a rendered viewport.
	game.menu.show_page(0)
	var panel = game.menu.assay_panel
	panel.open(game.menu)
	game.tool.reduced = true
	panel.set_manual(game.menu,true)
	var bench = panel.bench
	for i in 3: bench.advance()
	if bench.stage!=3 or bench.offer.is_empty():
		quit(9)
		return
	bench.view.quiet = false
	bench.sift()
	bench.view.sift_pose(0.48)
	for frame in 4: await process_frame
	if not bench.busy and not bench.lot.sifted:
		quit(10)
		return
	if game.bag!=[0,0,53]:
		quit(11)
		return
	print("PACKAGED PLAY PASS")
	game.menu.exit_game()
