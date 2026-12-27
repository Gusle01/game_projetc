extends SceneTree

func _initialize(): run.call_deferred()

func press(g,keycode):
	var event = InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	g._input(event)

func total(h):
	var v = h.cargo
	for item in h.state().entries: v += item[1]
	return v

func run():
	var path = "user://haul_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	var h = g.haul
	g.keys.restore({KEY_F:KEY_O})
	assert(g.keys.action(KEY_O)==KEY_F and g.keys.action(g.keys.code_for(KEY_O))==KEY_O)
	g.keys.restore({})
	g.camera.rotation.x = -1.16
	for i in 4: await physics_frame
	g.strike.advance(g,0.016,true)
	for j in ceili(g.strike.duration/0.016)+1: g.strike.advance(g,0.016,false)
	var dug = total(h)
	assert(dug.x>0 and dug.y==0)
	assert(h.piles.is_empty() and h.carried.size()==1)
	for i in ceili(h.dump_left*60)+4: await physics_frame
	assert(h.piles.size()==1)
	var p = h.piles.keys()[0]
	assert(p.y> -2 and p.y<=0.51 and p.x< -0.85)
	g.camera.look_at(p+Vector3.UP*0.12)
	press(g,KEY_O)
	assert(h.cargo==dug and h.piles.is_empty() and g.bag.is_empty())
	g.camera.rotation = Vector3(0,0,0)
	press(g,KEY_O)
	assert(h.cargo==dug)
	g.camera.rotation = Vector3(-0.84,-0.94,0)
	press(g,KEY_O)
	assert(h.cargo==Vector2i.ZERO and h.piles.size()==1)
	p = h.piles.keys()[0]
	h.add_pile(p,Vector2i(0,16))
	g.camera.look_at(p+Vector3.UP*0.12)
	press(g,KEY_O)
	assert(h.units(h.cargo)==12 and total(h)==dug+Vector2i(0,16))
	press(g,KEY_O)
	assert(total(h)==dug+Vector2i(0,16))
	var saved = h.cargo
	g.terrain.excavate(p+Vector3.DOWN*0.6,1.5)
	assert(h.piles.is_empty())
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	h = g.haul
	for i in 5: await physics_frame
	assert(h.cargo==saved and total(h)==dug+Vector2i(0,16))
	assert(h.piles.keys()[0].y<p.y-0.3)
	g.player.position = Vector3(-8,0.55,-7.25)
	var cash = g.cash
	press(g,KEY_O)
	assert(g.cash==cash+saved.x+saved.y*2 and h.cargo==Vector2i.ZERO)
	cash = g.cash
	press(g,KEY_O)
	assert(g.cash==cash)
	g.steel = true
	g.equip(1)
	var before = total(h)
	g.terrain.ores.erase(Vector3i(3,-16,4))
	g.dig(Vector3(3,-16,4))
	assert(total(h).y>before.y)
	for i in 4: await physics_frame
	assert(total(h).y>before.y)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("HAULAGE PASS")
	quit()
