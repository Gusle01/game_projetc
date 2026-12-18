extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var path = "user://infrastructure_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var t = g.travel
	var m = g.menu
	assert(g.building.wood==5 and g.building.kits[0]==2 and not t.stock and not t.stones and not t.swift)
	m.show_page(-1)
	t.open(0,true)
	t.craft(0)
	t.craft(0)
	assert(t.stock==1 and g.building.wood==0)
	m.dismiss()
	assert(m.shop==-1)
	g.cash = 6800
	m.show_page(1)
	t.purchase(1)
	t.purchase(1)
	t.purchase(0)
	assert(t.blueprint and t.swift==1 and g.cash==1000)
	g.bag = [0,2,2,4,5]
	assert(not t.craftable(1))
	m.dismiss()
	g.lodge.enter()
	t.open(0)
	g.held[2] = true
	t.craft(1)
	assert(t.stones==0)
	g.held.clear()
	t.craft(1)
	assert(t.stones==1 and g.bag==[4,5] and t.duration()==5)
	t.switch_stone()
	assert(t.duration()==2)
	t.craft(2)
	assert(t.swift==2 and not t.stones and g.bag.is_empty())
	m.dismiss()
	g.lodge.leave()
	g.player.position.y = -3
	assert(not t.charge(1.8,true,false))
	assert(not t.charge(0.3,true,true) and t.swift==2)
	t.charge(0,false,false)
	assert(t.charge(2,true,false) and t.swift==1)
	g.cash = 61500
	g.bag = [0,0,0]
	g.building.wood = 5
	m.show_page(4)
	t.build()
	assert(not t.tier)
	g.player.position = g.shops[4]+Vector3.BACK*2
	g.held[0] = true
	t.build()
	assert(not t.tier and g.cash==61500)
	g.held.clear()
	for i in 4:
		g.bag = [[0,0,0],[9,9,9,0,0,0],[],[45,45,45]][i]
		if i==2:
			t.build()
			assert(t.tier==2)
			g.town.stock[2] = 2
		m.refresh()
		m.confirm()
		assert(t.tier==i+1 and g.bag.is_empty())
	assert(g.cash==0 and g.town.stock[2]==0 and not g.lift and not g.express)
	m.dismiss()
	var last = g.checkpoint
	g.player.position.y = -8
	g.bag = [0,1,6,45]
	g.held[0] = true
	g.cash = 10
	assert(t.rescue_item()==1)
	t.open()
	t.request()
	m.dismiss()
	assert(m.visible and g.cash==10 and not t.confirming)
	t.request()
	t.request()
	assert(g.cash==g.VALUES[1]-40 and g.bag==[0,6,45] and g.checkpoint==last)
	g.cash = 0
	g.player.position.y = -8
	g.bag = [0,6]
	t.rescue()
	assert(t.debt==50 and g.bag==[0,6])
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	t = g.travel
	assert(t.debt==50 and t.tier==4 and t.blueprint and t.swift==1 and t.use_swift)
	g.held.clear()
	g.bag = [0,0]
	assert(g.net_sale()==50)
	g.trade(0)
	assert(g.cash==50 and t.debt==0)
	# Exercise the capsule against a low step, a jump ledge and a solid wall.
	g.set_physics_process(false)
	var p = g.player
	g.box(g,Vector3(40,-5.5,0),Vector3(12,1,6),"334455",true)
	for i in 3:
		var height = [0.45,1.2,2.5][i]
		var x = 36+i*4
		g.box(g,Vector3(x,-5+height/2,-1),Vector3(2,height,2),"334455",true)
		p.position = Vector3(x,-4.99,0.34)
		await physics_frame
		p.velocity = Vector3.DOWN*2
		p.move_and_slide()
		assert(p.is_on_floor())
		p.velocity = Vector3.FORWARD*5
		t.step_up(1.0/60,i!=0)
		if i<2: assert(p.position.y>=-5+height-0.02)
		else: assert(p.position.y< -4.9)
	g.free()
	DirAccess.remove_absolute(path)
	print("INFRASTRUCTURE PASS")
	quit()
