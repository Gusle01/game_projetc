extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var t = g.terrain
	g.graphics.quality = 2
	g.player.position = Vector3(0,0.5,4)
	g.camera.rotation.x = -1.16
	for i in 4: await physics_frame
	g.tool.soil_drag = 0.0
	var loose = g.tool.insertion(0.565)
	g.tool.soil_drag = 1.0
	assert(g.tool.insertion(0.565)<loose-0.15)
	var last = 0.0
	for step in 101:
		var depth = g.tool.insertion(step*0.01)
		assert(depth>=last and depth<=1.0)
		last = depth
	assert(last==1)
	g.tool.soil_drag = 0.0
	var target = g.blasting.trace(4)
	g.dig(target.position-target.normal*0.35,target.normal,false,true)
	for i in 3: await physics_frame
	assert(t.tracks.size()==1 and t.tracks[0][3]==0)
	assert(t.tracks[0][0].y<target.position.y-0.1)
	for i in 5:
		t.leave_track(Vector3(i-2,0.5,-3),Vector3.UP,Vector3.RIGHT,i%4,2)
		await physics_frame
		await physics_frame
		assert(t.tracks[0][3]==mini(i%4,2))
		assert(t.tracks[0][1].is_equal_approx(Vector3.UP))
	assert(t.tracks.size()==3 and t.mat.get_shader_parameter("track_count")==3)
	t.leave_track(Vector3(2,0.5,-3),Vector3.UP,Vector3.RIGHT,1,2)
	for i in 2: await physics_frame
	assert(t.tracks.size()==3 and t.tracks[0][3]==1 and t.tracks[1][0].x==1)
	# An open void cannot receive a floating mark.
	var saved = t.tracks.duplicate(true)
	t.leave_track(Vector3(0,4,0),Vector3.UP,Vector3.RIGHT,1,1)
	for i in 2: await physics_frame
	assert(t.tracks==saved)
	var cell = Vector3i(0,-16,0)
	t.fractures[cell] = {"point":Vector3(cell),"normal":Vector3.BACK,"fraction":0.5,"damage":1}
	t.rebuild()
	assert(t.tracks.is_empty() and t.mat.get_shader_parameter("track_count")==0)
	assert(t.section_cuts.size()==2 and t.section_cuts[3].has(cell) and t.section_cuts[4].has(cell))
	# Evict the old mark from the shader cache without losing its collision data.
	for i in 3:
		var other = Vector3i(i,-36,2)
		t.fractures[other] = {"point":Vector3(other),"normal":Vector3.BACK,"fraction":0.5,"damage":1}
		t.remember_cut(other)
	assert(cell not in t.recent_cuts and t.section_cuts[3].has(cell))
	t.ores.erase(cell)
	t.protected_cells.erase(cell)
	t.excavate(Vector3(cell),1.0)
	assert(not t.section_cuts.has(3) and not t.section_cuts.has(4))
	assert(t.section_cuts[9].size()==3 and t.fractures.size()==3)
	g.free()
	print("FRESH FACE PASS")
	quit()
