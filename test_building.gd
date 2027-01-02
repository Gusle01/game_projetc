extends SceneTree

func _initialize():
	run.call_deferred()

func press(game,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._input(key)

func click(g,button):
	var event = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	g._input(event)

func run():
	var path = "user://build_%d.save" % Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	var muted = g.sound.muted
	press(g,KEY_F6)
	assert(g.sound.muted!=muted)
	press(g,KEY_F6)
	g.keys.restore({KEY_M:KEY_F,KEY_F:KEY_M},true)
	assert(g.keys.action(KEY_F)==KEY_F6 and g.keys.action(KEY_F6)==KEY_M and g.keys.action(KEY_M)==KEY_F)
	g.keys.restore({})
	var m = g.menu
	var b = g.building
	var a = g.atlas
	press(g,KEY_M)
	assert(m.shop==m.MAP and a.visible and a.features.is_empty() and a.slices.is_empty())
	press(g,KEY_M)
	assert(not m.visible)
	g.cash = 1500
	m.show_page(1)
	b.buy()
	assert(g.cash==1400 and b.wood==10)
	m.dismiss()
	# Keep the flat placement fixture above random cabins and chamber roofs.
	for x in range(-5,6):
		for z in range(-5,6):
			for y in range(-17,-13): g.terrain.holes[Vector3i(x,y,z)] = true
	g.terrain.rebuild()
	g.player.position = Vector3(0,-16.8,3.4)
	g.camera.rotation.x = -0.48
	for j in 35: await physics_frame
	assert(g.player.is_on_floor())
	press(g,KEY_M)
	var cell = a.floor_cell(g.player.position)
	assert(a.depth==18 and a.slices.has(18))
	a.mark(Vector3i(0,-366,0))
	assert(a.markers.is_empty())
	a.mark(cell)
	assert(a.markers.has(cell))
	a.navigate(1)
	a.navigate(3)
	assert(a.depth==18)
	press(g,KEY_M)
	press(g,KEY_G)
	assert(m.shop==m.BUILD and m.options.get_child_count()==8 and m.page_count==2)
	b.choose(0)
	assert(b.ready_to_place)
	g.camera.rotation.x = 1.2
	click(g,MOUSE_BUTTON_LEFT)
	assert(not b.ready_to_place and b.placed.is_empty() and b.kits[0]==2)
	g.camera.rotation.x = -0.48
	click(g,MOUSE_BUTTON_RIGHT)
	assert(b.kits[0]==2 and b.placed.is_empty())
	g.bag = [0,0,0,2,9,9,9,9,9]
	g.held[2] = true
	assert(not b.enough(1))
	g.held.clear()
	var locations = {}
	for i in [0,1,3,4,5,6,2]:
		var point = [Vector3(0,0,-3),Vector3(-3,0,-3),Vector3(3,0,1),Vector3(3,0,-3),Vector3(-3,0,0),Vector3(0,0,0),Vector3(-1,0,2)][i]
		g.player.position = Vector3(point.x,-17.49,point.z+2.35)
		g.player.velocity = Vector3.ZERO
		g.camera.rotation.x = -0.58
		if i==5: g.bag = [9,9,9,9,9,9]
		if i==5: b.wood += 15
		for j in 4: await physics_frame
		press(g,KEY_G)
		b.choose(i)
		assert(b.selecting==i)
		assert(b.preview.get_child(0).material_override is StandardMaterial3D)
		if not b.ready_to_place: print("blocked ",i,b.preview.position)
		assert(b.ready_to_place)
		var pos = b.preview.position
		locations[i] = pos
		click(g,MOUSE_BUTTON_LEFT)
		assert(b.placed.has(pos))
		for j in 3: await physics_frame
		if i==3 or i==4:
			g.camera.rotation.x = -0.35
			for j in 2: await physics_frame
			assert(b.target==pos)
			press(g,KEY_E)
			assert(m.shop==m.FACILITY)
			if i==3:
				b.transfer(9,true)
				b.dismantle()
				assert(b.placed.has(pos) and b.placed[pos].items==[9])
			else:
				b.note_input.text = "광산 캠프"
				b.write_note()
			if m.visible: m.dismiss()
	assert(b.placed.size()==7 and b.lights.size()==3 and g.cash==400)
	# Platforms carry the player and mining a support does not spend a kit twice.
	g.player.position = locations[2]+Vector3.UP
	g.player.velocity = Vector3.ZERO
	for f in 30: await physics_frame
	assert(g.player.is_on_floor() and g.player.position.y-locations[2].y>0.13)
	g.player.position = locations[5]+Vector3.BACK
	g.stamina = 20
	g.cooldown = 0
	for f in 25: await physics_frame
	assert(g.stamina>22)
	g.player.position = locations[6]+Vector3.BACK
	g.stamina = 70
	g.trail.target = g.player.position
	g.trail.warning = 0.1
	g.trail.tick(0.11)
	assert(g.stamina==64)
	b.lighting(1)
	assert(b.active_lights.size()==3)
	var flame = b.models[locations[0]].get_node("Flame")
	assert(flame.material_override is ShaderMaterial)
	assert(b.models[locations[6]].get_child(0).material_override is ShaderMaterial)
	g.tool.reduced = true
	b.lighting(1)
	for light in b.lights.values(): assert(not light.shadow_enabled)
	assert(flame.material_override.get_shader_parameter("flicker")==0.0)
	var risk_center = g.risk.rooms[0]
	g.player.position = Vector3(risk_center)
	a.survey()
	assert(a.visited.has("risk0"))
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	b = g.building
	assert(g.atlas.markers.has(cell) and g.atlas.visited.has("risk0"))
	assert(b.placed.size()==7 and b.placed[locations[4]].note=="광산 캠프")
	b.selected = locations[3]
	m = g.menu
	m.show_page(m.FACILITY)
	b.transfer(9,false)
	b.dismantle()
	assert(b.kits[3]==1 and not b.placed.has(locations[3]) and g.bag.has(9))
	g.free()
	DirAccess.remove_absolute(path)
	print("BUILDING PASS")
	quit()
