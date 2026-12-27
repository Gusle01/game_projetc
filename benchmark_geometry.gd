extends SceneTree

# Run with a rendered viewport at 1280x720. No village or carts in view.
func _initialize(): run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		push_error("Geometry benchmark requires a rendered viewport")
		quit(1)
		return
	var cam = Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0,11,6)
	cam.look_at(Vector3.ZERO)
	var art = preload("res://freight_art.gd").new()
	var track = Node3D.new()
	root.add_child(track)
	for i in 4:
		var path = preload("res://rail_path.gd").new()
		path.plan(Vector3(-3+i*2,0,5),Vector3(-3+i*2,0,-5))
		art.track(track,path)
	for i in 25: await RenderingServer.frame_post_draw
	print("rail draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," nodes ",track.get_child_count())
	var terrain = preload("res://terrain.gd").new()
	root.add_child(terrain)
	terrain.rebuild()
	for layer in 4:
		for row in 5:
			for col in 7:
				var pos = Vector3((col-3)*2*(1 if row%2==0 else -1),-8-layer*3,(row-2)*3)
				terrain.excavate(pos,2.54)
	var vertices = 0
	var triangles = 0
	for group in terrain.sections.values():
		if group[0].mesh:
			vertices += group[0].mesh.surface_get_array_len(0)
			triangles += group[1].shape.get_faces().size()/3
	print("vertices ",vertices," triangles ",triangles)
	assert(triangles==2918 and vertices<triangles)
	print("GEOMETRY PASS")
	quit()
