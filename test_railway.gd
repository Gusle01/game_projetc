extends SceneTree

func _initialize(): run.call_deferred()

func press(g,key):
	var e = InputEventKey.new()
	e.keycode = key
	e.pressed = true
	g._input(e)

func run():
	var path = "user://rail_%d.save"%Time.get_ticks_usec()
	var scene = load("res://main.tscn")
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	g.player.position = Vector3(0,0.55,5)
	var r = g.rail
	var cargo = Vector2i(4,8)
	g.haul.cargo = cargo
	for i in 4: await physics_frame
	press(g,KEY_F2)
	assert(r.pushing and not g.tool.visible and r.arms.hands.size()==2)
	var full = g.haul.load_ratio()
	var palm = r.arms.hands[0]
	var anchor = palm[0].transform
	var elbow = palm[3].position
	g.haul.cargo = Vector2i(12,0)
	r.push_pose()
	assert(g.haul.load_ratio()<full and palm[3].position.distance_to(elbow)>0.005)
	assert(palm[0].transform==anchor)
	g.haul.cargo = cargo
	var old = r.barrow.body.position
	g.player.position.z -= 0.4
	r.advance(0.1)
	assert(r.barrow.body.position.z<old.z and not r.barrow.wheels[0].basis.is_equal_approx(Basis.IDENTITY))
	for hand in r.arms.hands:
		assert(hand[0].global_position.distance_to(r.barrow.body.to_global(Vector3(hand[4]*0.319,1.03,0.754)))<0.001)
	press(g,KEY_F2)
	assert(r.parked and not r.pushing and g.tool.visible and not r.arms.rig.visible)
	g.player.position = Vector3(-8,0.55,-7.25)
	press(g,KEY_O)
	assert(g.haul.cargo==cargo and not r.in_reach())
	g.player.position = Vector3(0,0.55,4.6)
	g.camera.look_at(Vector3(0,0.5,3.4))
	press(g,KEY_F3)
	assert(r.start!=null)
	press(g,KEY_F3)
	assert(r.lines.is_empty())
	g.camera.look_at(Vector3(0,0.5,0.2))
	press(g,KEY_F3)
	assert(r.lines.size()==1)
	var line = r.lines[0]
	g.haul.cargo_wet = 0.72
	assert(not r.can_build(Vector3(-2,0.5,2),Vector3(2,0.5,2)))
	press(g,KEY_F3)
	assert(line.load==cargo and g.haul.cargo==Vector2i.ZERO)
	for i in 20: await physics_frame
	assert(line.t>0 and line.t<1)
	var fraction = line.t
	assert(g.SaveData.write(g))
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.set_physics_process(false)
	r = g.rail
	line = r.lines[0]
	assert(line.load==cargo and is_equal_approx(line.t,fraction))
	assert(is_equal_approx(line.wet,0.72))
	for i in 250: await physics_frame
	assert(line.direction==0 and line.t==0 and line.load==Vector2i.ZERO)
	assert(g.haul.piles.size()==1 and g.haul.piles.values()[0]==cargo)
	g.player.position = line.b+Vector3.UP*0.06
	press(g,KEY_F3)
	assert(line.direction==1)
	for i in 130: await physics_frame
	assert(line.t==1 and line.direction==0)
	g.camera.look_at(line.b+Vector3(0,0.12,0.01))
	press(g,KEY_O)
	assert(g.haul.cargo==cargo and is_equal_approx(g.haul.cargo_wet,0.72))
	press(g,KEY_F3)
	assert(line.load==cargo)
	g.terrain.excavate(Vector3(0,0,2),1.0)
	for i in 5: await physics_frame
	assert(line.broken)
	press(g,KEY_F4)
	assert(r.lines.is_empty())
	for i in 5: await physics_frame
	assert(g.haul.piles.size()==1 and g.haul.piles.values()[0]==cargo)
	# Exercise track placement inside a real excavated gallery.
	for z in range(-4,5):
		g.terrain.excavate(Vector3(3,-16,z),1.65)
	for i in 4: await physics_frame
	var floor_a = r.ray(Vector3(3,-16,3),Vector3(3,-19,3))
	var floor_b = r.ray(Vector3(3,-16,-3),Vector3(3,-19,-3))
	assert(floor_a and floor_b and r.can_build(floor_a.position,floor_b.position))
	g.keys.restore({KEY_B:KEY_F2,KEY_C:KEY_F3,KEY_X:KEY_F4})
	assert(g.keys.action(KEY_F2)==KEY_B and g.keys.action(g.keys.code_for(KEY_F2))==KEY_F2)
	g.free()
	for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
	print("RAILWAY PASS")
	quit()
