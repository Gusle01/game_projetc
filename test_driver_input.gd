extends SceneTree
func _initialize(): run.call_deferred()
func press(k,down):
	var e = InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func run():
	var g=load("res://main.tscn").instantiate()
	g.save_path="user://drive_live%d.save"%Time.get_ticks_usec()
	root.add_child(g)
	g.guide.enabled=false
	for i in 6: await physics_frame
	var a=Vector3(0,0.5,5)
	var line=g.rail.build_line(a,Vector3(0,0.5,-5))
	g.player.position=a
	press(KEY_F8,true)
	press(KEY_F8,false)
	press(KEY_W,true)
	for i in 45: await physics_frame
	print("ride ",line.speed," ",g.player.position)
	assert(g.rail.driver.line and line.speed>3.8)
	press(KEY_W,false)
	press(KEY_SPACE,true)
	for i in 35: await physics_frame
	press(KEY_SPACE,false)
	assert(line.speed==0 and g.rail.driver.line)
	press(KEY_F8,true)
	press(KEY_F8,false)
	assert(not g.rail.driver.line)
	for i in 10: await physics_frame
	print("DRIVER INPUT PASS")
	g.free()
	quit()
