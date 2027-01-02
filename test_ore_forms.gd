extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var d = g.deposits
	var t = g.terrain
	for kind in d.Assay.FEED:
		var forms = {}
		for i in 80:
			var cell = Vector3i(i%9-4,-12-i,0)
			var form = d.natural_form(kind,cell)
			if forms.has(form): continue
			var a = d.graded(kind,1,cell)
			var b = d.graded(kind,3,cell)
			assert(a.mesh==b.mesh and a.mesh not in forms.values())
			assert(a.mesh.get_faces().size()>0)
			for v in a.mesh.get_faces(): assert(v.is_finite())
			var lot = d.Assay.sample(d.world_seed,kind,1,cell)
			assert(is_equal_approx(a.material_override.get_shader_parameter("purity"),float(lot.y)/lot.x))
			forms[form] = a.mesh
			a.free()
			b.free()
			if forms.size()==d.FORMS: break
		assert(forms.size()==d.FORMS)
	var p = Vector3i(0,-17,0)
	d.ores[p] = 2
	t.holes[p+Vector3i.BACK] = true
	t.holes.erase(p)
	d.reveal([p+Vector3i.BACK])
	var raw = d.visible_ores[p]
	var shell = raw.get_instance_shader_parameter("matrix_cover")
	assert(shell>0)
	t.fractures[p] = {"fraction":0.65}
	d.expose_cluster(p)
	assert(raw.get_instance_shader_parameter("matrix_cover")<shell)
	t.fractures.erase(p)
	t.holes[p] = true
	d.reveal([p])
	var piece = d.loose[p]
	assert(piece.model==raw and raw.get_instance_shader_parameter("matrix_cover")==0.0)
	var original = raw.mesh
	var collision = piece.get_child(0).shape
	var saved = {p:piece.state()}
	d.take(p)
	d.collected.erase(p)
	d.restore_drops(saved)
	assert(d.loose[p].model.mesh==original and d.loose[p].get_child(0).shape==collision)
	var expected = d.loose[p].model.transform*original.get_faces()
	var actual = collision.points
	for point in expected: assert(point in actual)
	print("ORE FORMS PASS ",d.natural_meshes.size())
	g.free()
	quit()
