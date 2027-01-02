extends SceneTree

func _initialize():
	var head = preload("res://pick_head.gd")
	var cover = preload("res://motor_cover.gd")
	var pick = head.build()
	assert(pick==head.build())
	var bounds = pick.get_aabb()
	assert(is_equal_approx(bounds.position.x,-0.284))
	assert(is_equal_approx(bounds.end.x,0.325))
	assert(cover.build(true)!=cover.build(false))
	for solar in [false,true]:
		var motor = cover.build(solar)
		assert(motor==cover.build(solar))
		assert(motor.get_surface_count()==1)
		var box = motor.get_aabb()
		assert(box.end.y<0.1 and box.position.y> -0.27)
		assert(box.size.x<0.26)
		assert(motor.surface_get_array_index_len(0)<7200)
		assert(motor.surface_get_arrays(0)[Mesh.ARRAY_COLOR].size()==motor.surface_get_array_len(0))
	for mesh in [pick,cover.build(false),cover.build(true)]:
		var arrays = mesh.surface_get_arrays(0)
		for normal in arrays[Mesh.ARRAY_NORMAL]:
			assert(normal.is_finite() and normal.length()>0.99)
		var v = mesh.get_faces()
		for i in range(0,v.size(),3):
			var cross = (v[i+1]-v[i]).cross(v[i+2]-v[i])
			assert(cross.is_finite() and cross.length_squared()>1e-16)
		print("triangles ",v.size()/3)
	print("TOOL GEOMETRY PASS")
	quit()
