extends SceneTree
func _initialize(): run.call_deferred()

func sample(t,drilled,fraction):
	var cell = Vector3i(0,-16,0)
	var mark = {"point":Vector3(cell),"normal":Vector3.BACK,"travel":Vector3.RIGHT,
		"drilled":drilled,"fraction":fraction}
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	for offset in [Vector3.ZERO,Vector3(0,0.14,0),Vector3(0.17,-0.02,0),Vector3(0.43,0,0)]:
		vertices.append(mark.point+offset)
		normals.append(Vector3.BACK)
		colors.append(Color.GRAY)
	var detail = preload("res://cut_detail.gd").new()
	detail.refine({cell:mark},t.section(cell.y),t,vertices,normals,colors,PackedInt32Array(),PackedInt32Array())
	for n in normals: assert(n.is_normalized())
	return vertices

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	for drill in [true,false]:
		var early = sample(g.terrain,drill,0.25)
		var late = sample(g.terrain,drill,0.75)
		assert(late==sample(g.terrain,drill,0.75))
		assert(late[3]==early[3] and late[3].z==0)
		assert(late[0].z<early[0].z)
		var target = 1 if drill else 2
		assert(late[target].z<early[target].z-0.035)
		assert(late[0].z>= -0.191)
	var d = g.deposits
	assert(d.crystal(4).get_faces().size()>d.crystal(2).get_faces().size())
	assert(d.crystal(44).get_aabb().size.z<d.crystal(2).get_aabb().size.z)
	# Force a stale luminous layer, independent of the random mine layout.
	var key = Vector3i(0,-600,0)
	var node = Node3D.new()
	d.add_child(node)
	node.position = Vector3(key)
	d.crystal_layers[key.y] = {key:node}
	d.ores[key] = d.LUMINOUS[0]
	d.illuminate(Vector3(key))
	assert(d.pool[0].visible)
	d.ores.erase(key)
	d.illuminate(Vector3(key))
	assert(not d.pool[0].visible)
	g.free()
	print("STAGED CUT PASS")
	quit()
