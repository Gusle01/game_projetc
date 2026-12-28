extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var path = "user://vein_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var d = g.deposits
	var v = d.veins
	var t = g.terrain
	var twin = preload("res://deposits.gd").new()
	twin.generate(d.world_seed)
	assert(v.extensions==twin.veins.extensions and v.extensions.size()>100)
	var old = v.extensions.keys()[0]
	var cut = v.extensions.keys()[1]
	twin.migrate_seams({"holes":{old:true},"fractures":{cut:{}}})
	assert(not twin.ores.has(old) and not twin.ores.has(cut))
	twin.free()
	var cell
	for p in v.extensions:
		assert(p.y<=-9 and not (p.x==0 and p.z==4))
		if p.y> -9 or p.y< -48 or not t.ores.has(p) or not t.solid(p): continue
		if t.protected_cells.has(p) or v.faces(t,p)>0 or v.next_cell(t,p)==null: continue
		cell = p
		break
	assert(cell!=null)
	var kind = t.ores[cell]
	var next = v.next_cell(t,cell)
	var grade = g.quality.at(d.world_seed,cell,kind)
	g.steel = true
	g.equip(1)
	var count = 0
	var face
	for axis in v.DIRECTIONS:
		var p = cell+axis
		if p==next or t.protected_cells.has(p): continue
		t.holes[p] = true
		face = Vector3(axis)
		d.reveal([p])
		count += 1
		assert(v.faces(t,cell)==count and v.exposed(g,cell))
		assert(g.Rules.hint(g,cell).contains(g.LOOT[kind]))
		if count==3: break
	t.rebuild()
	var before = d.next_id
	g.dig(Vector3(cell),face,false,true)
	assert(t.fractures.has(cell) and d.next_id==before)
	g.dig(Vector3(cell),face,false,true)
	assert(d.loose[cell].grade==mini(4,grade+1))
	assert(d.loose[before].kind==kind and d.loose[before].grade==0)
	assert(t.solid(next) and d.visible_ores.has(next))
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	d = g.deposits
	assert(g.resumed and d.loose[cell].grade==mini(4,grade+1))
	assert(d.loose[before].kind==kind and d.next_id==before+1)
	assert(d.veins.exposed(g,next))
	g.set_physics_process(false)
	g.drill = true
	# Same mineral and a controlled wall. Only a pick on a prepared face
	# should improve the grade, and two faces must not spawn a second drop.
	for sample in [[1,1],[2,1],[3,2]]:
		var c = Vector3i(3,-16,-4) if cell.y!= -16 else Vector3i(3,-13,-4)
		t = g.terrain
		t.ores[c] = 2
		d.veins.members[c] = 2
		t.holes.erase(c)
		for i in v.DIRECTIONS.size():
			var adjacent = c+v.DIRECTIONS[i]
			t.holes.erase(adjacent)
			if i<sample[0]: t.holes[adjacent] = true
		t.rebuild()
		d.reveal([c+Vector3i.LEFT])
		g.equip(sample[1])
		var base = g.quality.at(d.world_seed,c,2)
		var expected = mini(4,base+1) if sample==[2,1] else base
		var first_id = d.next_id
		for i in 2:
			if t.solid(c): g.dig(Vector3(c),Vector3.LEFT,false,true)
		assert(d.loose[c].grade==expected and d.next_id==first_id)
		d.take(c)
		d.collected.erase(c)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("VEINS PASS")
	quit()
