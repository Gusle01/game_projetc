extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var path = "user://clock_test_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var game = scene.instantiate()
	game.save_path = path
	root.add_child(game)
	game.started = false
	game.menu.show_page(-3)
	game.menu.confirm()
	assert(game.started and not game.menu.visible)
	game.menu.show_page(-4)
	game.menu.settings.sliders.fov[0].value = 85
	game.menu.settings.sliders.sensitivity[0].value = 1.25
	game.menu.settings.switches.mute.button_pressed = true
	game.menu.dismiss()
	game.cash = 220
	game.menu.show_page(1)
	game.menu.steel()
	assert(game.steel and game.equipped==1 and game.cash==0)
	game.menu.dismiss()
	game.equip(3)
	assert(game.equipped==1)
	for i in [1,0]:
		game.player.position = game.expedition.chests[i].global_position+Vector3.BACK
		game.expedition.unlock()
		if i==1:
			game.expedition.solve(3,0)
			assert(not game.solved)
	game.home()
	game.trade(0)
	assert(game.bag.is_empty())
	game.player.position = game.expedition.chests[1].global_position+Vector3.BACK
	game.menu.show_page(-6)
	game.menu.confirm()
	assert(not game.solved)
	for i in 3: game.menu.change("hour")
	for i in 2: game.menu.change("minute")
	game.menu.confirm()
	assert(game.solved)
	game.menu.dismiss()
	game.home()
	game.player.position = game.shops[3]+Vector3.BACK*2
	game.menu.show_page(3)
	game.menu.claim_reward()
	assert(game.rewarded and game.equipped==3)
	game.free()
	var loaded = scene.instantiate()
	loaded.save_path = path
	root.add_child(loaded)
	assert(loaded.solved and loaded.rewarded and loaded.equipped==3 and loaded.steel)
	assert(loaded.sound.muted and loaded.camera.fov==85 and loaded.sensitivity==1.25)
	loaded.equip(1)
	loaded.claim()
	assert(loaded.equipped==1)
	loaded.free()
	DirAccess.remove_absolute(path)
	print("CLOCK PASS")
	quit()
