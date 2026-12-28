extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	var tool = g.tool
	tool.contact(Color.BROWN,1.0)
	var dirt = tool.dirt
	assert(tool.release_phase>0.77 and tool.blades[0].get_shader_parameter("mud")==1.0)
	tool.animate(0.016,0.26,0)
	assert(tool.loaded_soil)
	tool.animate(0.016,0.19,0)
	assert(not tool.loaded_soil)
	g.equip(1)
	assert(tool.dirt==0 and tool.mud==0)
	tool.contact(Color.GRAY)
	assert(tool.dirt<dirt)
	g.equip(0)
	assert(tool.dirt==dirt and tool.mud==1)
	tool.clean()
	g.equip(1)
	assert(tool.dirt==0)
	var t = g.terrain
	var r = g.Rules
	for side in [-1,1]:
		var target = Vector3i(side*3,0,0)
		var direction = Vector3(0,-0.6,0.8*side)
		var center = r.cut_center(Vector3(target),0,Vector3.UP,direction)
		var removed = t.excavate(center,g.RADII[0],null,r.SOFT,true,r.cut_frame(0,Vector3.UP,Vector3.RIGHT),target)
		assert(target-Vector3i.BACK*side in removed and target+Vector3i.BACK*side not in removed)
	var wall = Vector3i(0,-16,0)
	t.ores.erase(wall)
	t.excavate(Vector3(wall)+Vector3.BACK*2,1.65)
	g.player.position = Vector3(0,-17.5,2)
	g.atmosphere.update(0)
	var narrow = g.sound.reverb.predelay_msec
	for i in 3: await physics_frame
	var ray = PhysicsRayQueryParameters3D.create(Vector3(wall)+Vector3.BACK*2,Vector3(wall)+Vector3.FORWARD,1)
	var space = g.get_world_3d().direct_space_state
	var first = space.intersect_ray(ray)
	assert(first and first.collider==t)
	g.dig(first.position-first.normal*0.35,first.normal,false,true)
	assert(t.fractures.has(wall) and t.solid(wall))
	for i in 4: await physics_frame
	var next = space.intersect_ray(ray)
	assert(next.position.z<first.position.z-0.01)
	t.rebuild()
	for i in 4: await physics_frame
	assert(space.intersect_ray(ray).position.distance_to(next.position)<0.001)
	g.dig(next.position-next.normal*0.35,next.normal,false,true)
	assert(not t.solid(wall) and not t.fractures.has(wall))
	t.excavate(Vector3(wall)+Vector3.BACK*2,4.4)
	g.atmosphere.update(0)
	assert(g.sound.reverb.predelay_msec>narrow)
	g.free()
	print("MATERIALS PASS")
	quit()
