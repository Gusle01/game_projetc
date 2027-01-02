extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = Vector3(1.35,0.5,4)
	for i in 4: await physics_frame
	g.rail.toggle()
	g.rail.park()
	g.player.position.x = 0
	g.camera.rotation.x = -1.16
	var h = g.haul
	assert(h.cart_target()!=null)
	var dt = 1.0/60
	for i in 135:
		g.swing = maxf(0,g.swing-dt/g.stroke_time)
		g.strike.advance(g,dt,i==0)
		g.tool.animate(dt,g.swing,0)
		if not h.airborne.is_empty():
			assert(h.airborne[0].cart and g.tool.cart_side==1)
			assert(h.state().entries.size()==1)
		await physics_frame
	assert(h.cargo.x>0 and h.piles.is_empty())
	var before = h.cargo.x
	g.tool.reduced = true
	h.collect_cut([Vector3i(0,0,3)],Vector3(0,0,3),true)
	h.release_load()
	assert(h.cargo.x==before+1 and h.airborne.is_empty())
	g.tool.reduced = false
	g.player.rotation.y = PI
	assert(h.cart_target()==null)
	g.player.rotation.y = 0
	var dest = h.cart_target()
	h.cargo = Vector2i(11,0)
	h.catch_load(dest,Vector2i(3,1),Vector3.ZERO)
	assert(h.cargo.x==12 and h.pending.back()[1]==Vector2i(2,1))
	assert(h.cart_target()==null)
	g.rail.parked = false
	h.cargo = Vector2i.ZERO
	h.catch_load(dest,Vector2i(2,0),Vector3.ZERO)
	assert(h.cargo.x==0 and h.pending.back()[1].x==2)
	var ore = g.deposits.drop(2,Vector3(0,2,0),3)
	assert(roundi(ore.mass*1000)==g.deposits.grams(2,3))
	var hull = ore.get_child(0).shape
	assert(hull is ConvexPolygonShape3D)
	for point in ore.model.transform*ore.model.mesh.get_faces():
		assert(hull.points.has(point))
	g.bag = [2,2]
	g.quality.add(2,3)
	var grams = g.deposits.grams(2,0)+g.deposits.grams(2,3)
	assert(roundi(h.ore_weight()*1000)==grams)
	g.quality.bag[2][0] = 4
	assert(roundi(h.ore_weight()*1000)==g.deposits.grams(2,0)+g.deposits.grams(2,4))
	g.quality.take(g.bag,2,true)
	assert(roundi(h.ore_weight()*1000)==g.deposits.grams(2,0))
	g.free()
	print("LOADING PASS")
	quit()
