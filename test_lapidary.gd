extends SceneTree

func _initialize(): run.call_deferred()

func sweep(bench):
	for i in 3:
		for y in range(0,378,30):
			bench.stroke(Vector2(0,y),Vector2(378,y))
			if bench.ready_for_next or bench.stage==2: return

func run():
	var scene = load("res://main.tscn")
	var path = "user://lapidary_%d_%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.started = true
	g.set_physics_process(false)
	var d = g.deposits
	var cell = Vector3i(3,-76,1)
	var kind = 5
	d.ores[cell] = kind
	d.release(cell,kind,d.graded(kind,2,cell),Vector3.UP*3,2,2)
	g.collect_item(cell)
	var id = g.assay.serial(cell)
	var offer = g.assay.quote(g,kind,1)
	var m = g.menu
	g.lodge.enter()
	m.show_page(m.CERTIFICATES)
	m.certificates.pin()
	m.show_page(m.LAPIDARY)
	var bench = m.certificates.bench
	assert(g.quality.next_unfinished(0)==id)
	assert(bench.area>0 and bench.stage==0)
	bench.stroke(Vector2.ZERO,Vector2(0,20))
	assert(bench.covered==0)
	sweep(bench)
	assert(bench.ready_for_next and g.quality.certificates[id].finish==1)
	m.dismiss()
	assert(m.shop==m.CERTIFICATES)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	m = g.menu
	m.show_page(m.CERTIFICATES)
	m.show_page(m.LAPIDARY)
	bench = m.certificates.bench
	assert(bench.stage==1)
	sweep(bench)
	assert(g.quality.next_unfinished(0)==0)
	assert(bench.stage==2 and g.quality.certificates[id].finish==2)
	assert(g.assay.quote(g,kind,1)==offer)
	assert(g.lodge.gallery.exhibited[0].material_override.get_shader_parameter("polish")==1.0)
	m.dismiss()
	m.show_page(-1)
	m.discard_one(kind)
	assert(not g.quality.carrying(id))
	var key = g.deposits.next_id-1
	var item = g.deposits.loose[key]
	assert(item.model.material_override.get_shader_parameter("polish")==1.0)
	assert(item.brushed==0)
	g.collect_item(key)
	assert(g.quality.carrying(id) and g.assay.quote(g,kind,1)==offer)
	assert(g.assay.settle(g,offer) and not g.quality.carrying(id))
	assert(g.quality.certificates[id].finish==2)
	# Every distinct mineral mesh must have a reachable area on the fixed camera.
	g.save_path = ""
	g.quality.exhibits.clear()
	var forms = 0
	for mineral in g.assay.FEED:
		var seen = {}
		for depth in range(1,501):
			var pos = Vector3i(mineral%13-6,-depth,int(mineral/13)-6)
			var form = g.deposits.natural_form(mineral,pos)
			if seen.has(form): continue
			seen[form] = true
			var number = g.assay.serial(pos)
			var tag = number*g.assay.STRIDE
			g.quality.register(g.deposits.world_seed,mineral,0,tag)
			g.quality.add(mineral,0,g.quality.bag,tag)
			g.bag.append(mineral)
			m.certificates.selected = number
			m.show_page(m.LAPIDARY)
			var sample = m.certificates.bench
			assert(sample.area>0)
			sweep(sample)
			assert(sample.ready_for_next)
			sample.next.pressed.emit()
			sweep(sample)
			assert(sample.stage==2)
			g.quality.take(g.bag,mineral)
			forms += 1
			if seen.size()==g.deposits.FORMS: break
		assert(seen.size()==g.deposits.FORMS)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("LAPIDARY PASS ",forms)
	quit()
