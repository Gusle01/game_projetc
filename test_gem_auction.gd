extends SceneTree
const Auction = preload("res://gem_auction.gd")
const Cut = preload("res://gem_cut.gd")

func _initialize(): run.call_deferred()

func run():
	assert(Auction.bids(100,110,[80,100,109]).back().amount==0)
	assert(Auction.bids(100,110,[80,115,90]).back().amount==110)
	assert(Auction.bids(100,110,[125,115,119]).back().amount==121)
	assert(Auction.bids(100,110,[125,125,119]).back().leader==0)
	var scene = load("res://main.tscn")
	var path = "user://auction_%d_%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.started = true
	g.player.position = g.shops[0]+Vector3.BACK*2
	var m = g.menu
	m.show_page(0)
	m.auction.open(m)
	assert(m.shop==m.AUCTION and m.dialogue.current==3)
	m.dismiss()
	assert(m.shop==0)
	var id = 0
	for kind in [5,13]:
		var cell = Vector3i(0,-kind*10,1)
		var serial = g.assay.serial(cell)
		var tag = serial*g.assay.STRIDE
		g.quality.register(g.deposits.world_seed,kind,2,tag)
		var c = g.quality.certificates[serial]
		c.finish = 2
		var v = Cut.axis(c,0)*Cut.HALF
		c.gem = Cut.evaluate(c,0,[Cut.CENTER-v,Cut.CENTER+v])
		if not id: id = serial
	var gem = g.quality.certificates[id].gem
	while Auction.demand(g,5)!=0: g.social.next_day()
	assert(not Auction.list_gem(g,id,42))
	assert(Auction.list_gem(g,id,130))
	assert(gem.auction.closed and not gem.sold and not Auction.resolve(g,id,true))
	assert(not Auction.list_gem(g,id,90))
	g.social.next_day()
	assert(Auction.today(g,gem).is_empty())
	while Auction.demand(g,5)!=4: g.social.next_day()
	assert(Auction.list_gem(g,id,110))
	assert(Auction.resolve(g,id,false) and not gem.sold)
	assert(not Auction.resolve(g,id,true))
	g.social.next_day()
	while Auction.demand(g,5)!=4: g.social.next_day()
	m.auction.choose(m,id)
	m.auction.list_gem(m)
	assert(m.auction.revealed==0)
	var amount = gem.auction.rounds.back().amount
	assert(amount>=gem.auction.reserve)
	m.dismiss()
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = g.shops[0]+Vector3.BACK*2
	m = g.menu
	gem = g.quality.certificates[id].gem
	assert(not Auction.list_gem(g,id,130) and gem.auction.rounds.back().amount==amount)
	var before = g.cash
	g.travel.debt = 17
	for lang in ["ja","en","ko"]:
		preload("res://locales.gd").select(lang)
		m.auction.choose(m,id)
		m.auction.decide(m,true)
		assert(m.auction.confirming and not gem.sold)
		if lang!="ko": m.auction.decide(m,false)
	m.auction.decide(m,true)
	assert(gem.sold and gem.receipt==amount and g.cash==before+amount-17 and g.travel.debt==0)
	assert(not Auction.resolve(g,id,true))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.quality.certificates[id].gem.sold and g.cash==before+amount-17)
	g.player.position = g.shops[0]+Vector3.BACK*2
	var second = g.assay.serial(Vector3i(0,-130,1))
	while Auction.demand(g,13)!=4: g.social.next_day()
	assert(Auction.list_gem(g,second,90))
	g.lodge.enter()
	assert(not Cut.sell(g,id) and not Auction.list_gem(g,id,110))
	g.menu.certificates.selected = id
	g.menu.show_page(g.menu.CUTTING)
	assert(g.menu.certificates.bench.confirm.disabled)
	assert(Cut.sell(g,second))
	var final_balance = g.cash
	g.lodge.leave()
	g.player.position = g.shops[0]+Vector3.BACK*2
	assert(not Auction.resolve(g,second,true) and g.cash==final_balance)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("GEM AUCTION PASS")
	quit()
