extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var art = preload("res://freight_art.gd").new()
	var path = preload("res://rail_path.gd").new()
	path.plan(Vector3.ZERO,Vector3(0,-2,-10),Vector3(2,-1,-5))
	assert(path.valid)
	var track = Node3D.new()
	root.add_child(track)
	art.track(track,path)
	assert(track.get_child_count()==5)
	var count = 0
	for group in track.get_children():
		assert(group is MultiMeshInstance3D and group.material_override)
		var batch = group.multimesh
		count += batch.instance_count
		for i in batch.instance_count:
			var pose = batch.get_instance_transform(i)
			assert(pose.is_finite() and pose.basis.determinant()>0)
	print("Track pieces ",count," grouped into ",track.get_child_count())
	var tool = preload("res://equipment.gd").new()
	root.add_child(tool)
	tool.equip(1)
	var mesh = tool.sleeve.get_child(0).mesh
	assert(mesh==tool.left_sleeve.get_child(0).mesh)
	var arrays = mesh.surface_get_arrays(0)
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var p = arrays[Mesh.ARRAY_VERTEX][i]
		assert(arrays[Mesh.ARRAY_NORMAL][i].dot(Vector3(p.x,0,p.z))>0)
	assert(tool.blades[1].get_shader_parameter("timber") is Texture2D)
	tool.free()
	track.free()
	print("POLISH PASS")
	quit()
