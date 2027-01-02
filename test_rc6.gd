extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var m = g.menu
	g.started = false
	m.show_page(-3)
	assert(m.title_scene.is_processing())
	m.confirm()
	assert(g.tool.draw_time>0)
	g.tool.windup = 0.2
	g.tool.animate(0.016,0,0)
	assert(g.tool.draw_time==0)
	g.tool.windup = 0
	g.tool.reduced = true
	m.show_page(-3)
	assert(not m.title_scene.is_processing())
	m.confirm()
	assert(g.tool.draw_time==0)
	g.career.first = true
	var route = m.notebook.route(g)
	assert(route[0][1]==g.layout.capsule_depth() and route[1][1]==g.expedition.depth(0))
	g.relic = true
	g.expedition.opened[0] = true
	assert(m.notebook.route(g)[0][1]==g.expedition.depth(1))
	m.show_page(m.CAREER)
	m.options.get_child(-2).get_child(0).pressed.emit()
	assert(m.shop==m.MAP)
	m.dismiss()
	var sales = []
	var required = []
	for id in 64:
		var d = preload("res://deposits.gd").new()
		d.generate(id)
		var count = 0
		g.cash = 0
		for depth in 4:
			var cell = Vector3i(0,-depth,4)
			var k = d.ores[cell]
			g.bag.append(k)
			g.quality.add(k,g.quality.at(id,cell,k))
			if count==0 and g.guide.ready_to_sell(): count = depth+1
		g.trade(0)
		assert(count>0 and g.cash>=g.guide.steel_price() and g.bag.is_empty())
		sales.append(g.cash)
		required.append(count)
		d.free()
	sales.sort()
	required.sort()
	print("Starter sales min/median/max ",sales.front()," / ",(sales[31]+sales[32])*0.5," / ",sales.back()," eligible at 1/2/3/4 ",required.count(1)," ",required.count(2)," ",required.count(3)," ",required.count(4))
	g.free()
	print("RC6 PASS")
	quit()
