extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = Vector3(0,0.5,4)
	g.camera.rotation.x = -1.55
	var s = g.strike
	var dt = 1.0/60
	for i in 4: await physics_frame
	var holes = g.terrain.holes.size()
	var stamina = g.stamina
	s.advance(g,dt,true)
	assert(s.duration>0 and g.terrain.holes.size()==holes)
	g.camera.rotation.x = 0
	for i in ceili(s.duration/dt)+1: s.advance(g,dt,false)
	assert(g.terrain.holes.size()==holes and g.stamina==stamina)
	g.camera.rotation.x = -1.55
	s.advance(g,dt,true)
	g.equip(0)
	assert(s.duration==0 and g.tool.windup==0)
	s.advance(g,dt,true)
	for i in ceili(s.duration/dt)+1: s.advance(g,dt,false)
	assert(g.terrain.holes.size()>holes and g.stamina<stamina)
	assert(g.tool.dirt>0 and g.tool.dirt<0.5)
	assert(g.cooldown<g.dig_interval(0.0) and g.stroke_time<=g.cooldown)
	var aim = g.camera.transform
	s.settle(g.camera,dt,false)
	assert(g.camera.v_offset>0 and g.camera.transform==aim)
	for i in 12: s.settle(g.camera,dt,false)
	assert(g.camera.v_offset==0 and g.camera.h_offset==0)
	g.tool.reduced = true
	s.kick(g.tool)
	assert(s.recoil==0)
	g.tool.reduced = false
	var gem = Vector3i(0,-2,4)
	# The shallow scoop leaves the second layer in place.
	if not g.deposits.visible_ores.has(gem): g.dig(Vector3(0,-1,4),Vector3.UP,false,true)
	var start = g.deposits.visible_ores[gem].position
	g.dig(Vector3(gem))
	var body = g.deposits.loose[gem]
	assert(body.position==start and body.angular_velocity.length()>0)
	assert(g.bag.is_empty() and g.tool.dirt>0.2)
	assert(g.sound.players.swing.bus==g.sound.cave_bus)
	g.sound.space(1.0,false)
	var delay = g.sound.reverb.predelay_msec
	g.sound.space(1.0,true)
	assert(g.sound.reverb.predelay_msec>delay)
	g.steel = true
	g.equip(1)
	for y in range(-4,-14,-1): g.terrain.excavate(Vector3(0,y,4),1.16)
	g.player.position = Vector3(0,-13.2,4)
	g.cooldown = 0
	for i in 3: await physics_frame
	s.advance(g,dt,true)
	for i in ceili(s.duration*0.63/dt): s.advance(g,dt,false)
	assert(g.blasting.cracking and g.terrain.mat.get_shader_parameter("fracture")>0)
	assert(g.terrain.mat.get_shader_parameter("aim")==s.point)
	g.menu.show_page(-4)
	assert(s.duration==0 and not g.blasting.cracking)
	g.menu.dismiss()
	g.home()
	g.equip(0)
	assert(g.tool.dirt==0)
	if DisplayServer.get_name()=="headless":
		g.player.position = Vector3(3,0.51,3)
		g.player.rotation = Vector3.ZERO
		g.camera.rotation.x = -1.55
		g.set_physics_process(true)
		g.keys.custom = {g.keys.DIG:KEY_F8}
		for i in 5: await physics_frame
		var key = InputEventKey.new()
		key.keycode = KEY_F8
		key.pressed = true
		Input.parse_input_event(key)
		var contacts = []
		# Include the initial planting phase before measuring three complete cycles.
		for i in 210:
			await physics_frame
			if g.swing==1.0: contacts.append(i)
		key.pressed = false
		Input.parse_input_event(key)
		assert(contacts.size()>=3)
		assert(absf((contacts[1]-contacts[0])*dt-g.dig_interval(0))<0.025)
		assert(g.bag.is_empty() and g.player.position.y<0)
	g.free()
	for i in 4: await process_frame
	print("STRIKE PASS")
	quit()
