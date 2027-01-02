extends SceneTree

func _initialize(): run.call_deferred()

func smelt(g,kind,n):
	var r = g.refinery
	for i in n: g.bag.append(kind)
	var raw = r.weigh(g,kind)
	assert(raw.count==n and r.process(g,raw))
	assert(r.process(g,r.batch,true) and g.forge.pick.portion(g)==0)
	assert(r.process(g,r.batch) and r.batch.stage==3)
	return r.batch.duplicate()

func run():
	var path = "user://pick_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.lodge.enter()
	g.cash = 20000
	var p = g.forge.pick
	var r = g.refinery
	g.forge.restore({"ranks":[0,0,0,0]})
	assert(p.tier==0 and not p.ready(g))
	for i in 4: assert(r.install(g))
	# Use a fixed sample with less metal than the first recipe.
	g.deposits.world_seed = 193592
	var small = smelt(g,9,1)
	assert(not p.deposit(g,0,small))
	g.steel = true
	g.equip(1)
	if small.metal<400:
		assert(p.deposit(g,0,small) and r.batch.is_empty())
		assert(p.deposited==small.metal and not p.deposit(g,0,small))
	else:
		assert(r.sell(g,r.price(g,r.batch)))
	var saved = p.deposited
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	p = g.forge.pick
	r = g.refinery
	assert(g.steel and g.lodge.inside and p.deposited==saved)
	g.equip(1)
	var delay = g.dig_interval(0)
	for i in 3:
		var lot = smelt(g,p.METALS[i],6)
		var old_quote = r.price(g,lot)
		var needed = p.GRAMS[i]-p.deposited
		assert(lot.metal>needed)
		assert(not p.deposit(g,i+1,lot))
		assert(p.deposit(g,i,lot))
		assert(r.batch.metal==lot.metal-needed and r.batch.mass>=r.batch.metal)
		assert(not r.sell(g,old_quote) and not p.deposit(g,i,lot))
		var offer = r.price(g,r.batch)
		assert(offer.gross<old_quote.gross and r.sell(g,offer))
		var k = p.ITEMS[i]
		g.bag = [k,k,k]
		g.quality.add(k,3)
		var balance = g.cash
		g.held[k] = true
		assert(not p.craft(g,i) and g.bag.size()==3)
		g.held.clear()
		g.cash = 0
		assert(not p.craft(g,i) and p.deposited==p.GRAMS[i])
		g.cash = balance
		assert(g.Rules.equipped(g)>=g.Rules.ore_level(k))
		g.menu.workbench.open(g.menu,4)
		var button = g.menu.options.get_child(-1)
		assert(not button.disabled)
		button.pressed.emit()
		assert(p.tier==i+1 and g.tool.head_tier==i+1 and p.deposited==0)
		assert(g.cash==balance-p.FEES[i] and g.bag==[k] and g.quality.bag[k]==[3])
		assert(not p.craft(g,i) and g.dig_interval(0)<delay)
		assert(g.Rules.equipped(g)==mini(i+2,3))
		delay = g.dig_interval(0)
		g.menu.dismiss()
		g.bag.clear()
		g.quality.bag.clear()
	assert(not p.ready(g) and g.workshop.radius_bonus()==0.18)
	g.forge.ranks[1] = 3
	g.workshop.selected[1] = 2
	g.engraving.tiers[1] = 1
	g.equip(1)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.forge.pick.tier==3 and g.tool.head_tier==3)
	assert(g.tool.rank==3 and g.tool.grade==1 and g.tool.module==2)
	g.menu.book.open(1)
	assert(g.menu.book.view.rig.head_tier==3)
	g.drill = true
	g.equip(2)
	assert(g.tool.head_tier==0 and g.workshop.radius_bonus()==0)
	g.free()
	DirAccess.remove_absolute(path)
	for i in 6: await process_frame
	print("PICK CRAFT PASS")
	quit()
