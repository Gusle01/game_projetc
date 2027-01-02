extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var t = g.terrain
	var shallow = {"normal":Vector3.BACK,"point":Vector3(0,-10,0)}
	var deep = {"normal":Vector3.BACK,"point":Vector3(0,-360,0)}
	var near_dent = t.dent(shallow,shallow.point+Vector3.RIGHT*0.72)
	assert(t.dent(deep,deep.point+Vector3.RIGHT*0.72).length()>near_dent.length())
	assert(t.dent(deep,deep.point+Vector3.UP*0.72).length()<near_dent.length())
	var a = g.atmosphere
	var w = a.seepage
	for i in 12:
		w.expose([Vector3i(i,-360,1)])
		if w.pulses>0: break
	assert(w.pulses==6 and t.mat.get_shader_parameter("spring").w==1)
	w.flow(0.1,false)
	assert(w.pulses==0 and t.mat.get_shader_parameter("spring").w==0)
	g.graphics.quality = 2
	g.tool.reduced = false
	a.disturb(deep.point,0.0)
	var dry = a.dust_age
	a.disturb(deep.point,0.8)
	assert(a.dust_age>0 and a.dust_age<dry)
	g.tool.reduced = true
	a.disturb(shallow.point,0.0)
	assert(a.dust_hit==deep.point)
	g.sound.space(1.0,false,0.8,220.0,1.0)
	var tight = g.sound.reverb.damping
	g.sound.space(1.0,false,0.8,220.0,8.0)
	assert(tight>g.sound.reverb.damping)
	g.drill = true
	g.equip(2)
	g.tool.contact(Color.BROWN,0.55)
	g.tool.contact(Color.BROWN,0.55)
	assert(g.tool.mud>0.55 and g.tool.blades[0].get_shader_parameter("mud")==g.tool.mud)
	g.tool.clean()
	assert(g.tool.mud==0 and g.tool.dirt==0)
	g.free()
	print("DEPTH RESPONSE PASS")
	quit()
