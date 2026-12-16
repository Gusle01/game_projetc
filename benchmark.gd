extends SceneTree

# One fixed shaft and a full starter bag, without capsule or room rewards.
func _initialize():
	run.call_deferred()

func run():
	var terrain = preload("res://terrain.gd").new()
	root.add_child(terrain)
	var samples = []
	var durations = []
	for y in range(0,-200,-1):
		var start = Time.get_ticks_usec()
		var cells = terrain.excavate(Vector3(0,y,4),1.17)
		durations.append(Time.get_ticks_usec()-start)
		if y>=-14: samples.append(cells)
	durations.sort()
	print("terrain dig median/p95 us ",durations[100]," / ",durations[190])
	var sales = []
	var enough = 0
	for seed_id in 50:
		var d = preload("res://deposits.gd").new()
		root.add_child(d)
		d.generate(seed_id)
		var bag = []
		var holes = {}
		for n in samples.size():
			for cell in samples[n]: holes[cell] = true
			d.reveal(samples[n])
			d.gather(Vector3(0,-n-0.5,4),holes,bag,10)
			if bag.size()==10: break
		assert(bag.size()==10)
		var price = 0
		for kind in bag: price += preload("res://catalog.gd").VALUES[kind]
		sales.append(price)
		if price>=500: enough += 1
		d.free()
	sales.sort()
	print("50 seeds min / median / max ",sales[0]," / ",sales[25]," / ",sales[49]," drill affordable ",enough)
	quit()
