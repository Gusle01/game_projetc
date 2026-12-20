extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://assay_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var lab = g.assay
	for kind in lab.FEED:
		g.bag = [kind]
		var raw = lab.quote(g,kind,0)
		assert(raw.net==g.total() and raw.output==raw.mass and raw.recovery==1.0)
		var prev = raw
		for step in range(1,5):
			var result = lab.quote(g,kind,step)
			assert(result.purity>=prev.purity and result.output<=prev.output)
			assert(result.recovered<=prev.recovered and result.recovered<=result.output)
			assert(result.fee>=prev.fee and result.net==result.gross-result.fee)
			prev = result
	g.bag = [0,0,0,2,1,3]
	g.quality.add(0,2)
	g.held[2] = true
	g.lodge.tracked = 0
	assert(lab.available(g)==[0] and lab.quote(g,0,0).net==150)
	assert(lab.quote(g,1,0).is_empty() and lab.quote(g,0,5).is_empty())
	var stale = lab.quote(g,0,2)
	g.held[0] = true
	assert(not lab.settle(g,stale) and g.bag.size()==6)
	g.held.erase(0)
	g.travel.debt = 20
	assert(not lab.settle(g,stale))
	var m = g.menu
	m.show_page(0)
	m.assay_panel.open(m)
	m.assay_panel.buttons[2].pressed.emit()
	var offer = m.assay_panel.offer
	assert(offer.step==2 and offer.count==1 and offer.debt==20)
	m.confirm()
	assert(g.travel.debt==0 and g.cash==offer.net-20 and g.guide.sold)
	assert(g.bag==[0,0,2,1,3] and g.quality.bag.is_empty())
	assert(not lab.settle(g,offer) and m.assay_panel.offer.is_empty())
	g.held.erase(2)
	m.refresh()
	m.confirm()
	assert(g.bag.has(2) and not m.action.visible)
	m.assay_panel.open(m)
	assert(m.assay_panel.offer.kind==2)
	m.dismiss()
	assert(m.shop==0)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.assay.last==offer and g.assay.count_sold==1 and g.cash==offer.cash)
	g.assay.restore({})
	assert(g.assay.last.is_empty() and g.assay.count_sold==0)
	g.free()
	DirAccess.remove_absolute(path)
	print("ASSAY PASS")
	quit()
