extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://cert_%d_%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.started = true
	var d = g.deposits
	var q = g.quality
	var total = Vector2i.ZERO
	var ids = []
	for cell in [Vector3i(-6,-15,6),Vector3i(6,-500,-6)]:
		d.ores[cell] = 0
		var stone = d.release(cell,0,d.graded(0,2,cell),Vector3(0,4,4),2,2)
		stone.clean_to(1.0)
		var tag = stone.appraisal(d.world_seed)
		assert(g.assay.source(tag)==cell)
		var id = g.assay.serial(cell)
		ids.append(id)
		g.collect_item(cell)
		var lot = g.assay.sample(d.world_seed,0,2,cell)
		assert(q.certificates[id].lot==lot)
		total += lot
	var offer = g.assay.quote(g,0,1)
	assert(offer.mass==total.x and offer.valuable==total.y)
	assert(is_equal_approx(g.haul.ore_weight(),total.x*0.001))
	var a = q.certificates[ids[0]].lot
	var b = q.certificates[ids[1]].lot
	assert(q.certificates[q.champions[0].mass].lot.x==maxi(a.x,b.x))
	assert(q.champions[0].purity==(ids[0] if a.y*b.x>=b.y*a.x else ids[1]))
	var m = g.menu
	m.show_page(-1)
	m.examine(0)
	var first = m.field_sample.caption.text
	m.field_sample.cycle(1)
	assert(first!=m.field_sample.caption.text)
	var original = q.tag_at(0,2)
	var portion = g.assay.split(g,0)
	assert(portion.tag==original and portion.raw==q.certificates[int(original/g.assay.STRIDE)].lot)
	var w = g.workshop
	w.freight = 1
	assert(w.transfer(0,false,true)==2 and w.transfer(0,true,true)==2)
	assert(q.tag_at(0,2)==original and g.assay.quote(g,0,1)==offer)
	var building = g.building
	building.selected = Vector3i(1,-12,1)
	building.placed[building.selected] = {"kind":3,"items":[]}
	building.transfer(0,true)
	assert(g.bag.count(0)==1)
	building.transfer(0,false)
	building.placed.erase(building.selected)
	assert(q.tag_at(0,2)==original and g.assay.quote(g,0,1)==offer)
	m.discard_one(0)
	var key = d.next_id-1
	assert(d.loose[key].appraisal(d.world_seed)==original)
	g.collect_item(key)
	assert(q.certificates.size()==2 and q.tag_at(0,2)==original)
	m.dismiss()
	g.lodge.enter()
	m.show_page(m.CERTIFICATES)
	m.certificates.choose(ids[0])
	m.certificates.pin()
	assert(q.exhibits[0]==ids[0])
	m.dismiss()
	m.dismiss()
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.quality.exhibits[0]==ids[0] and g.quality.certificates.size()==2)
	assert(g.assay.quote(g,0,1).mass==total.x)
	assert(g.assay.settle(g,g.assay.quote(g,0,1)))
	g.lodge.refresh_gallery()
	assert(not g.bag.has(0) and g.quality.certificates.size()==2 and g.lodge.gallery.exhibited.size()>=1)
	var replica = g.deposits.graded(0,2,g.assay.source(g.quality.certificates[ids[0]].tag))
	assert(g.lodge.gallery.exhibited[0].mesh==replica.mesh)
	replica.free()
	g.menu.show_page(g.menu.CERTIFICATES)
	g.menu.certificates.choose(ids[0])
	g.menu.certificates.pin()
	assert(g.quality.exhibits.is_empty())
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("CERTIFICATES PASS")
	quit()
