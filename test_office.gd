extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://office_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var o = g.office
	var m = g.menu
	g.bag = [0,0,0]
	assert(g.total()==150 and o.level==0)
	g.cash = 10000
	g.town.open()
	m.options.get_child(0).get_child(2).pressed.emit()
	assert(m.shop==m.OFFICE)
	o.invest()
	assert(o.level==1 and g.cash==8500 and o.report.expense==1500)
	assert(g.total()==roundi(150*g.quality.rates[0]/100.0))
	assert(g.quality.cargo_value([0,0,0])==g.total())
	assert(g.assay.quote(g,0,0).cash==g.total())
	var language = g.Loc.language
	for code in ["en","ja","ko"]:
		g.Loc.select(code)
		for i in 4:
			o.open(i)
			for j in 3: await process_frame
			assert(m.card.size.y<=720 and m.card.size.x<=1280)
			assert(m.title.text.contains(g.Loc.t("광산 사무실")))
	g.Loc.select(language)
	o.open(2)
	o.accept(0)
	assert(g.reserved(0)==3 and g.total()==0)
	var terms = o.active.duplicate()
	g.quality.add(0,2)
	var expected = o.payout(terms)
	g.social.next_day()
	assert(o.active==terms and o.payout(terms)==expected and o.history[0].expense==1500)
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	o = g.office
	assert(g.resumed and o.level==1 and o.active==terms and o.report.income==0)
	g.player.position = o.FRONT
	assert(o.nearby())
	o.open(2)
	g.held[0] = true
	o.deliver()
	assert(g.bag.size()==3)
	g.held.clear()
	o.deliver()
	assert(g.bag.is_empty() and g.quality.bag.is_empty() and g.cash==8500+expected)
	assert(o.report.contracts==expected and o.report.income==expected)
	o.accept(0)
	assert(o.active.is_empty())
	o.accept(1)
	o.cancel()
	assert(o.active.is_empty())
	o.open(3)
	o.consume(720,4)
	assert(o.fuel==0)
	o.refill()
	assert(o.fuel==1440 and o.report.upkeep==20 and o.report.fuel==100 and o.report.expense==120)
	o.invest()
	assert(o.output()==5 and o.capacity()==4320)
	o.invest()
	assert(o.output()==6 and o.capacity()==5760)
	g.town.built[0] = true
	g.town.tick(46)
	assert(o.report.auto==1)
	var p = Vector3i(0,-1,4)
	g.terrain.ores[p] = 0
	g.dig(Vector3(p))
	assert(o.report.mined>=1)
	g.bag = [0,0,2]
	var cash = g.cash
	var net = g.net_sale()
	g.trade(0)
	assert(g.bag.is_empty() and g.cash==cash+net)
	for i in 10: g.social.next_day()
	assert(o.history.size()==7)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("OFFICE PASS")
	quit()
