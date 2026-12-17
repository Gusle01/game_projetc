extends SceneTree

# Sweep the drill along neighbouring horizontal galleries, including section seams.
func _initialize():
	run.call_deferred()

func percentile(times,ratio):
	return times[mini(times.size()-1,floori(times.size()*ratio))]

func run():
	var terrain = preload("res://terrain.gd").new()
	root.add_child(terrain)
	terrain.rebuild()
	var durations = []
	var frames = []
	var last = 0
	var rendered = DisplayServer.get_name()!="headless"
	if rendered:
		var camera = Camera3D.new()
		root.add_child(camera)
		camera.position = Vector3(0,-7,3)
		var lamp = OmniLight3D.new()
		camera.add_child(lamp)
		lamp.omni_range = 10
		for i in 10: await RenderingServer.frame_post_draw
	for layer in 4:
		for row in 5:
			for col in 7:
				var pos = Vector3((col-3)*2*(1 if row%2==0 else -1),-8-layer*3,(row-2)*3)
				var start = Time.get_ticks_usec()
				var cut = terrain.excavate(pos,2.54)
				durations.append(Time.get_ticks_usec()-start)
				assert(not cut.is_empty())
				if rendered:
					await RenderingServer.frame_post_draw
					var now = Time.get_ticks_usec()
					if last: frames.append(now-last)
					last = now
	for i in 3: await physics_frame
	var world = terrain.get_world_3d().direct_space_state
	for x in range(-5,6):
		for z in range(-5,6):
			var p = Vector3(x,-8,z)
			var down = world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*20))
			assert(down and down.position.y < -18 and down.position.y > -21)
			var up = world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.UP*20))
			# The upper pass removes support at -6m across the gallery.
			# Both sand samples must fall, leaving the solid -3m roof intact.
			assert(not terrain.solid(Vector3i(x,-5,z)) and not terrain.solid(Vector3i(x,-4,z)))
			assert(terrain.solid(Vector3i(x,-3,z)))
			assert(up and is_equal_approx(up.position.y,-3.5))
	durations.sort()
	print("cuts ",durations.size()," holes ",terrain.holes.size()," dig us median/p95 ",percentile(durations,0.5)," / ",percentile(durations,0.95))
	if rendered:
		frames.sort()
		print("frame us median/p95 ",percentile(frames,0.5)," / ",percentile(frames,0.95))
	print("TUNNEL PASS")
	quit()
