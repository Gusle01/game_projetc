extends SceneTree

func _initialize():
	run.call_deferred()

func press(game,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._input(key)

func run():
	var scene = load("res://main.tscn")
	var path = "user://social_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var s = g.social
	var m = g.menu
	press(g,KEY_N)
	assert(m.shop==m.LIFE and m.options.get_child_count()==6)
	press(g,KEY_N)
	assert(not m.visible)
	g.bag = [1,1,0,0,0]
	s.gift(0,1)
	assert(s.points[0]==0)
	g.home()
	m.show_page(0)
	m.dialogue.bond.pressed.emit()
	assert(m.shop==m.LIFE and s.panel.selected==0)
	g.held[1] = true
	s.gift(0,1)
	assert(not s.gifted[0] and g.bag.count(1)==2)
	g.held.clear()
	s.gift(0,1)
	s.gift(0,0)
	assert(s.points[0]==25 and g.bag.size()==4)
	g.lodge.tracked = 0
	s.deliver(0,0)
	assert(s.chapters[0]==0)
	g.lodge.tracked = -1
	s.deliver(0,0)
	s.deliver(0,0)
	assert(s.chapters[0]==1 and s.stamps==1 and g.bag==[1,0])
	assert(g.total()==121)
	g.lodge.expanded[0] = true
	g.workshop.cargo = [1,0]
	assert(g.total()==132 and g.workshop.quote()==132)
	m.dismiss()
	assert(m.shop==0)
	m.dismiss()
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	s = g.social
	m = g.menu
	assert(s.gifted[0] and s.points[0]==50 and s.chapters[0]==1)
	g.bag = [1,1,2]
	s.deliver(0,1)
	assert(s.chapters[0]==2 and s.stamps==2 and g.bag.is_empty())
	g.lodge.enter()
	s.panel.open()
	s.panel.go(1)
	assert(not s.festival())
	s.rest()
	assert(s.festival() and not s.can_play())
	m.dismiss()
	g.lodge.leave()
	s.panel.open()
	s.panel.go(1)
	assert(s.can_play() and s.cards.size()==8 and s.garland.visible)
	for i in 8:
		if i in s.matched: continue
		s.flip(i)
		s.flip(s.cards.find(s.cards[i],i+1))
	assert(s.won and s.stamps==3 and s.rank(0)==3 and s.points[0]==90)
	s.flip(1)
	assert(s.stamps==3)
	m.dismiss()
	g.lodge.enter()
	g.bag = [4,2,2,5,5,3,10,10,11]
	g.orders.active = 3
	s.craft(0)
	assert(s.stamps==3 and g.bag.size()==9)
	g.orders.active = -1
	var reach = g.pickup_range()
	s.craft(0)
	s.craft(0)
	s.craft(1)
	s.craft(2)
	assert(is_equal_approx(g.pickup_range(),reach+0.35) and g.forge.bonus()==5)
	assert(s.stamps==0 and s.crafted==[true,true,false])
	g.day_time = 0.999999
	for j in 4: await physics_frame
	assert(s.day==2 and not s.gifted[0] and not s.won and s.cards.is_empty())
	s.stamps = 2
	s.craft(2)
	assert(g.bag.is_empty() and is_equal_approx(g.town.speed_factor(),1.1))
	g.lodge.leave()
	for i in range(1,5):
		s.points[i] = 90
		g.player.position = g.shops[i]+Vector3.BACK*2.5
		g.cash = 2000
		if i==4: g.bag = [0,0,0]
		m.show_page(i)
		var cost = [0,425,43,213,1275][i]
		assert(m.action.get_node("Offer").price==g.hud.money(cost))
		m.confirm()
		assert(g.cash==2000-cost)
		m.dismiss()
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.social.day==2 and g.social.crafted.count(true)==3)
	assert(g.social.trophies[2].visible and g.forge.bonus()==5)
	s = g.social
	g.save_path = ""
	for i in range(1,5):
		g.player.position = g.shops[i]+Vector3.BACK*2.5
		s.points[i] = 0
		g.bag = [s.FAVORITES[i]]
		s.gift(i,s.FAVORITES[i])
		for j in 2:
			var recipe = s.STORIES[i][j][2]
			for kind in recipe:
				for n in recipe[kind]: g.bag.append(kind)
			var old = s.stamps
			s.deliver(i,j)
			s.deliver(i,j)
			assert(s.stamps==old+1 and g.bag.is_empty() and s.chapters[i]==j+1)
		assert(s.points[i]==75)
	g.day_time = 22.0/24
	s.update_party()
	assert(not s.can_play() and not s.garland.visible)
	g.free()
	DirAccess.remove_absolute(path)
	print("RESIDENTS PASS")
	quit()
