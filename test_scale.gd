extends SceneTree

const Loc = preload("res://locales.gd")
func _initialize(): run.call_deferred()

func run():
	var path = "user://scale_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var r = g.refinery
	g.cash = 8000
	g.bag = [0,0,0,0,0,0,9,2]
	g.quality.add(0,3)
	assert(not r.upgrade(g,0))
	g.lodge.enter()
	assert(not r.upgrade(g,0))
	for i in 4: assert(r.install(g))
	var m = g.menu
	m.workbench.open(m,3)
	var raw = r.weigh(g,0)
	var v = m.scale_panel.view
	v.place(0.1)
	assert(v.station.display.text=="0 g")
	v.place(1.0)
	assert(v.station.display.text=="%d g" % raw.mass and g.bag.count(0)==6)
	m.scale_panel.lens_button.button_pressed = true
	m.scale_panel.toggle()
	assert(v.lens.get_shader_parameter("active"))
	var original = r.process_quote(raw)
	var before = g.cash
	m.scale_panel.controls[0].pressed.emit()
	assert(r.modified[0] and g.cash==before-r.MOD_COST[0] and not r.upgrade(g,0))
	var crushed = r.process_quote(raw)
	assert(crushed.mass<original.mass and crushed.metal==original.metal)
	assert(r.process(g,raw) and crushed==r.batch)
	var standard = r.process_quote(crushed)
	var fine = r.process_quote(crushed,true)
	g.cash = 0
	assert(not r.upgrade(g,1))
	g.cash = 2000
	assert(r.upgrade(g,1) and g.cash==800 and r.batch==crushed)
	assert(r.process_quote(crushed).metal>standard.metal)
	var improved = r.process_quote(crushed,true)
	assert(improved.metal>fine.metal and improved.metal<=crushed.metal)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	m = g.menu
	r = g.refinery
	assert(r.modified==[true,true] and r.batch==crushed and g.cash==800)
	g.office.level = 1
	g.office.prices()
	g.travel.debt = 30
	for code in Loc.LANGUAGES:
		Loc.select(code)
		m.workbench.open(m,3)
		for i in 6: await process_frame
		assert(m.card.get_global_rect().end.x<=1280 and m.scale_panel.get_global_rect().position.x>=0)
		assert(m.card.get_global_rect().end.y<=720)
	var cash = g.cash
	var gain = r.margin(g,improved)
	var base = g.social.sale(g.quality.market(0,raw.base))
	assert(r.process(g,r.batch,true) and r.batch==improved)
	var payout = r.price(g,r.batch)
	assert(r.sell(g,payout) and g.cash==cash-(improved.spent-crushed.spent)+payout.cash)
	assert(gain==payout.cash+payout.debt-improved.spent-base)
	var legacy = crushed.duplicate()
	legacy.erase("raw_mass")
	r.restore({"installed":4,"batch":legacy})
	m.workbench.open(m,3)
	assert(r.modified==[false,false] and r.process_quote(legacy).mass==standard.mass)
	assert(m.scale_panel.view.station.grams==legacy.mass)
	r.batch = {}
	g.tool.reduced = true
	for kind in g.assay.FEED:
		g.bag = [kind]
		m.workbench.open(m,3)
		var scale_view = m.scale_panel.view
		assert(scale_view.seated and scale_view.station.grams==r.weigh(g,kind).mass)
		assert(scale_view.finish is ShaderMaterial and not scale_view.points.is_empty())
		await process_frame
	g.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("SCALE PASS")
	quit()
