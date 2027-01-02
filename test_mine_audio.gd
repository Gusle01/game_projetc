extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var s = g.sound
	var slot = AudioServer.get_bus_index(s.cave_bus)
	for layer in [1,2,5,7]:
		var key = g.mining.SURFACES[layer]
		s.impact(1,-24,false,layer)
		var first = s.players[key].stream
		s.impact(1,-24,false,layer)
		assert(first.data!=s.players[key].stream.data)
	for key in ["scrape","grinding"]:
		assert(s.players[key].bus==s.cave_bus)
		assert(s.clips[key].data.decode_s16(0)==0)
		assert(s.clips[key].data.decode_s16(s.clips[key].data.size()-2)==0)
	s.space(1,false,0.5,22,2,4)
	var near = s.reflections.tap1_delay_ms
	var far = s.reflections.tap2_delay_ms
	s.space(1,false,0.5,22,2,12)
	assert(s.reflections.tap1_delay_ms==near and s.reflections.tap2_delay_ms>far)
	s.space(1,false,0.5,22,6,12)
	assert(s.reflections.tap1_delay_ms>near)
	for i in 2: assert(AudioServer.is_bus_effect_enabled(slot,i))
	s.echo_level = 0
	s.space(1,false,0.5,22,6,12)
	for i in 2: assert(not AudioServer.is_bus_effect_enabled(slot,i))
	s.scrape(0.5,0,0,1)
	var pitch = s.players.scrape.pitch_scale
	s.scrape(0.5,0,1,1)
	assert(s.players.scrape.pitch_scale<pitch)
	g.strike.scraping = true
	g.drill = true
	g.equip(2)
	assert(not s.players.scrape.playing and not g.strike.scraping)
	g.tool.drilling = true
	s.drive(1,1,false,0,5,0.9)
	pitch = s.players.grinding.pitch_scale
	s.drive(1,1,false,0,2,0.9)
	assert(s.players.grinding.pitch_scale>pitch)
	if DisplayServer.get_name()!="headless": assert(s.players.grinding.playing)
	s.drive(1,0.1,false,1,2,0.9)
	assert(not s.players.grinding.playing)
	g.equip(0)
	for key in s.MOTOR_LAYERS: assert(not s.players[key].playing)
	g.free()
	print("MINE AUDIO PASS")
	quit()
