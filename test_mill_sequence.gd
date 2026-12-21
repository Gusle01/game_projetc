extends SceneTree

func _initialize(): run.call_deferred()

func choose(m,name):
	for button in m.options.get_children():
		if button is Button and button.text.begins_with(name):
			assert(not button.disabled)
			button.pressed.emit()
			return
	assert(false)

func run():
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	var path = "user://mill_sequence_%d.save"%Time.get_ticks_usec()
	g.save_path = path
	root.add_child(g)
	g.lodge.enter()
	g.atmosphere.update(0)
	g.bag = [0,0,0,0,2]
	g.cash = 5000
	g.tool.reduced = false
	var r = g.refinery
	var m = g.menu
	var art = r.art
	var seq = art.showpiece
	for i in 4:
		assert(not art.units[i].visible)
		assert(r.install(g) and art.units[i].visible)
	m.workbench.open(m,3)
	var lot = r.weigh(g,0)
	var money = g.cash
	m.workbench.refinery_panel.process(g,{},false)
	assert(g.cash==money and seq.stage==-1)
	choose(m,"파쇄")
	assert(seq.stage==0 and not m.center.visible and not m.shade.visible)
	assert(seq.camera.current and paused and r.batch==r.process_quote(lot))
	assert(g.cash==money-r.batch.spent)
	seq.pose(1.69)
	assert(art.gears[0].rotation.z!=0 and seq.pieces[3].visible)
	var key = InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	g._input(key)
	assert(g.camera.current and m.visible and m.center.visible and paused)
	assert(art.tray.visible and seq.stage==-1 and seq.pieces.is_empty() and seq.spray.is_empty())
	var crushed = r.batch
	choose(m,"정밀 세척")
	assert(seq.stage==1 and seq.precise and r.batch==r.process_quote(crushed,true))
	seq.pose(1.0)
	assert(art.streams[0].visible and art.streams[1].visible)
	seq.skip.pressed.emit()
	assert(art.tray.visible and not art.streams[0].visible and not art.streams[1].visible)
	choose(m,"제련")
	var saved = r.batch.duplicate()
	assert(seq.stage==2 and r.batch.stage==3)
	seq.pose(2.4)
	assert(art.pour.visible and art.casting.visible)
	seq._process(5)
	assert(not art.pour.visible and not art.casting.visible and art.bar.visible and not art.tray.visible)
	assert(not seq.is_processing() and g.camera.current and m.center.visible)
	assert(g.cash==money-saved.spent and g.bag==[2])
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	r = g.refinery
	assert(r.batch==saved and r.art.showpiece.stage==-1 and g.camera.current)
	assert(r.art.bar.visible and g.cash==money-saved.spent)
	assert(r.sell(g,r.price(g,saved)))
	g.tool.reduced = true
	g.menu.workbench.open(g.menu,3)
	choose(g.menu,"파쇄")
	choose(g.menu,"일반 세척")
	assert(r.batch.stage==2 and not r.art.showpiece.visible and g.camera.current)
	g.free()
	DirAccess.remove_absolute(path)
	for i in 8: await process_frame
	print("MILL SEQUENCE PASS")
	quit()
