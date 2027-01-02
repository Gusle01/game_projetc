extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://fracture_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.equip(1)
	var wall = Vector3i(0,-16,0)
	var ore = wall+Vector3i.FORWARD
	var t = g.terrain
	t.ores.erase(wall)
	t.ores[ore] = 53
	# A regenerated wall can still have a visible mesh when the ore map is cleared.
	var stale = Vector3i(0,-26,-1)
	t.ores.erase(stale)
	var marker = MeshInstance3D.new()
	var previous = g.deposits.visible_ores.get(stale)
	g.deposits.visible_ores[stale] = marker
	g.deposits.expose_cluster(stale)
	assert(not marker.has_meta("full_size"))
	marker.free()
	if previous: g.deposits.visible_ores[stale] = previous
	else: g.deposits.visible_ores.erase(stale)
	var stamina = g.stamina
	var rev = t.revision
	g.dig(Vector3(wall),Vector3.BACK,false,true)
	assert(t.revision==rev and t.fractures[wall].damage==1 and g.tool.embedded)
	assert(g.stamina<stamina and g.strike.progress==0.5 and g.forge.service.wear[1]==2)
	var chip_force = g.strike.force
	var chip_pitch = g.sound.players.steel.pitch_scale
	assert(g.sound.base_db.steel==-14)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	t = g.terrain
	assert(t.fractures[wall].damage==1)
	t.ores.erase(wall)
	t.ores[ore] = 53
	g.dig(Vector3(wall),Vector3.BACK,false,true)
	assert(g.sound.base_db.steel==-11 and g.sound.players.steel.pitch_scale<chip_pitch)
	assert(g.strike.force>chip_force)
	assert(not t.solid(wall) and not t.fractures.has(wall))
	assert(t.solid(ore) and g.deposits.visible_ores.has(ore) and not g.deposits.loose.has(ore))
	g.dig(Vector3(ore),Vector3.BACK,false,true)
	assert(not t.fractures.has(ore))
	g.forge.ranks[1] = 2
	g.equip(1)
	for i in 2:
		g.dig(Vector3(ore),Vector3.BACK,false,true)
		assert(t.solid(ore) and t.fractures[ore].damage==i+1)
	assert(g.bag.is_empty())
	g.drill = true
	g.equip(2)
	g.dig(Vector3(ore),Vector3.BACK,false,true)
	assert(not t.solid(ore) and not t.fractures.has(ore) and g.deposits.loose.has(ore))
	assert(g.bag.is_empty())
	var obsidian = Vector3i(4,-19,1)
	t.ores[obsidian] = 43
	g.forge.ranks[2] = 2
	g.tool.reduced = true
	g.dig(Vector3(obsidian),Vector3.UP,false,true)
	assert(t.solid(obsidian) and t.fractures[obsidian].damage==3)
	g.dig(Vector3(obsidian),Vector3.UP,false,true)
	assert(not t.solid(obsidian))
	# Exercise held input through a real terrain ray. No redirect or extra
	# stamina charge while the player keeps aiming between impacts.
	g.tool.reduced = false
	g.equip(1)
	g.cooldown = 0
	g.player.position = Vector3(0,-27.46,1.5)
	g.player.rotation = Vector3.ZERO
	g.camera.rotation.x = -0.05
	# Clear the ray corridor before excavation registers visible crystals and lights.
	for z in range(-4,2): t.ores.erase(Vector3i(0,-26,z))
	for z in range(1,6):
		for x in [-1,1]: t.excavate(Vector3(x,-26,z),1.6)
	for tick in 4: await physics_frame
	var target = g.blasting.trace(4)
	assert(target)
	var cell = g.strike.target_cell(t,target.position,target.normal)
	var wear = g.forge.service.wear[1]
	for tick in 80:
		g.cooldown = maxf(0,g.cooldown-1.0/60)
		g.strike.advance(g,1.0/60,true)
		if not t.solid(cell): break
		if g.strike.progress>0:
			assert(t.fractures[cell].damage==1 and g.blasting.cracking)
	assert(not t.solid(cell) and g.forge.service.wear[1]==wear+4)
	g.free()
	DirAccess.remove_absolute(path)
	print("FRACTURE PASS")
	quit()
