extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var dt = 1.0/60
	var t = g.terrain
	var d = g.deposits
	var cell = Vector3i(0,-16,0)
	var s = g.strike
	var cut = s.precise
	for x in range(-2,3):
		for y in range(-18,-13):
			for z in range(-1,4):
				var key = Vector3i(x,y,z)
				t.protected_cells.erase(key)
				t.ores.erase(key)
				if z>0: t.holes[key] = true
				else: t.holes.erase(key)
	t.ores[cell] = 44
	d.veins.members[cell] = 44
	t.rebuild()
	d.reveal([cell+Vector3i.BACK])
	g.steel = true
	g.equip(1)
	g.player.position = Vector3(0,-17.45,2.18)
	g.camera.look_at(Vector3(0,-16,0.5))
	for i in 3: await physics_frame
	s.advance(g,dt,false,true)
	assert(cut.cell==null and not cut.eligible(g,cell))
	g.forge.service.parts[1] = 4
	g.equip(1)
	g.keys.restore({KEY_E:KEY_SHIFT})
	assert(g.keys.code_for(KEY_E)==KEY_SHIFT and g.keys.code_for(KEY_SHIFT)!=KEY_SHIFT)
	g.keys.restore({KEY_SHIFT:KEY_F10})
	for code in ["en","ja","ko"]:
		g.Loc.select(code)
		s.advance(g,dt,false)
		assert(s.prompt.contains("F10"))
		assert(s.prompt.contains("정밀 채굴")==(code=="ko"))
	s.advance(g,dt,false)
	assert(s.prompt.contains("F10") and cut.eligible(g,cell))
	s.advance(g,dt,false,true)
	assert(cut.cell==cell and not g.tool.grip.visible)
	var rig = g.tool.precision_rig
	rig.phase = 0.0
	rig.placement = 1.0
	rig.pose_tools()
	var cap = rig.chisel.transform*(Vector3.UP*rig.CAP)
	assert(cap.distance_to(rig.hammer.transform*rig.FACE)<0.0001)
	var held = rig.hands[0][0].position
	rig.phase = 0.62
	rig.pose_tools()
	assert(held.is_equal_approx(rig.hands[0][0].position))
	assert(cap.distance_to(rig.hammer.transform*rig.FACE)>0.18)
	s.advance(g,dt,false,false)
	assert(cut.cell==null and t.solid(cell) and g.tool.grip.visible)
	s.advance(g,dt,false,true)
	g.camera.rotation.y += 1.0
	s.advance(g,dt,false,true)
	assert(cut.cell==null and not d.loose.has(cell))
	g.camera.rotation.y -= 1.0
	s.advance(g,dt,false)
	s.advance(g,dt,false,true)
	g.equip(0)
	assert(cut.cell==null and g.tool.grip.visible)
	g.equip(1)
	s.advance(g,dt,false)
	t.protected_cells[cell] = true
	s.advance(g,dt,false,true)
	assert(cut.cell==null)
	t.protected_cells.erase(cell)
	g.tool.reduced = true
	s.advance(g,dt,false,true)
	assert(cut.cell==cell)
	g.tool.animate(dt,0,0)
	s.cancel(g)
	assert(t.solid(cell) and not d.loose.has(cell))
	g.tool.reduced = false
	s.advance(g,dt,false)
	var original = g.quality.at(d.world_seed,cell,44)
	var count = t.holes.size()
	for i in 500:
		s.advance(g,dt,false,true)
		g.tool.animate(dt,0,0)
		if not t.solid(cell): break
		if i%5==0: await physics_frame
	assert(not t.solid(cell) and t.holes.size()==count+1)
	assert(cut.cell==null and cut.taps==6 and cut.locked and d.loose.has(cell))
	assert(g.bag.is_empty() and d.loose[cell].cut==d.DroppedItem.INTACT)
	var grade = mini(4,original+1)
	assert(d.loose[cell].grade==grade)
	for i in 25: g.tool.animate(dt,0,0)
	assert(g.tool.grip.visible and not g.tool.precision_rig.visible)
	g.collect_item(cell)
	assert(g.bag==[44] and g.quality.sell_amount(44,1,false)==g.quality.value(44,grade))
	assert(g.sale_value(44,1,false)==g.quality.market(44,g.quality.value(44,grade)))
	g.free()
	print("PRECISION PASS")
	quit()
