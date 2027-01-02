extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	g.keys.custom = {KEY_2:KEY_F7,KEY_3:KEY_F8}
	var stone = Vector3i(0,-6,4)
	g.terrain.ores.erase(stone)
	var advice = g.Rules.hint(g,stone)
	assert(advice.contains("F7") and advice.contains("F8"))
	g.dig(Vector3(stone))
	assert(g.terrain.solid(stone) and g.cooldown==0 and g.swing==0)
	var tool = g.tool
	tool.contact(Color.SADDLE_BROWN)
	var dt = 1.0/60
	tool.animate(dt,1.0,0)
	var edge = tool.grip.transform*tool.spade_pivot
	assert((tool.grip.transform*tool.SPADE_EDGE).z<edge.z-0.07)
	var start = tool.grip.position
	assert(edge.is_equal_approx(Vector3(0,0,-1.43)))
	tool.animate(dt,0.75,0)
	assert(edge.distance_to(tool.grip.transform*tool.spade_pivot)<0.001)
	assert(tool.grip.position.y<start.y-0.1)
	tool.animate(dt,0.4,0)
	assert(tool.scoop.visible and g.mining.chips.is_empty())
	tool.animate(dt,0.25,0)
	assert(not tool.scoop.visible and g.mining.chips.size()==4)
	for chip in g.mining.chips:
		assert(chip.size<0.35 and chip.velocity.x<0)
	var first = g.mining.chips[0]
	var vy = first.velocity.y
	g.mining._physics_process(dt)
	assert(first.velocity.y<vy)
	tool.animate(dt,0,0)
	assert(g.mining.chips.size()==4)
	tool.reduced = true
	tool.contact(Color.BROWN)
	for frame in 21: tool.animate(dt,1.0-frame/20.0,0)
	assert(g.mining.chips.size()==4 and not tool.scoop.visible)
	g.free()
	print("SHOVEL PASS")
	quit()
