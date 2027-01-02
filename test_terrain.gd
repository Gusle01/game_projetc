extends SceneTree

func _initialize():
	run.call_deferred()

func triangles(terrain):
	var result = {}
	for index in terrain.sections:
		var mesh = terrain.sections[index][0].mesh
		if not mesh: continue
		var arrays = mesh.surface_get_arrays(0)
		var vertices = PackedVector3Array()
		for id in arrays[Mesh.ARRAY_INDEX]: vertices.append(arrays[Mesh.ARRAY_VERTEX][id])
		var collision = terrain.sections[index][1].shape.get_faces()
		assert(vertices==collision)
		for i in range(0,vertices.size(),3):
			var tri = [vertices[i],vertices[i+1],vertices[i+2]]
			result[tri] = result.get(tri,0)+1
	return result

func run():
	var t = load("res://terrain.gd").new()
	root.add_child(t)
	t.rebuild()
	t.protected_cells[Vector3i(0,-8,0)] = true
	var rng = RandomNumberGenerator.new()
	rng.seed = 37312
	for i in 120:
		var p = Vector3(rng.randf_range(-6,6),-rng.randf_range(0,26),rng.randf_range(-6,6))
		t.excavate(p,rng.randf_range(0.85,2.54))
		if i%30==29:
			var previous = triangles(t)
			t.rebuild()
			assert(triangles(t)==previous)
	assert(t.solid(Vector3i(0,-8,0)))
	assert(t.excavate(Vector3(0,-t.LIMIT-5,0),2.54).is_empty())
	print("TERRAIN PASS")
	quit()
