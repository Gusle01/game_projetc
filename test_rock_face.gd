extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.forge.service.parts[1] = 4
	g.equip(1)
	var t = g.terrain
	# Compare two samples at the same position along the stroke.
	# Only the first lies on a branch of the split.
	var flat = Vector3i(0,-20,0)
	var site = {"point":Vector3(flat),"normal":Vector3.BACK,"travel":Vector3.RIGHT,
		"drilled":false,"fraction":0.75}
	var detail = preload("res://cut_detail.gd").new()
	var split = 0.022*sin(27.0*0.25)+0.24*0.25
	var samples = PackedVector3Array([site.point+Vector3(0.25,split,0),site.point+Vector3(0.25,0.24,0)])
	var normals = PackedVector3Array([Vector3.BACK,Vector3.BACK])
	var colors = PackedColorArray([Color.WHITE,Color.WHITE])
	var bands = PackedInt32Array([0,0])
	t.ores[flat] = 44
	detail.refine({flat:site},t.section(flat.y),t,samples,normals,colors,bands,PackedInt32Array())
	assert(samples[0].z< -0.025 and samples[1].z==0)
	assert(colors[0].r<colors[1].r and bands[0]!=0 and bands[1]==0)
	assert(not site.has("mineral"))
	var d = g.deposits
	var cell = Vector3i(0,-16,0)
	for x in range(-2,3):
		for y in range(-18,-13):
			for z in range(-1,4):
				var key = Vector3i(x,y,z)
				if z>0: t.holes[key] = true
				else: t.holes.erase(key)
	t.ores[cell] = 44
	d.veins.members[cell] = 44
	t.rebuild()
	d.reveal([cell+Vector3i.BACK])
	for i in 3: await physics_frame
	var space = g.get_world_3d().direct_space_state
	var ray = PhysicsRayQueryParameters3D.create(Vector3(cell)+Vector3.BACK*2,Vector3(cell),1)
	var last = space.intersect_ray(ray).position
	var crystal = d.visible_ores[cell]
	var size = crystal.scale.x
	var full = crystal.get_meta("full_size")
	var grain
	for step in 3:
		g.camera.rotation.z = 0.31*step
		assert(g.strike.chip(g,cell,3,last-Vector3.BACK*0.35,Vector3.BACK))
		if step==0: grain = t.fractures[cell].travel
		assert(t.fractures[cell].travel.is_equal_approx(grain))
		assert(crystal.scale.x>size and crystal.scale.x<=full.x)
		size = crystal.scale.x
		d.expose_cluster(cell)
		assert(is_equal_approx(size,crystal.scale.x))
		for i in 3: await physics_frame
		var hit = space.intersect_ray(ray)
		assert(hit.collider==t and hit.position.z<last.z-0.02)
		last = hit.position
		assert(t.solid(cell) and t.fractures[cell].history.is_empty())
	t.rebuild()
	for i in 3: await physics_frame
	assert(space.intersect_ray(ray).position.distance_to(last)<0.001)
	t.holes[cell] = true
	d.reveal([cell])
	var piece = d.loose[cell]
	assert(not piece.model.has_meta("full_size"))
	assert(piece.model.scale.is_equal_approx(full))
	assert(full.is_equal_approx(Vector3.ONE*d.Quality.SIZES[piece.grade]*d.specimen_scale(d.mass_band(44,piece.grade,cell))))
	var fx = g.mining
	for layer in [2,5]:
		fx.scatter(Vector3(2,0.56,3),Vector3.UP,layer,Color.GRAY)
	assert(fx.chips[0].size<fx.chips[4].size)
	for chip in fx.chips:
		chip.size = 1.0
		chip.velocity = Vector3(1,-4,0)
	fx._physics_process(1.0/60)
	assert(fx.chips[0].velocity.y>fx.chips[4].velocity.y)
	assert(fx.chips[0].dusted and fx.chips[4].dusted)
	g.free()
	print("ROCK FACE PASS")
	quit()
