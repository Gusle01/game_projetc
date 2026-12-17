extends SceneTree

func _initialize(): run.call_deferred()

func trigger(e):
	for value in 1000:
		e.rng.seed = value
		if e.rng.randi_range(0,99)<5:
			e.rng.seed = value
			return
	assert(false)

func run():
	var scene = load("res://main.tscn")
	var path = "user://engraving_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var e = g.engraving
	var b = g.menu.book
	for tick in 4: await physics_frame
	e.collect(1)
	assert(e.collected==0 and not e.inscribe(0,e.LUCK))
	for n in 7: e.collect(Vector3i(0,-n,4))
	g.dig(Vector3(0,0,4))
	g.pickup()
	assert(e.stones==1 and e.collected==0 and g.bag.size()==1)
	g.cash = 5000
	assert(not e.inscribe(1,e.MAGNET))
	g.player.position.y = -5
	assert(not e.inscribe(0,e.MAGNET))
	g.player.position = g.SPAWN
	b.open(0)
	b.etch.start(b)
	assert(b.etch.cards.size()==6)
	b.etch.cards[e.MAGNET].pressed.emit()
	b.etch.action.pressed.emit()
	assert(b.etch.confirming and e.stones==1)
	var esc = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	g._input(esc)
	assert(b.etching and not b.etch.confirming and g.cash==5000)
	b.etch.action.pressed.emit()
	b.etch.action.pressed.emit()
	assert(g.cash==4800 and e.stones==0 and e.tiers[0]==1)
	assert(g.tool.grade==1 and b.view.rig.grade==1)
	assert(is_equal_approx(g.pickup_range(),2.15) and g.workshop.stamina_cost()==4)
	assert(not e.inscribe(0,e.COPY))
	g._input(esc)
	assert(not b.etching and g.menu.visible)
	g.menu.dismiss()
	e.stones = 20
	g.lodge.buried.clear() # Keep independent chest rewards out of stamina checks.
	g.steel = true
	g.drill = true
	g.rewarded = true
	g.forge.ranks[2] = 3
	g.workshop.upgrades[2] = 3
	g.workshop.selected[2] = 1
	assert(e.inscribe(1,e.LUCK))
	g.equip(1)
	assert(is_equal_approx(g.workshop.radius_bonus(),0.15) and is_equal_approx(g.pickup_range(),1.65))
	trigger(e)
	g.dig(Vector3(0,-2,4))
	assert(g.deposits.loose[1].kind==2)
	g.equip(2)
	var original = g.dig_interval(0)
	assert(e.inscribe(2,e.COPY))
	assert(is_equal_approx(g.dig_interval(0),original*0.94))
	assert(e.inscribe(2,e.COPY) and e.inscribe(2,e.COPY))
	assert(e.tiers[2]==3 and not e.inscribe(2,e.COPY))
	trigger(e)
	g.dig(Vector3(0,-6,4))
	assert(g.deposits.loose.has(2) and e.banner.contains("복제"))
	var cash = g.cash
	assert(e.inscribe(2,e.THRIFT) and g.cash==cash-e.SWAP and e.tiers[2]==3)
	var stamina = g.stamina
	trigger(e)
	g.dig(Vector3(0,-14,4))
	assert(g.stamina==stamina and e.banner.contains("절약"))
	assert(e.inscribe(2,e.DRAIN))
	g.stamina = 40
	trigger(e)
	g.dig(Vector3(0,-30,4))
	assert(g.stamina==41 and e.banner.contains("흡수"))
	assert(e.inscribe(2,e.BURST))
	trigger(e)
	g.dig(Vector3(0,-45,4))
	assert(e.banner.contains("폭발") and not g.terrain.solid(Vector3i(0,-47,4)))
	assert(e.inscribe(3,e.MAGNET))
	g.equip(3)
	assert(is_equal_approx(g.pickup_range(),2.55))
	g.equip(2)
	e.collect(Vector3i(1,-43,1))
	var saved = e.state().duplicate(true)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.engraving.state()==saved and g.tool.grade==3)
	assert(g.tool.rank==3 and g.tool.module==1 and g.engraving.options[2]==g.engraving.BURST)
	g.free()
	var data = FileAccess.open(path,FileAccess.READ).get_var()
	data.erase("engraving")
	var out = FileAccess.open(path,FileAccess.WRITE)
	out.store_var(data)
	out.close()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.tool.grade==0 and g.tool.rank==3 and g.tool.module==1)
	g.free()
	DirAccess.remove_absolute(path)
	print("ENGRAVING PASS")
	quit()
