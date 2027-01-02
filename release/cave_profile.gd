extends SceneTree

# Run with Godot --script release/cave_profile.gd --resolution 1280x720 --disable-vsync
# in a separate process. A fixed tunnel and a fresh, unsaved player are used.
func _initialize(): run.call_deferred()

func run():
	if DisplayServer.get_name()=="headless":
		push_error("A rendering device is required")
		quit(1)
		return
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process_input(false)
	g.menu.hide()
	g.hud.hide()
	g.tool.hide()
	g.sound.set_mix(0,0)
	g.tool.reduced = false
	g.graphics.limit = 0
	paused = false
	var t = g.terrain
	for x in range(-4,5):
		for y in range(-19,-12):
			for z in range(-2,6):
				var p = Vector3i(x,y,z)
				t.ores.erase(p)
				if z>0 and y>=-17 and y<=-14: t.holes[p] = true
				else: t.holes.erase(p)
	t.rebuild()
	g.player.position = Vector3(0,-17.45,3.6)
	g.camera.look_at(Vector3(0,-16.45,0.5))
	var a = g.atmosphere
	a.enabled = true
	a.brightness = 100
	var w = a.seepage
	for i in 4: await physics_frame
	var bed = w.trace(Vector3(0,-16,2),Vector3(0,-19,2))
	assert(bed)
	for i in 4: w.accumulate(bed.position)
	for quality in [0,1,2,2,1,0]:
		g.graphics.quality = quality
		g.graphics.apply(g)
		var elapsed = []
		var last = Time.get_ticks_usec()
		for frame in 120:
			if frame==0 or frame==40:
				a.disturb(Vector3(0,-16,0.52),0.0,Vector3.BACK,Color("8f6144"))
			a.update(1.0/60)
			if frame==45:
				assert(a.dust.visible==(quality>0))
				assert((a.suspended!=null and a.suspended.visible)==(quality==2 and a.advanced))
			await RenderingServer.frame_post_draw
			var now = Time.get_ticks_usec()
			if frame>=40: elapsed.append((now-last)/1000.0)
			last = now
		elapsed.sort()
		print("quality ",quality," median ms ",elapsed[40]," p95 ",elapsed[75]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	g.free()
	print("CAVE PROFILE PASS")
	quit()
