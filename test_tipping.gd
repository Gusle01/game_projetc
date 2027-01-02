extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = Vector3(0,0.55,4)
	g.steel = true
	for i in 4: await physics_frame
	g.equip(1)
	var tool = g.tool
	assert(tool.basis.determinant()<0 and tool.grip.position.x>0)
	var target = g.camera.to_global(Vector3(0.12,0,-2))
	tool.track_contact(target,Vector3.BACK)
	tool.embedded = true
	tool.animate(0.016,1,0)
	var tip = g.camera.to_local(tool.grip.to_global(tool.POINT))
	assert(tip.normalized().distance_to(Vector3(0.12,0,-2).normalized())<0.001)
	tool.animate(0.016,0.86,0)
	assert(g.camera.to_local(tool.grip.to_global(tool.POINT)).z<tip.z)
	g.equip(0)
	assert(tool.basis.determinant()>0)
	var r = g.rail
	var h = g.haul
	var amount = Vector2i(4,6)
	h.cargo = amount
	r.toggle()
	var body = r.barrow.body
	var start = body.transform
	h.use()
	assert(r.tipping)
	r.advance(0.4*r.tip_duration)
	assert(r.state().park==start and h.cargo==amount)
	assert((body.transform*r.AXLE).is_equal_approx(start*r.AXLE))
	assert(body.basis.z.y>0.5)
	r.park()
	assert(not r.tipping and body.transform==start and h.cargo==amount)
	r.toggle()
	h.use()
	for i in 100: r.advance(1.0/60)
	assert(not r.tipping and h.cargo==Vector2i.ZERO)
	assert(h.piles.values()==[amount] and body.transform==start)
	tool.reduced = true
	h.cargo = amount
	r.tip()
	assert(not r.tipping and h.piles.values()==[amount*2])
	g.free()
	print("TIPPING PASS")
	quit()
