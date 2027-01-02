extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://refinery_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var r = g.refinery
	g.cash = 5000
	assert(not r.install(g))
	g.lodge.enter()
	g.cash = 0
	assert(not r.install(g))
	g.cash = 5000
	g.bag = [0,0,0,0,2]
	g.lodge.tracked = 0
	g.quality.add(0,2)
	g.player.global_position = r.art.units[0].global_position
	g.menu.workbench.open(g.menu,3)
	g.menu.options.get_child(2).pressed.emit()
	assert(r.installed==1 and g.cash==4850 and r.art.units[0].visible)
	assert(g.player.global_position.z<r.art.units[0].global_position.z-1.0)
	var raw = r.weigh(g,0)
	assert(raw.count==2 and raw.base==200 and not r.process(g,raw))
	for i in 3: assert(r.install(g))
	assert(g.cash==2000 and not r.install(g))
	g.held[0] = true
	assert(not r.process(g,raw))
	g.held.erase(0)
	assert(r.process(g,raw) and g.bag==[0,0,2] and g.quality.bag.is_empty())
	assert(not r.process(g,raw) and g.cash==1998)
	var crushed = r.batch
	var gentle = r.process_quote(crushed)
	var precise = r.process_quote(crushed,true)
	assert(gentle.metal>=precise.metal and gentle.mass>precise.mass)
	assert(r.price(g,gentle).purity<r.price(g,precise).purity)
	g.menu.refresh()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	r = g.refinery
	assert(r.batch==crushed and r.installed==4 and g.cash==1998)
	assert(g.lodge.inside and r.process(g,crushed,true))
	assert(r.process(g,r.batch) and r.batch.stage==3 and r.art.bar.visible)
	assert(not r.process(g,r.batch))
	var quote = r.price(g,r.batch)
	g.social.day += 1
	assert(not r.sell(g,quote))
	g.travel.debt = 50
	quote = r.price(g,r.batch)
	var before = g.cash
	g.lodge.leave()
	g.player.position.y = -4
	assert(not r.sell(g,quote))
	g.player.position.y = 0.5
	assert(r.sell(g,quote) and not r.sell(g,quote))
	assert(g.cash==before+quote.gross-50 and g.travel.debt==0 and r.batch.is_empty())
	g.lodge.enter()
	assert(r.process(g,r.weigh(g,2)))
	assert(r.process(g,r.batch) and not r.process(g,r.batch))
	assert(r.sell(g,r.price(g,r.batch)))
	g.free()
	DirAccess.remove_absolute(path)
	print("REFINERY PASS")
	quit()
