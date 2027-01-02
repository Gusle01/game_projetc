extends SceneTree

func _initialize(): run.call_deferred()

func total(h):
	var v = h.cargo
	for item in h.state().entries: v += item[1]
	return v

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var h = g.haul
	h.set_physics_process(false)
	for i in 4: await physics_frame
	g.tool.reduced = true
	var dry = Vector3(-2,0.5,2)
	var wet = Vector3(2,0.5,2)
	h.add_pile(dry,Vector2i(8,0))
	h.add_pile(wet,Vector2i(8,0),1.0,Vector3(0.4,1,0).normalized())
	assert(h.models[dry].scale.x>h.models[wet].scale.x)
	assert(h.models[dry].scale.y<h.models[wet].scale.y)
	assert(h.models[wet].basis.y.x>0.01 and h.models[wet].mesh==h.models[dry].mesh)
	h.add_pile(wet,Vector2i(8,1),0.0)
	assert(is_equal_approx(h.dampness[wet],0.5))
	h.load_cart(Vector2i(4,0),1.0)
	var kg = h.kilograms()
	h.load_cart(Vector2i(4,0),0.0)
	assert(is_equal_approx(h.cargo_wet,0.5) and h.kilograms()<2*kg)
	var r = g.rail
	r.make_barrow()
	var fill = r.barrow.fill
	assert(fill.mesh.get_surface_count()==1 and fill.position.y<0.59)
	var height = fill.scale.y
	h.load_cart(Vector2i(0,4),0)
	r._physics_process(0.016)
	assert(fill.scale.y>height and is_equal_approx(h.cargo_wet,0.5))
	var saved = h.state()
	var expected = total(h)
	h.remove_pile(wet)
	h.remove_pile(dry)
	h.cargo = Vector2i.ZERO
	assert(h.cargo_wet==0)
	h.restore(saved)
	assert(is_equal_approx(h.cargo_wet,0.5))
	h._physics_process(0.016)
	h._physics_process(0.016)
	assert(total(h)==expected)
	assert(h.dampness.values().has(0.5))
	h.restore({"entries":[[dry,Vector2i(1,0)]]})
	assert(h.pending.back()[2]==0)
	for i in 70: h.ready_to_settle.append([Vector3(i*0.03,1,2),Vector2i(1,2),0.6])
	var before = total(h)
	h.settle()
	assert(h.ready_to_settle.size()==70-h.FLOOR_BUDGET and total(h)==before)
	while not h.ready_to_settle.is_empty(): h.settle()
	assert(total(h)==before)
	for i in 120: h.ready_to_settle.append([dry,Vector2i(1,0),0.5])
	before = total(h)
	h.settle()
	assert(h.ready_to_settle.is_empty() and total(h)==before)
	g.free()
	print("SPOIL PASS")
	quit()
