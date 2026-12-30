extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.drill = true
	g.equip(2)
	g.tool.reduced = false
	var t = g.terrain
	var cell = Vector3i(2,0,3)
	t.rebuild()
	for i in 3: await physics_frame
	var space = g.get_world_3d().direct_space_state
	var ray = PhysicsRayQueryParameters3D.create(Vector3(cell)+Vector3.UP*2,Vector3(cell),1)
	var before = space.intersect_ray(ray)
	assert(before.collider==t)
	assert(g.strike.chip(g,cell,2,before.position-Vector3.UP*0.35,Vector3.UP))
	for i in 3: await physics_frame
	var after = space.intersect_ray(ray)
	assert(before.position.y-after.position.y>0.13 and t.solid(cell))
	var edge = Vector3.RIGHT*0.28
	ray.from += edge
	ray.to += edge
	assert(space.intersect_ray(ray).position.y-after.position.y>0.09)
	t.rebuild()
	for i in 3: await physics_frame
	ray.from -= edge
	ray.to -= edge
	assert(space.intersect_ray(ray).position.distance_to(after.position)<0.001)
	# Older cuts carry only damage, location and normal. Mix both generations
	# in one save and verify the new recess still collides after loading.
	var old = Vector3i(-2,0,3)
	t.fractures[old] = {"point":Vector3(old)+Vector3.UP*0.5,"damage":1,"normal":Vector3.UP,"fraction":0.5}
	var path = "user://cut_detail_%d.save"%Time.get_ticks_usec()
	g.save_path = path
	assert(g.SaveData.write(g))
	g.free()
	g = load("res://main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	for i in 3: await physics_frame
	t = g.terrain
	space = g.get_world_3d().direct_space_state
	assert(t.fractures[cell].drilled and t.fractures[old].damage==1)
	assert(space.intersect_ray(ray).position.distance_to(after.position)<0.001)
	g.save_path = ""
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	var frame = g.Rules.cut_frame(1,Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)
	assert((frame*Vector3.FORWARD).length()<(frame*Vector3.RIGHT).length())
	g.tool.contact(Color.BROWN,0.85)
	assert(g.tool.left_glove.get_shader_parameter("smear")>0.8)
	g.tool.clean()
	assert(g.tool.left_glove.get_shader_parameter("smear")==0)
	var fx = g.mining
	g.graphics.quality = 1
	fx.scatter(Vector3(cell)+Vector3.UP,Vector3.UP,1,Color.GRAY)
	for chip in fx.chips: chip.life = 0
	var stone = fx.chips[0]
	stone.node.position = after.position+Vector3.UP*0.05
	for i in 25: fx.settle(stone)
	assert(fx.rubble.size()==18)
	fx.trim_rubble(1)
	# Recycled slots can have held a different material since settling.
	stone.layer = 2
	stone.dusted = true
	t.excavate(Vector3(cell),1.1)
	assert(fx.loose_floor)
	for i in 3: await physics_frame
	assert(fx.rubble.is_empty() and stone.life>0 and stone.velocity.y<0)
	assert(stone.layer==1 and not stone.dusted)
	g.free()
	print("CUT DETAIL PASS")
	quit()
