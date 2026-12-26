extends SceneTree

# Run in a rendered window with --disable-vsync --fixed-fps 60.
func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	seed(193092)
	root.add_child(g)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quality="):
			g.graphics.quality = clampi(arg.get_slice("=",1).to_int(),0,2)
			g.graphics.apply(g)
	print("quality ",g.graphics.quality," scale ",root.scaling_3d_scale)
	print("world seed ",g.deposits.world_seed," viewport ",root.get_texture().get_size())
	g.started = false
	g.set_process_input(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	g.day_time = 0.45
	for scene in ["yard","shaft","cave","dig"]:
		if scene=="shaft":
			for y in range(0,-16,-1): g.terrain.excavate(Vector3(0,y,4),1.17)
			g.player.position = Vector3(0,-15,4)
			g.camera.rotation.x = -1.5
		if scene=="cave":
			g.player.position = g.expedition.chests[0].global_position+Vector3.BACK*4
			g.camera.rotation.x = -0.24
		if scene=="dig":
			g.player.position = Vector3(0,-15,4)
			g.camera.rotation.x = -1.5
		var times = []
		var draws = []
		var tris = []
		var last = Time.get_ticks_usec()
		for frame in 150:
			g.player.rotation.y = sin(frame*0.04)*0.65
			if scene=="dig" and frame%15==0: g.dig(Vector3(0,-16-frame/15,4))
			await RenderingServer.frame_post_draw
			var now = Time.get_ticks_usec()
			if frame>=30:
				times.append((now-last)/1000.0)
				draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				tris.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			last = now
		times.sort()
		draws.sort()
		tris.sort()
		print(scene," ms median/p95 ",times[60]," / ",times[114]," draws ",draws[60]," primitives ",tris[60]," y ",g.player.position.y)
	g.free()
	# Give the audio thread real time to release active samples at uncapped FPS.
	for i in 8:
		OS.delay_msec(20)
		await process_frame
	quit()
