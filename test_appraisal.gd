extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://appraisal_%d.save"%Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var a = g.assay
	var lot = Vector2i(850,400)
	assert(a.premium(lot,2)>a.premium(lot,0) and a.premium(lot,0)>a.premium(lot,1))
	assert(a.premium(Vector2i(1360,640),0)>a.premium(lot,0))
	assert(a.premium(Vector2i(850,680),0)>a.premium(lot,0))
	var q = g.quality
	var pos = g.player.position
	for grade in [0,2]:
		var piece = g.deposits.drop(0,pos,grade,2)
		piece.clean_to(0.99)
		assert(piece.appraisal(g.deposits.world_seed)==2)
		piece.clean_to(1.0)
		g.collect_item(piece.pickup_key)
	g.bag.append(0)
	q.take(g.bag,0)
	assert(q.tag_at(0,0)>=3)
	g.bag.append(0)
	var base = q.value(0,0)
	var fine = q.assessed(0,2,q.tag_at(0,2))
	var common = q.assessed(0,0,q.tag_at(0,0))
	assert(common>base and fine>q.value(0,2))
	assert(g.total()==fine+common+base and g.total(null,true)==common+base)
	g.trade(0,1,true)
	assert(g.cash==common+base and g.total()==fine and q.tag_at(0,0)==0)
	g.workshop.freight = 1
	g.player.position.y = -5
	assert(g.workshop.send()==1 and g.workshop.quote()==fine)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.workshop.quote()==fine)
	g.player.position.y = 0.5
	g.workshop.withdraw()
	assert(g.total()==fine)
	g.menu.show_page(-1)
	g.menu.discard_one(0)
	var id = g.deposits.next_id-1
	var dropped = g.deposits.loose[id]
	assert(dropped.cut==2 and dropped.brushed==1)
	g.collect_item(id)
	assert(g.total()==fine)
	g.trade(0)
	assert(g.cash==common+base+fine and g.quality.specimens.is_empty())
	g.free()
	DirAccess.remove_absolute(path)
	print("APPRAISAL PASS")
	quit()
