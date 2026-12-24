extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	game.save_path = ""
	root.add_child(game)
	var m = game.menu
	m.show_page(-2)
	var j = m.journey
	assert(j.visible and not j.badges and j.earned()==0)
	assert(j.room_status(1)=="미탐사")
	game.expedition.visited[1]=0
	assert(j.room_status(1).contains("상자"))
	game.expedition.opened[1]=true
	assert(j.room_status(1).contains("열쇠"))
	game.discovered[6]=true
	assert(j.room_status(1).contains("시계"))
	game.solved=true
	assert(j.room_status(1).contains("완료"))
	var nav = m.options.get_child(0)
	nav.get_child(0).pressed.emit()
	assert(m.page==8 and m.rows[5].visible and m.rows[5].detail==game.Catalog.hint(53))
	m.options.get_child(0).get_child(2).pressed.emit()
	assert(m.page==0)
	j.toggle.pressed.emit()
	assert(j.badges)
	game.guide.sold = true
	game.progress.record = 200
	for k in 5: game.expedition.opened[k]=true
	for k in 3:
		game.guide.completed[k]="보상"
		game.lodge.made[k]=true
	for k in game.LOOT.size(): game.discovered[k]=true
	assert(j.earned()==6)
	m.show_page(-7)
	assert(j.visible)
	m.show_page(-1)
	assert(not j.visible and m.plan.visible)
	game.free()
	print("JOURNEY PASS")
	quit()
