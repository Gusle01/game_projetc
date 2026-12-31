extends SceneTree
const Cut = preload("res://gem_cut.gd")

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://gem_%d_%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.started = true
	var q = g.quality
	var d = g.deposits
	var m = g.menu
	var id = 0
	for depth in [30,31]:
		var cell = Vector3i(0,-depth,0)
		d.ores[cell] = 5
		d.release(cell,5,d.graded(5,2,cell),Vector3.UP*3,2,2)
		g.collect_item(cell)
		if not id: id = g.assay.serial(cell)
	g.lodge.enter()
	var c = q.certificates[id]
	var other = q.tag_at(5,2)
	assert(other!=c.tag and not Cut.available(g,id))
	c.finish = 2
	g.held[5] = true
	assert(not Cut.available(g,id))
	g.held.clear()
	assert(Cut.available(g,id))
	m.certificates.selected = id
	m.show_page(m.CERTIFICATES)
	m.certificates.pin()
	m.show_page(m.CUTTING)
	var b = m.certificates.bench
	var v = Cut.axis(c,0)*Cut.HALF
	var line = PackedVector2Array([Cut.CENTER-v,Cut.CENTER+v])
	var bad = PackedVector2Array([line[0],Cut.CENTER+v.orthogonal()*0.68,line[1]])
	var perfect = Cut.evaluate(c,0,line)
	var sloppy = Cut.evaluate(c,0,bad)
	var tilted = Cut.evaluate(c,0,[Cut.CENTER-v.rotated(0.18),Cut.CENTER+v.rotated(0.18)])
	assert(tilted.alignment<perfect.alignment and tilted.grams<perfect.grams)
	assert(Cut.evaluate(c,0,[line[0]+v.orthogonal(),line[1]+v.orthogonal()]).is_empty())
	assert(perfect.precision==100 and perfect.percent>sloppy.percent and perfect.grams>sloppy.grams)
	assert(Cut.evaluate(c,1,line).is_empty())
	var e = v.orthogonal()
	var step = Cut.evaluate(c,1,[Cut.CENTER+e,Cut.CENTER-e])
	assert(step.grams>perfect.grams and step.percent<perfect.percent)
	assert(not Cut.commit(g,id,0,[Cut.CENTER,Cut.CENTER]) and g.bag.count(5)==2)
	for i in 2:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = i==0
		event.position = line[i]
		b._gui_input(event)
	assert(not b.confirm.disabled)
	b.confirm.pressed.emit()
	assert(c.gem==perfect and g.bag.count(5)==1 and q.tag_at(5,2)==other)
	assert(not Cut.commit(g,id,0,line) and not q.carrying(id))
	assert(q.bag[5]==[2] and g.lodge.gallery.exhibited[0].mesh.get_faces().size()>0)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	c = g.quality.certificates[id]
	assert(c.gem==perfect)
	g.travel.debt = 2
	var before = g.cash
	var amount = Cut.price(g,c,c.gem)
	m = g.menu
	m.certificates.selected = id
	for language in ["en","ja","ko"]:
		preload("res://locales.gd").select(language)
		m.show_page(m.CERTIFICATES)
		m.show_page(m.CUTTING)
		b = m.certificates.bench
		assert(not b.confirm.disabled)
		b.confirm.pressed.emit()
		assert(b.selling and not c.gem.sold and g.cash==before)
		if language!="ko": m.dismiss()
	b.confirm.pressed.emit()
	assert(c.gem.sold and not Cut.sell(g,id))
	assert(g.cash==before+amount-2 and g.travel.debt==0)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.quality.certificates[id].gem.sold and not Cut.sell(g,id))
	for kind in Cut.KINDS:
		for style in 2:
			var copy = c.duplicate(true)
			copy.kind = kind
			copy.gem.style = style
			var obj = Cut.model(g,copy)
			for point in obj.mesh.get_faces(): assert(point.is_finite())
			obj.free()
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("GEM CUT PASS")
	quit()
