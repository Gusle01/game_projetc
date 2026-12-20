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
		assert(actor.eyes.size()==2 and actor.arms.size()==2)
		assert(is_instance_valid(actor.mouth) and actor.mouth.get_parent()==actor.head)
		actor.speak(1)
		actor.rest()
		assert(actor.head.position.y>1.5 and actor.head.position.y<1.8)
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
	g.free()
	for i in 6: await process_frame
	print("SETTLEMENT PASS")
	quit()
