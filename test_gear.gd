extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var scene = load("res://main.tscn")
	var path = "user://gear_%d.save" % Time.get_ticks_usec()
	var g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	g.drill = true
	g.rewarded = true
	g.steel = true
	var book = g.menu.book
	var wave = preload("res://master_impact.gd")
	for i in 4:
		g.forge.ranks[i] = 3
		g.workshop.upgrades[i] = 1
		g.equip(i)
		var held = g.tool
		assert(held.kind==i and held.rank==3 and not held.lights.is_empty())
		assert(held.rear.get_child(0).mesh==held.GRIPS[[0,2,1,1][i]])
		for phase in [0.0,0.4,0.8,1.0]:
			held.animate(0.016,phase,0)
			var cuff_end = held.grip.transform * held.rear.transform * (held.cuff.transform * (Vector3.UP*0.067))
			assert(cuff_end.is_equal_approx(held.sleeve.transform*(Vector3.UP*0.5)))
			var bend = held.glove_material.get_shader_parameter("bend")
			assert(is_equal_approx(bend.determinant(),1.0))
		if i<2:
			assert(held.blades.size()==2)
			assert(held.blades[0].get_shader_parameter("steel")==(i==1))
		else:
			var cutter = held.auger()
			assert(cutter.surface_get_array_len(0)>500)
			var angle_before = held.bit.rotation.y
			held.animate(0.02,0.8,0)
			assert(held.bit.rotation.y!=angle_before)
		book.open(i)
		assert(book.view.visible and book.view.rig!=held and book.view.rig.rank==3)
		assert(book.view.viewport.world_3d!=g.get_world_3d())
		book.inspect(true)
		var last_count = 0
		for rank in 6:
			book.preview(rank)
			var model = book.view.rig
			assert(model.kind==i and model.rank==rank)
			assert(model.cuff==null and model.sleeve.get_child_count()==0)
			assert(model.lights.is_empty()==(rank<3))
			assert(model.get_child_count()==2 and model.display_only)
			var count = model.find_children("*","MeshInstance3D",true,false).size()
			assert(count>last_count)
			last_count = count
			assert(g.forge.level(i)==3 and held.rank==3)
		var angle = book.view.angle
		var press = InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		book.view._gui_input(press)
		var move = InputEventMouseMotion.new()
		move.relative = Vector2(100,0)
		book.view._gui_input(move)
		assert(book.view.angle>angle)
		var e = InputEventKey.new()
		e.pressed = true
		e.keycode = KEY_LEFT
		g._input(e)
		assert(book.sample==4 and g.tool.rank==3)
		e.keycode = KEY_ESCAPE
		g._input(e)
		assert(not book.inspecting and g.menu.visible)
		book.inspect(false)
		assert(not book.inspecting and book.view.rig.rank==3)
		g.menu.dismiss()
		var fx = wave.new()
		g.add_child(fx)
		fx.start(Vector3.ZERO,Vector3.RIGHT,i,held.hue())
		assert(fx.basis.y.normalized().is_equal_approx(Vector3.RIGHT))
		assert(fx.mesh.get_surface_count()==1)
		fx._process(0.3)
		assert(fx.is_queued_for_deletion())
	g.cash = 15000
	g.equip(2)
	g.workshop.improve(1)
	assert(g.tool.module==1)
	g.forge.ranks[2] = 4
	g.equip(2)
	g.workshop.freight = 1
	g.workshop.cargo = [0,41,1,41]
	g.bag = [41]
	g.held[41] = true
	assert(g.forge.from_storage(2).is_empty())
	g.held.clear()
	var start = g.player.position
	g.player.position.y = -2
	g.forge.withdraw(2)
	assert(g.bag.size()==1)
	g.player.position = start
	g.capacity = 1
	g.forge.withdraw(2)
	assert(g.bag.size()==1)
	g.capacity = 10
	book.open(2)
	book.withdraw()
	assert(g.bag==[41,41] and g.workshop.cargo==[0,1,41])
	g.forge.misses[2] = 7
	book.attempt()
	book.attempt()
	assert(g.tool.rank==5 and book.view.rank==5 and g.tool.module==1)
	g.menu.dismiss()
	g.dig(Vector3(0,0,4))
	assert(g.wave_delay>0)
	g.menu.show_page(-4)
	g.menu.settings.switches.reduced.button_pressed = true
	g.menu.dismiss()
	g.wave_delay = 0
	g.dig(Vector3(0,-3,4))
	assert(g.wave_delay==0)
	g.SaveData.write(g)
	g.free()
	g = scene.instantiate()
	g.save_path = path
	root.add_child(g)
	assert(g.tool.reduced and g.tool.rank==5 and g.tool.module==1)
	assert(g.workshop.cargo==[0,1,41])
	g.free()
	DirAccess.remove_absolute(path)
	print("GEAR PASS")
	quit()
