extends SceneTree
const Loc = preload("res://locales.gd")

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	var path = "user://sort_%d.save"%Time.get_ticks_usec()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var lab = g.assay
	var m = g.menu
	var panel = m.assay_panel
	g.tool.reduced = true
	m.show_page(0)
	for kind in lab.FEED:
		g.bag = [kind]
		panel.open(m)
		panel.set_manual(m,true)
		var b = panel.bench
		var lot = b.lot
		var sum = Vector2i(lot.mud,0)
		for p in lot.parts:
			assert(p.x>=p.y and p.y>0)
			sum += p
		assert(sum==lot.raw and lot==lab.split(g,kind))
		for i in 3: b.action.pressed.emit()
		assert(b.stage==3 and b.view.fragments.size()==4 and b.offer.recovered==lot.raw.y)
		for fragment in b.view.fragments:
			assert(fragment.mesh.get_faces().size()>=12)
		for mask in range(1,16):
			var offer = lab.bench_quote(g,kind,mask)
			assert(offer.recovery<=1.0 and offer.purity<=1.0 and offer.net==offer.cash+offer.debt)
		for row in b.rows: row.pressed.emit()
		assert(b.offer.is_empty() and m.action.disabled)
		m.confirm()
		assert(g.bag==[kind] and lab.count_sold==0)
		m.dismiss()
		assert(not panel.manual and m.shop==m.ASSAY)
		await process_frame
	g.bag = [0,0,0]
	g.quality.add(0,2)
	g.travel.debt = 12
	var funds = g.cash
	for code in ["en","ja","ko"]:
		Loc.select(code)
		panel.open(m)
		panel.set_manual(m,true)
		var b = panel.bench
		assert(b.lot.grade==2)
		for i in 3: b.advance()
		await process_frame
		await process_frame
		assert(m.center.size.x*m.center.scale.x<=1241 and m.center.size.y*m.center.scale.y<=697)
		assert(b.offer.cash==b.offer.net-12)
	var b = panel.bench
	var first = b.offer
	b.lens.button_pressed = true
	b.toggle_lens()
	assert(b.view.lens.get_shader_parameter("active"))
	b.lens.button_pressed = false
	b.toggle_lens()
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = b.view.markers[0].position+Vector2(12,12)
	assert(b.view.piece_at(click.position)==0)
	for down in [true,false]:
		click.pressed = down
		b.view._gui_input(click)
	assert(b.mask==14)
	b.toggle_piece(0)
	assert(b.offer==first)
	var worst = 0
	for i in 4:
		var part = b.lot.parts[i]
		var prev = b.lot.parts[worst]
		if float(part.y)/part.x<float(prev.y)/prev.x: worst = i
	b.toggle_piece(worst)
	var final = b.offer
	assert(final.purity>first.purity and final.recovery<1 and final.output<first.output)
	g.held[0] = true
	assert(not lab.sell_sample(g,final))
	g.held.clear()
	m.confirm()
	assert(g.bag==[0,0] and g.quality.bag.is_empty() and g.cash==funds+final.cash and g.travel.debt==0)
	assert(lab.count_sold==1 and not lab.sell_sample(g,final))
	g.free()
	var saved = load("res://main.tscn").instantiate()
	saved.save_path = path
	root.add_child(saved)
	assert(saved.assay.last==final and saved.assay.count_sold==1)
	assert(saved.bag==[0,0] and saved.cash==funds+final.cash)
	var manual = saved.assay
	assert(manual.hand_sales==1 and manual.skill()==0)
	var novice = manual.bench_quote(saved,0,1)
	manual.hand_sales = 15
	var expert = manual.bench_quote(saved,0,1)
	assert(manual.skill()==5 and expert.reclaimed>0)
	assert(expert.recovered==novice.recovered+expert.reclaimed)
	assert(expert.output==novice.output+expert.reclaimed)
	assert(expert.recovered<=expert.valuable and not manual.sell_sample(saved,novice))
	assert(manual.bench_quote(saved,0,15).reclaimed==0)
	manual.restore({"count_sold":12})
	assert(manual.skill()==0 and manual.hand_sales==0)
	saved.free()
	DirAccess.remove_absolute(path)
	print("SORTING PASS")
	quit()
