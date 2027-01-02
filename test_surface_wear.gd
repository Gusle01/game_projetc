extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = "user://soil_%d_%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	var tool = g.tool
	g.equip(0)
	tool.contact(Color.SADDLE_BROWN,1.0,3)
	var pigment = tool.dirt
	g.equip(1)
	assert(tool.dirt==0 and tool.glove_mud==1.0)
	tool.contact(Color.SLATE_GRAY,0.4)
	tool.dry_soil(6.0)
	assert(tool.mud>0 and tool.mud<0.4)
	assert(tool.glove_material.get_shader_parameter("smear")==tool.glove_mud)
	var wet = tool.mud
	var abrasion = tool.abrasion
	var layers = tool.arm_dust
	assert(layers.y>layers.x and layers.x>0.0)
	assert(g.SaveData.write(g))
	tool.clean()
	g.equip(0)
	assert(g.SaveData.restore(g))
	assert(tool.kind==1 and is_equal_approx(tool.mud,wet))
	assert(tool.arm_dust.is_equal_approx(layers))
	assert(tool.dust_color.is_equal_approx(Color.SLATE_GRAY))
	g.equip(0)
	assert(is_equal_approx(tool.dirt,pigment) and is_equal_approx(tool.mud,0.875))
	tool.dry_soil(50.0)
	assert(tool.glove_mud==0 and tool.mud==0 and tool.cloth_dust>0)
	assert(tool.blades[0].get_shader_parameter("mud")==0)
	g.equip(1)
	assert(tool.dirt>0 and tool.mud==0)
	g.home()
	assert(tool.dirt==0 and tool.cloth_dust==0 and tool.residue_by_tool.is_empty())
	tool.contact(Color.SADDLE_BROWN,1.0)
	abrasion = tool.abrasion
	var state = tool.soil_state()
	var legacy = state.duplicate(true)
	legacy.erase("arms")
	tool.restore_soil(legacy)
	assert(tool.arm_dust==Vector2.ZERO and tool.cloth_dust==state.cloth[0])
	tool.restore_soil({"arms":Vector2(NAN,1)})
	assert(tool.arm_dust==Vector2.ZERO)
	for rate in [30,60,120]:
		tool.restore_soil(state)
		for frame in 12*rate: tool.dry_soil(1.0/rate)
		assert(absf(tool.mud-2.0/3.0)<0.008)
		assert(absf(tool.glove_mud-14.0/26.0)<0.01)
	tool.restore_soil({"cloth":[null],"tools":{"bad":1}})
	assert(tool.dirt==0 and tool.glove_mud==0)
	tool.restore_soil(state)
	tool.restore_soil({})
	assert(tool.dirt==0 and tool.cloth_dust==0 and is_equal_approx(tool.abrasion,abrasion))
	var a = g.atmosphere
	g.graphics.quality = 2
	tool.reduced = false
	var hit = Vector3(0,-18,0)
	a.disturb(hit,0.0,Vector3.BACK,Color.SLATE_GRAY)
	var start = a.cloud_position()
	a.dust_age *= 0.5
	assert(a.cloud_position().z>start.z and a.cloud_position().y>start.y)
	var path = g.save_path
	g.free()
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("SURFACE WEAR PASS")
	quit()
