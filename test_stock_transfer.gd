extends SceneTree

const Loc = preload("res://locales.gd")

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://stock_transfer_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var m = g.menu
	var w = g.workshop
	var q = g.quality
	g.bag = [0,0,0,1,2,6,13,29]
	q.add(0,2)
	q.add(0,4)
	m.show_page(-1)
	m.inventory[2].star.pressed.emit()
	assert(m.inventory[0].kind==2 and not g.held.has(2))
	m.examine(0)
	var sample = m.field_sample
	for part in sample.view.vp.find_children("*","MeshInstance3D",true,false):
		assert(part.mesh not in g.tool.GRIPS)
	assert(sample.view.pivot.position==Vector3.ZERO)
	assert(sample.view.finish.get_shader_parameter("grade")==4.0)
	var mass = sample.reading.text
	sample.cycle(1)
	assert(sample.reading.text!=mass and sample.view.finish.get_shader_parameter("grade")==2.0)
	assert(q.bag[0]==[2,4] and g.bag.count(0)==3)
	assert(w.transfer(0,false,true)==0)
	w.freight = 1
	g.player.position.y = -5
	assert(w.transfer(0,false,true)==0)
	g.home()
	for k in [6,13,29]: assert(w.transferable(k,false)==0)
	g.lodge.tracked = 0
	assert(w.transferable(0,false)==1 and w.transferable(1,false)==0)
	g.lodge.tracked = -1
	g.held[0] = true
	assert(w.transfer(0,false,true)==0)
	g.held.clear()
	w.cargo = [1]
	assert(w.transfer(0,false,false)==1 and q.cargo==[0,4])
	assert(w.transfer(0,false,true)==2 and q.cargo==[0,4,2,0])
	assert(w.transfer(0,true,false)==1 and q.bag[0]==[4] and q.cargo==[0,2,0])
	g.held[0] = true
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	w = g.workshop
	q = g.quality
	m = g.menu
	assert(g.favorites.has(2) and g.held.has(0) and q.cargo==[0,2,0])
	g.home()
	var cash = g.cash
	var value = w.quote()
	assert(value==g.social.sale(q.market(1,g.Catalog.VALUES[1])))
	w.sell()
	assert(g.cash==cash+value and w.cargo==[0,0] and q.cargo==[2,0])
	g.capacity = g.bag.size()+1
	assert(w.transfer(0,true,true)==1 and q.bag[0]==[2,4])
	assert(w.transfer(0,true,true)==0)
	g.held.clear()
	w.cargo.resize(15)
	w.cargo.fill(1)
	assert(w.transfer(0,false,true)==1 and w.cargo.size()==16 and q.cargo.back()==4)
	assert(w.transfer(0,false,true)==0)
	g.bag = range(g.LOOT.size())
	g.bag.append(0)
	g.capacity = g.bag.size()
	for k in g.bag:
		m.show_page(-1)
		m.examine(k)
		assert(m.field_sample.view)
	for code in Loc.LANGUAGES:
		Loc.select(code)
		m.show_page(-1)
		m.examine(0)
		for frame in 5: await process_frame
		assert(m.field_sample.get_global_rect().position.x>=0 and m.card.get_global_rect().end.x<=1280)
		assert(m.field_sample.get_global_rect().end.y<=720 and m.field_sample.counts.size()==2)
		m.workbench.open(m,2)
		for frame in 5: await process_frame
		assert(m.workbench.transfer.visible and m.card.get_global_rect().end.x<=1280)
		m.workbench.transfer.select(true)
		m.workbench.transfer.move_stock(1,true)
		assert(w.cargo.size()==16)
	g.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("STOCK TRANSFER PASS")
	quit()
