extends SceneTree

# Reproducible price check, without trip time, debt, reserves or market events.
func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.quality.rates.clear()
	var reached = [0,0,0,0,0]
	var totals = []
	var short_ladder = 0
	var short_stone = 0
	for world in 128:
		var d = preload("res://deposits.gd").new()
		d.generate(world)
		g.bag.clear()
		g.quality.bag.clear()
		var first = 4
		for depth in 4:
			var cell = Vector3i(0,-depth,4)
			var kind = d.ores[cell]
			g.bag.append(kind)
			g.quality.add(kind,g.quality.at(world,cell,kind))
			if g.net_sale()>=220: first = mini(first,depth)
		reached[first] += 1
		var cash = g.net_sale()
		totals.append(cash)
		if cash<300: short_ladder += 1
		if cash<520: short_stone += 1
		d.free()
	totals.sort()
	print("Pick after 1/2/3/4/unmet ",reached)
	print("Low/median/high ",totals.front()," ",(totals[63]+totals[64])*0.5," ",totals.back())
	print("Below 300/520 ",short_ladder," ",short_stone)
	g.free()
	quit()
