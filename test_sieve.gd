extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	var path = "user://sieve_%d.save"%Time.get_ticks_usec()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var a = g.assay
	for k in a.FEED:
		g.bag = [k]
		for level in [0,5]:
			a.hand_sales = level*3
			var lot = a.split(g,k,true)
			var total = Vector2i(lot.mud+lot.gravel,0)
			for piece in lot.parts:
				total += piece
				assert(piece.y<=piece.x)
			assert(total==lot.raw and lot.gravel>0)
			for mask in range(1,16):
				var direct = a.bench_quote(g,k,mask)
				var clean = a.bench_quote(g,k,mask,true)
				assert(clean.purity>=direct.purity and clean.net>=direct.net)
				assert(clean.recovered==direct.recovered and clean.recovered<=lot.raw.y)
	g.bag = [5]
	a.hand_sales = 0
	g.quality.add(5,2,g.quality.bag,92)
	var price = g.total()
	var m = g.menu
	var p = m.assay_panel
	m.show_page(0)
	g.tool.reduced = false
	p.open(m)
	p.set_manual(m,true)
	var b = p.bench
	var v = b.view
	v.place()
	v.begin_motion()
	v.rinse(0.3)
	assert(v.stream.visible and v.station.wet>0 and v.pivot.position.y<0)
	v.rinse(0.69)
	assert(v.station.on_scale and v.station.grams==b.lot.raw.x-b.lot.mud)
	v.rinse(1.0)
	assert(not v.stream.visible and v.finish.get_shader_parameter("water")>0)
	v.quiet = true
	for i in 3: b.advance()
	assert(b.offer.unworked==price and b.stage==3)
	b.toggle_piece(2)
	var initial = b.offer
	v.quiet = false
	b.sift()
	assert(b.offer.is_empty() and m.action.disabled and b.busy)
	m.confirm()
	assert(g.bag==[5])
	v.sift_pose(0.48)
	assert(v.sieve.grains.size()==56 and v.sieve.tray.position.y>0)
	assert(not v.markers[0].visible)
	m.dismiss()
	await process_frame
	assert(g.bag==[5] and g.total()==price and a.hand_sales==0)
	g.tool.reduced = true
	a.hand_sales = 2
	for code in ["en","ja","ko"]:
		preload("res://locales.gd").select(code)
		p.open(m)
		p.set_manual(m,true)
		var bench = p.bench
		for i in 3: bench.advance()
		await process_frame
		await process_frame
		assert(m.center.size.x*m.center.scale.x<=1241 and m.center.size.y*m.center.scale.y<=697)
		bench.sift()
		assert(bench.offer.sifted and bench.view.sieve==null)
		m.dismiss()
		assert(a.hand_sales==2 and g.total()==price)
	p.open(m)
	p.set_manual(m,true)
	b = p.bench
	for i in 3: b.advance()
	b.toggle_piece(2)
	b.sift()
	var result = b.offer
	assert(result.sifted and result.mask==initial.mask and result.net>initial.net)
	b.sift()
	assert(b.offer==result and b.sieve_button.disabled)
	m.confirm()
	assert(a.hand_sales==3 and a.skill()==1 and g.bag.is_empty() and not a.sell_sample(g,result))
	g.free()
	await process_frame
	var restored = load("res://main.tscn").instantiate()
	restored.save_path = path
	root.add_child(restored)
	assert(restored.assay.skill()==1 and restored.assay.last==result and restored.bag.is_empty())
	restored.free()
	DirAccess.remove_absolute(path)
	print("SIEVE PASS")
	quit()
