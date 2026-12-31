extends SceneTree

# The seven poses share vertex order. Pack four digits into COLOR,
# and the little finger and joint progression into UV.
func _initialize():
	var file = FileAccess.open("res://.tools/mh/fingers.bin",FileAccess.READ)
	if not file or file.get_length()!=6627*24:
		push_error("Run finger_weights.py in .tools/mh first")
		quit(1)
		return
	var colors = PackedColorArray()
	var uv = PackedVector2Array()
	while file.get_position()<file.get_length():
		colors.append(Color(file.get_float(),file.get_float(),file.get_float(),file.get_float()))
		uv.append(Vector2(file.get_float(),file.get_float()))
	var topology
	for key in ["spade_glove","pick_glove","drill_glove","spade_support","pick_support","drill_support","barrow_grip"]:
		var path = "res://workshop/"+key+".res"
		var arrays = load(path).surface_get_arrays(0)
		assert(arrays[Mesh.ARRAY_VERTEX].size()==colors.size())
		if topology==null: topology = arrays[Mesh.ARRAY_INDEX]
		assert(topology==arrays[Mesh.ARRAY_INDEX])
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var err = ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
		assert(err==OK)
	print("Finger weights baked ",colors.size())
	quit()
