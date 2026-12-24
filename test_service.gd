extends SceneTree

const Rules = preload("res://mining_rules.gd")
func _initialize(): run.call_deferred()

func run():
	var path = "user://service_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var d = g.deposits
	var legacy = d.ores.find_key(50)
	for k in range(50,54):
		var cell = d.ores.find_key(k)
		assert(cell!=null and k in preload("res://assay.gd").FEED)
		var band = g.Catalog.BANDS[k-50]
		assert(-cell.y>=band[0] and -cell.y<=band[1])
		var obj = d.loot_model(k)
		assert(obj.mesh!=null)
		obj.free()
	d.migrate_seams({"holes":{legacy:true}})
	assert(not d.ores.has(legacy))
	var s = g.forge.service
	var seam = Vector3i(0,-16,0)
	g.terrain.ores[seam] = 9
	g.dig(Vector3(seam))
	assert(s.wear[0]==0)
	g.steel = true
	g.drill = true
	g.equip(1)
	g.dig(Vector3(seam))
	assert(s.wear[1]==2)
	g.lodge.enter()
	g.bag = [50,50,51,51,52,52,53,53]
	g.held[53] = true
	g.cash = 50000
	assert(not s.fit(g,1,4))
	g.held.clear()
	g.tool.reduced = false
	var m = g.menu
	m.workbench.open(m,5)
	m.options.get_child(-1).pressed.emit()
	assert(g.cash==49100 and s.parts[1]==4 and s.wear[1]==0 and not g.bag.has(53))
	assert(Rules.equipped(g)==Rules.EXTREME and g.tool.edge_part==4)
	var show = m.options.get_child(0)
	assert(show is SubViewportContainer)
	show._process(0.86)
	assert(show.strikes==1)
	show._process(2.0)
	assert(m.options.get_child_count()>3)
	s.wear[1]=200
	assert(s.factor(1)>1 and Rules.equipped(g)==Rules.EXTREME)
	assert(s.fit(g,1,0) and s.fit(g,1,4) and s.wear[1]==200)
	g.cash = 89
	assert(not s.repair(g,1))
	g.cash = 90
	assert(s.repair(g,1) and s.wear[1]==0 and g.cash==0)
	assert(not s.fit(g,1,3))
	g.cash = 50000
	g.tool.reduced = true
	m.options.get_child(-2).pressed.emit()
	assert(s.parts[1]==3 and Rules.equipped(g)==Rules.HARD and m.options.get_child_count()>3)
	assert(s.fit(g,2,2) and s.factor(2)<1)
	assert(s.fit(g,1,1))
	s.strike(g,1)
	assert(s.wear[1]==1)
	var p = g.forge.pick
	for i in 4: assert(g.refinery.install(g))
	g.bag = [8,8,50]
	p.deposited = 400
	g.cash = 400
	g.held[50] = true
	assert(not p.craft(g,0,true))
	g.held.clear()
	assert(p.craft(g,0,true) and g.cash==0 and g.bag.is_empty())
	m.dismiss()
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	s = g.forge.service
	assert(s.wear[1]==1 and s.parts==[0,1,2,0] and s.owns(1,4))
	assert(not g.deposits.ores.has(legacy))
	s.restore({})
	assert(s.wear[1]==0 and not s.owns(1,4))
	g.free()
	DirAccess.remove_absolute(path)
	print("TOOL SERVICE PASS")
	quit()
