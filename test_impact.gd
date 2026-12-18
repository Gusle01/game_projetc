extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var fx = g.mining
	var d = g.deposits
	var aim = g.camera.transform
	g.drill = true
	g.rewarded = true
	g.steel = true
	for i in 4:
		g.equip(i)
		var key = ["dig","steel","drill","solar"][i]
		var sample = g.sound.clips[key].data
		assert(sample.size()>6000 and sample.decode_s16(sample.size()-2)==0)
		var peak = 0
		for j in range(0,sample.size(),2): peak = maxi(peak,absi(sample.decode_s16(j)))
		assert(peak>7000 and peak<=23100)
		g.tool.reduced = false
		g.tool.resistance = fx.hardness(0,false)
		g.tool.animate(0,0.60,0)
		var soft = g.tool.grip.position
		g.tool.resistance = fx.hardness(1,true)
		g.tool.animate(0,0.60,0)
		assert(soft.distance_to(g.tool.grip.position)>0.025)
		g.tool.reduced = true
		g.tool.animate(0,0.60,0)
		var quiet = g.tool.grip.position
		g.tool.resistance = fx.hardness(0,false)
		g.tool.animate(0,0.60,0)
		assert(quiet==g.tool.grip.position and g.camera.transform==aim)
	var p = Vector3i(0,-1,4)
	d.ores[p] = 5
	var cells = g.terrain.excavate(Vector3(0,0,4),0.55)
	d.reveal(cells)
	var gem = d.visible_ores[p]
	assert(d.crystal_layers[p.y][p]==gem)
	d.illuminate(gem.position)
	assert(not d.pool.is_empty() and d.pool[0].visible)
	assert(gem.material_override is ShaderMaterial and gem.material_override.get_shader_parameter("crystal"))
	var quad = g.terrain.boundaries[0][p+p+Vector3i.UP]
	var face = (g.terrain.points[quad[0]]+g.terrain.points[quad[2]])*0.5
	assert(gem.position.distance_to(face)<0.06)
	d.reveal(g.terrain.excavate(Vector3(p),0.55))
	assert(d.loose[p].get_child(1)==gem and g.bag.is_empty())
	assert(not d.crystal_layers[p.y].has(p))
	var gold = d.drop(3,Vector3.ZERO)
	assert(gold.get_child(1).mesh==d.ingot() and d.aim_shapes.has(3))
	fx.reflect_at(Vector3.ZERO,Color.CYAN)
	var lamp = fx.bounce
	fx.reflect_at(Vector3.UP,Color.RED)
	assert(fx.bounce==lamp and lamp.position==Vector3.UP)
	fx._process(0.15)
	assert(not lamp.visible and not fx.is_processing())
	g.free()
	print("IMPACT PASS")
	quit()
