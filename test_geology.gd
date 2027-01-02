extends SceneTree

func _initialize(): run.call_deferred()

func inspect(t):
	var result = {}
	for index in t.sections:
		var mesh = t.sections[index][0].mesh
		if mesh==null: continue
		var arrays = mesh.surface_get_arrays(0)
		var v = arrays[Mesh.ARRAY_VERTEX]
		var n = arrays[Mesh.ARRAY_NORMAL]
		var c = arrays[Mesh.ARRAY_COLOR]
		var collision = t.sections[index][1].shape.get_faces()
		var indices = arrays[Mesh.ARRAY_INDEX]
		assert(indices.size()==collision.size() and v.size()<indices.size())
		for j in indices.size():
			var i = indices[j]
			assert(v[i]==collision[j])
			assert(n[i].is_normalized())
			var key = [v[i],n[i],c[i]]
			result[key] = result.get(key,0)+1
	return result

func run():
	var scene = load("res://main.tscn")
	var path = "user://geology_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var t = g.terrain
	var texture = t.mat.get_shader_parameter("geology")
	assert(texture.get_size()==Vector2(512,512) and texture.get_image().has_mipmaps())
	g.steel = true
	g.equip(1)
	for y in range(0,-21,-1): g.dig(Vector3(0,y,4))
	for x in range(-4,5):
		for y in [-7,-8,-16]: g.dig(Vector3(x,y,3))
	assert(t.attributes.size()<=t.points.size() and t.gradients.size()==t.points.size())
	assert(g.tool.blades.size()==2 and g.tool.blades[0].get_shader_parameter("buildup")>0.8)
	var previous = inspect(t)
	t.rebuild()
	assert(previous==inspect(t))
	g.village.update(0.56)
	g.atmosphere.update(0)
	assert(t.mat.get_shader_parameter("rain")==1.0)
	g.player.position = Vector3(0,-15,4)
	g.atmosphere.update(0)
	assert(g.atmosphere.dust.mesh.material.get_shader_parameter("lamp_power")==1.0)
	g.atmosphere.toggle()
	assert(g.atmosphere.dust.mesh.material.get_shader_parameter("lamp_power")==0.0)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.resumed and not g.atmosphere.enabled)
	assert(previous==inspect(g.terrain))
	g.free()
	DirAccess.remove_absolute(path)
	print("GEOLOGY PASS")
	quit()
