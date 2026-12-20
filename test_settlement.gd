extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var actors = g.guide.actors.duplicate()
	for node in g.get_children():
		if node.get_script()==preload("res://character.gd"): actors.append(node)
	assert(actors.size()==8)
	for actor in actors:
		var rig = actor.rig
		var mesh = actor.model.mesh
		assert(rig.get_bone_count()==11 and actor.model.skin.get_bind_count()==11)
		assert(rig.get_bone_parent(actor.JAW)==actor.HEAD)
		assert(rig.get_bone_parent(actor.LEFT_ELBOW)==actor.LEFT)
		assert(mesh.get_surface_count()==6 and mesh.surface_get_array_len(0)>4000)
		assert(mesh.surface_get_material(0).albedo_texture.get_width()==1024)
		var bones = mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
		var weights = mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
		var active = {}
		for j in weights.size():
			if weights[j]>0.01: active[bones[j]] = true
		for j in [actor.HEAD,actor.JAW,actor.UPPER_LIDS,actor.LOWER_LIDS,actor.LEFT,actor.RIGHT]:
			assert(active.has(j))
		var eye_level = rig.get_bone_global_rest(actor.HEAD).origin.y
		assert(eye_level>1.5 and eye_level<1.8)
		actor.speak(1)
		actor.gesture = 0.5
		actor.pose(1,0.2,0.02,1,1)
		assert(not rig.get_bone_pose_rotation(actor.JAW).is_equal_approx(Quaternion.IDENTITY))
		assert(rig.get_bone_pose_position(actor.UPPER_LIDS).y<0)
		var elbow = rig.get_bone_pose_rotation(actor.LEFT_ELBOW)
		actor.rest()
		assert(not elbow.is_equal_approx(rig.get_bone_pose_rotation(actor.LEFT_ELBOW)))
		assert(rig.get_bone_pose_rotation(actor.JAW).is_equal_approx(Quaternion.IDENTITY))
	assert(g.village.ENTRY.get_item_list().size()==3)
	assert(g.village.bulbs.size()==2)
	var kit = g.village.kit
	assert(kit.KIT.get_item_list().size()==23)
	assert(g.village.has_node("MinersLodge/Roof_RoundTiles_6x8"))
	var day_glass = kit.glass_material.emission
	g.village.update(0.87)
	assert(kit.glass_material.emission!=day_glass)
	for node in g.village.get_node("MinersLodge").find_children("*","MeshInstance3D",true,false):
		assert(node.mesh!=null)
	for i in g.shops.size():
		var top = g.village.crowns[i]
		var tiles = []
		for node in top.get_children():
			if node is MeshInstance3D and node.material_override==g.SLATE:
				tiles.append(node)
		assert(tiles.size()==2 and tiles[0].rotation.z*tiles[1].rotation.z<0)
		var before = tiles[0].global_position
		var counter = g.shops[i]
		g.lodge.extend_shop(i)
		assert(tiles[0].global_position.is_equal_approx(before+Vector3.UP*1.3))
		assert(g.shops[i]==counter)
		var loft = g.village.get_node("ShopLoft%d" % i)
		assert(loft.has_node("Balcony_Cross_Straight"))
		g.player.position = counter+Vector3.BACK*2.53
		assert(g.nearby()==i)
	g.free()
	for i in 6: await process_frame
	print("SETTLEMENT PASS")
	quit()
