extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var a = g.atmosphere
	var fx = g.mining
	var t = g.terrain
	var center = Vector3(0,-16,3)
	for z in range(1,6):
		for x in [-1,1]:
			t.excavate(Vector3(x,-16,z),1.6)
	g.player.position = center+Vector3(0,-1.45,1)
	for tick in 3: await physics_frame
	a.update(0.0)
	a.enabled = false
	var adjusted = []
	for rate in [30,60,120]:
		a.adaptation = 0.0
		for j in rate*3: a.adjust_vision(1.0/rate,0.5,false)
		adjusted.append(a.adaptation)
	assert(adjusted[0]>0.6 and adjusted[0]<0.8)
	for value in adjusted: assert(is_equal_approx(value,adjusted[0]))
	a.enabled = true
	a.adjust_vision(0.6,0.5,false)
	assert(a.adaptation<0.45)
	assert(a.adjust_vision(0.1,0.5,true)==0 and a.adaptation==0)
	g.sound.space(1,false,0.43,12,3,8)
	var shallow = g.sound.reflections.tap2_level_db
	g.sound.space(1,false,0.43,410,3,8)
	assert(g.sound.reflections.tap2_level_db>shallow)
	var space = g.get_world_3d().direct_space_state
	var revision = t.revision
	var loot = g.deposits.loose.size()
	g.tool.reduced = false
	g.graphics.quality = 2
	fx.loosen(center)
	fx._physics_process(0.12)
	assert(fx.grit_delay>0 and fx.chips.is_empty())
	fx.loosen(center+Vector3.RIGHT)
	assert(fx.grit_origin==center)
	fx._physics_process(0.12)
	assert(fx.grit_delay==0 and fx.chips.size()==2)
	assert(fx.chips[0].node.global_position.y>center.y and fx.chips[0].velocity.y<0)
	fx.loosen(center)
	assert(fx.grit_delay==0)
	g.graphics.quality = 1
	assert(fx.shed_grit(space)==1)
	g.graphics.quality = 0
	assert(fx.shed_grit(space)==0)
	g.graphics.quality = 2
	g.tool.reduced = true
	assert(fx.shed_grit(space)==0)
	g.tool.reduced = false
	for i in 12: fx.shed_grit(space)
	assert(fx.chips.size()==16)
	assert(g.deposits.loose.size()==loot and t.revision==revision)
	fx.grit_origin = Vector3(0,-300,0)
	assert(fx.shed_grit(space)==0)
	g.free()
	print("CAVE PRESENCE PASS")
	quit()
