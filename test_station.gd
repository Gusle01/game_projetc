extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://station_%d.save"%Time.get_ticks_usec()
	var g = load("res://main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var tool = g.tool
	var dt = 1.0/60
	tool.draw_time = 0
	tool.follow_aim(dt,PI-0.01,0)
	tool.follow_aim(dt,-PI+0.01,0)
	var lag = tool.momentum.length()
	assert(lag>0 and lag<0.03)
	for i in 60: tool.follow_aim(dt,-PI+0.01,0)
	assert(tool.momentum.length()<0.001)
	tool.contact(Color.BROWN,0.9)
	var wear = tool.abrasion
	g.steel = true
	g.equip(1)
	assert(tool.cloth_dust>0 and tool.glove_material.get_shader_parameter("abrasion")==wear)
	g.bag = [0,2]
	var m = g.menu
	m.show_page(0)
	var panel = m.assay_panel
	panel.open(m)
	panel.set_manual(m,true)
	var b = panel.bench
	var view = b.view
	var desk = view.station
	assert(desk.hands.size()==2 and view.camera.projection==Camera3D.PROJECTION_PERSPECTIVE)
	assert(not view.seated and tool.DENIM.normal_texture.get_width()==1024)
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = view.camera.unproject_position(view.pivot.position)/Vector2(view.vp.size)*view.size
	click.pressed = true
	view._gui_input(click)
	assert(view.placing)
	click.position = view.size*0.5
	click.pressed = false
	view._gui_input(click)
	assert(view.seated and not view.placing and view.pivot.position.x==0)
	b.advance()
	# Dip with both hands, scrub, weigh, then return to the pad.
	for i in 72: await process_frame
	assert(not desk.brush.visible and view.stream.visible and view.pivot.position.y<0)
	for i in 27: await process_frame
	assert(desk.brush.visible and view.stream.visible and view.pivot.position.x< -0.32)
	for i in 90: await process_frame
	assert(b.readout.text.begins_with(desk.display.text))
	assert(desk.display.text=="%d g"%(b.lot.raw.x-b.lot.mud))
	for i in 70: await process_frame
	assert(b.stage==1 and not b.busy and not view.stream.visible)
	b.action.button_down.emit()
	for i in 30: await process_frame
	assert(desk.chisel.visible and view.hammer.visible and b.raised>0.30)
	b.action.button_up.emit()
	for i in 2: await process_frame
	assert(not view.hammer.visible and b.stage==1)
	for j in 2:
		b.action.button_down.emit()
		for i in 25: await process_frame
		b.action.button_up.emit()
		b.action.pressed.emit()
		for i in 54: await process_frame
	assert(b.stage==3 and view.fragments.size()==4 and b.offer.count==1)
	var unsifted = b.offer
	b.sieve_button.pressed.emit()
	for i in 80: await process_frame
	assert(b.busy and view.sieve.tray.position.y>0 and m.action.disabled)
	for i in 90: await process_frame
	assert(not b.busy and view.sieve==null and b.offer.sifted)
	assert(b.offer.output+b.offer.gravel==unsifted.output and b.offer.recovered==unsifted.recovered)
	m.dismiss()
	assert(g.bag==[0,2])
	tool.clean()
	assert(tool.abrasion==wear and tool.cloth_dust==0)
	g.SaveData.write(g)
	g.free()
	var back = load("res://main.tscn").instantiate()
	back.save_path = path
	root.add_child(back)
	assert(is_equal_approx(back.tool.abrasion,wear))
	back.free()
	DirAccess.remove_absolute(path)
	print("STATION PASS")
	quit()
