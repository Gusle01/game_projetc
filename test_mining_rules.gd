extends SceneTree

const Rules = preload("res://mining_rules.gd")
const Loc = preload("res://locales.gd")

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://tool_rules_%d.save"%Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var t = g.terrain
	for depth in 4:
		var p = Vector3i(0,-depth,4)
		assert(Rules.required(t,p)==Rules.SOFT)
	# Use the actual strike path, including an input held against bedrock.
	g.camera.rotation.x = -1.55
	for i in 3: await physics_frame
	g.strike.advance(g,0.016,true)
	for i in ceili(g.strike.duration/0.016)+1: g.strike.advance(g,0.016,false)
	assert(not t.solid(Vector3i(0,0,4)) and g.stamina<g.maximum)
	for y in range(-1,-6,-1): t.excavate(Vector3(0,y,4),0.51)
	g.player.position = Vector3(0,-5.45,4)
	g.cooldown = 0
	for i in 3: await physics_frame
	var energy = g.stamina
	for i in 20: g.strike.advance(g,0.016,true)
	assert(g.strike.duration==0 and g.stamina==energy and t.solid(Vector3i(0,-6,4)))
	assert(g.strike.prompt.contains("곡괭이"))
	g.player.position = Vector3(2,0.55,4)
	var seam = Vector3i(0,-16,0)
	var obsidian = seam+Vector3i.RIGHT
	var basalt = seam+Vector3i.LEFT
	t.ores[seam] = 9
	t.ores[obsidian] = 43
	t.ores[basalt] = 36
	var initial = g.stamina
	g.dig(Vector3(seam))
	assert(g.cooldown==0 and g.stamina==initial and t.solid(seam))
	assert(g.strike.prompt.contains("곡괭이"))
	g.steel = true
	g.equip(1)
	assert(g.tool.grip.has_node("ForgedHead"))
	g.dig(Vector3(seam))
	assert(g.deposits.loose.has(seam) and g.bag.is_empty())
	for p in [obsidian,basalt]:
		assert(t.solid(p) and g.deposits.visible_ores.has(p))
	g.keys.custom = {KEY_2:KEY_F8}
	g.equip(0)
	assert(Rules.hint(g,basalt).contains("+2"))
	g.forge.ranks[1] = 2
	assert(Rules.hint(g,basalt).contains("F8"))
	g.equip(1)
	g.dig(Vector3(basalt))
	assert(not t.solid(basalt))
	var wear = g.forge.service.wear[1]
	g.blasting.stock = 1
	g.blasting.armed = true
	g.dig(Vector3(obsidian),Vector3.UP,true)
	assert(t.solid(obsidian) and g.blasting.stock==1)
	var blast_center = obsidian+Vector3i.RIGHT*2
	t.ores.erase(blast_center)
	g.dig(Vector3(blast_center),Vector3.UP,true)
	assert(g.blasting.stock==0 and t.solid(obsidian) and not t.solid(blast_center))
	assert(g.forge.service.wear[1]==wear)
	g.blasting.cancel()
	g.drill = true
	g.equip(2)
	var before = g.stamina
	g.dig(Vector3(obsidian))
	assert(g.stamina==before and t.solid(obsidian))
	g.forge.ranks[2] = 2
	g.equip(2)
	g.dig(Vector3(obsidian))
	assert(g.deposits.loose.has(obsidian) and not t.solid(obsidian))
	assert(Rules.power(1,5)==Rules.EXTREME and Rules.power(3,0)==Rules.EXTREME)
	# Secondary cuts and unsupported gravel must not release protected ore.
	var buried = Vector3i(4,-10,2)
	t.ores[buried] = 43
	t.excavate(Vector3(buried+Vector3i.DOWN),2.0,[],Rules.STONE)
	assert(t.solid(buried))
	for code in ["en","ja","ko"]:
		Loc.select(code)
		assert(g.TOOLS[1]=={"en":"Steel pickaxe","ja":"鋼のつるはし","ko":"강철 곡괭이"}[code])
		assert(Rules.advice(g,Rules.EXTREME).contains(g.TOOLS[2]))
	g.bag = [0,0]
	g.quality.bag[0] = [2]
	g.held[0] = true
	var m = g.menu
	m.show_page(-1)
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	m.inventory[0].item.gui_input.emit(event)
	assert(m.field_sample and not m.plan.visible)
	var view = m.field_sample.view
	assert(view.finish.get_shader_parameter("grade")==2.0)
	assert(g.bag==[0,0] and g.held.has(0) and g.cash==0)
	m.refresh()
	assert(not m.field_sample and m.plan.visible)
	m.dismiss()
	g.equip(1)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.steel and g.forge.ranks[1]==2)
	g.equip(1)
	assert(g.tool.grip.has_node("ForgedHead") and Rules.equipped(g)==Rules.HARD)
	g.free()
	DirAccess.remove_absolute(path)
	for i in 6: await process_frame
	print("MINING RULES PASS")
	quit()
