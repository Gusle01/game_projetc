extends RefCounted

# Only collect direct, static primitives. Separate small patches so distant
# storefronts can still be culled and each roof moves with its own upgrade.
static func combine(parent):
	var patches = {}
	for node in parent.get_children():
		if not node is MeshInstance3D or node.get_child_count()!=0: continue
		if not node.mesh is BoxMesh and not node.mesh is SphereMesh: continue
		var mat = node.material_override
		if not mat is StandardMaterial3D or mat.emission_enabled: continue
		var key = Vector3i(roundi(node.position.x/4),int(node.mesh is SphereMesh),roundi(node.position.z/4))
		if not patches.has(key): patches[key] = []
		patches[key].append(node)
	for key in patches:
		var nodes = patches[key]
		if nodes.size()<3: continue
		var group = MultiMeshInstance3D.new()
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = nodes[0].mesh if key.y else BoxMesh.new()
		batch.instance_count = nodes.size()
		var paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = nodes[0].material_override.roughness
		for i in nodes.size():
			var node = nodes[i]
			var pose = node.transform
			if node.mesh is BoxMesh: pose = pose.scaled_local(node.mesh.size)
			batch.set_instance_transform(i,pose)
			batch.set_instance_color(i,node.material_override.albedo_color)
			node.free()
		group.multimesh = batch
		group.material_override = paint
		parent.add_child(group)
