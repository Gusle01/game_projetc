extends SceneTree

const DT = 1.0/60
var g

func _initialize(): run.call_deferred()

func tick(held=true):
	g.cooldown = maxf(0,g.cooldown-DT)
	g.strike.advance(g,DT,held)
	g.tool.animate(DT,g.swing,0)

func run():
	g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.drill = true
	g.rewarded = true
	g.equip(2)
	g.tool.draw_time = 0
	g.tool.reduced = false
	var t = g.terrain
	for x in range(-5,6):
		for y in range(-19,-12):
			for z in range(-6,6):
				var p = Vector3i(x,y,z)
				t.ores.erase(p)
				t.protected_cells.erase(p)
				if z>0 and y>=-17: t.holes[p] = true
				else: t.holes.erase(p)
	for z in range(0,-6,-1):
		t.ores[Vector3i(0,-16,z)] = 53
		t.ores[Vector3i(2,-16,z)] = 9
		t.ores[Vector3i(-2,-16,z)] = 35
	t.rebuild()
	g.player.position=Vector3(0,-17.45,2.15)
	g.camera.look_at(Vector3(0,-16,0.5))
	for i in 4: await physics_frame
	var cell = Vector3i(0,-16,0)
	var initial = g.stamina
	for key in ["rotary","hammering"]:
		assert(g.sound.clips[key].loop_mode==AudioStreamWAV.LOOP_FORWARD)
	for i in 5: tick()
	assert(g.strike.bore_cell==cell)
	tick(false)
	assert(not g.tool.drilling and g.strike.duration==0 and g.stamina==initial)
	assert(not t.fractures.has(cell) and g.camera.h_offset==0)
	for i in 20: tick()
	assert(is_equal_approx(t.mat.get_shader_parameter("bore").w,0.02+g.tool.penetration*0.12))
	assert(g.blasting.cracking and not t.fractures.has(cell))
	g.camera.look_at(Vector3(0.39,-16,0.5))
	tick()
	assert(g.strike.bore_cell==cell and g.strike.elapsed<=DT and not g.blasting.cracking)
	g.camera.look_at(g.camera.global_position+Vector3(1,0,1))
	tick()
	assert(not g.tool.drilling and g.strike.duration==0 and g.stamina==initial)
	g.camera.look_at(Vector3(0,-16,0.5))
	t.ores[cell] = 43
	for i in 40: tick()
	assert(not g.tool.drilling and g.stamina==initial)
	t.ores[cell] = 53
	for i in 15: tick()
	assert(g.tool.pressure>0 and g.strike.elapsed>DT*4)
	g.camera.look_at(Vector3(2,-16,0.5))
	tick()
	assert(g.strike.bore_cell!=cell and g.strike.elapsed<=DT and g.tool.drilling)
	g.camera.look_at(Vector3(0,-16,0.5))
	var chipped = false
	for i in 80:
		tick()
		assert(g.swing==0 and g.tool.feed==1 and g.tool.spin==1)
		var tip = g.tool.grip.transform*g.tool.BIT_TIP
		assert(Vector2(tip.x,tip.y).length()<0.025)
		chipped = chipped or t.fractures.has(cell)
		if not t.solid(cell): break
		assert(g.strike.release_left==0 and g.tool.surge==0)
		if chipped: assert(g.tool.penetration>0.5)
		await physics_frame
	assert(chipped and not t.solid(cell) and g.stamina<initial)
	assert(g.strike.release_left>0)
	var pitch = g.sound.players.rotary.pitch_scale
	var held_pressure = g.tool.pressure
	await physics_frame
	tick()
	assert(g.tool.pressure<held_pressure*0.3 and g.sound.players.rotary.pitch_scale>pitch)
	assert(g.tool.surge>0 and g.tool.drilling and g.swing==0)
	for i in 10: tick()
	assert(g.tool.surge==0 and g.tool.pressure>held_pressure*0.5)
	tick(false)
	assert(g.tool.penetration==0 and g.strike.release_left==0)
	assert(g.camera.h_offset==0 and g.camera.v_offset==0 and not g.tool.drilling)
	assert(not g.sound.players.rotary.playing and not g.sound.players.hammering.playing)
	g.equip(3)
	g.tool.reduced = true
	g.camera.look_at(Vector3(-2,-16,0.5))
	for i in 12: tick()
	assert(g.tool.drilling and g.camera.h_offset==0 and g.camera.v_offset==0)
	g.menu.show_page(-4)
	assert(not g.tool.drilling and g.strike.rpm==0)
	g.free()
	print("DRILL CONTACT PASS")
	quit()
