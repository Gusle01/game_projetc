extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	var fx = g.mining
	var t = g.terrain
	fx.lift_soil(Vector3.ZERO,Vector3.UP,Vector3.RIGHT,1,0)
	var mesh = fx.clod.mesh
	var strips = {}
	for uv in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		strips[uv.x] = true
	assert(strips.size()==3 and strips.has(0.5))
	fx.lift_soil(Vector3.ZERO,Vector3.UP,Vector3.RIGHT,1,1)
	assert(fx.clod.mesh==mesh)
	g.strike.planted = true
	t.mat.set_shader_parameter("spade_pry",1.0)
	g.strike.clear_plant(g)
	assert(not fx.clod.visible and t.mat.get_shader_parameter("spade_pry")==0)
	var cell = Vector3i(0,-16,0)
	g.steel = true
	g.equip(1)
	assert(g.strike.chip(g,cell,3,Vector3(cell),Vector3.BACK))
	var stroke = t.mat.get_shader_parameter("pick_strokes")[0]
	assert(is_equal_approx(stroke.length(),1.0) and absf(stroke.z)<0.001)
	g.drill = true
	g.equip(2)
	assert(g.strike.chip(g,cell,3,Vector3(cell)+Vector3.RIGHT*0.4,Vector3.BACK,true))
	var cache = t.mat.get_shader_parameter("pick_strokes")
	assert(cache[0]==Vector3.ZERO and cache[1].is_equal_approx(stroke))
	t.fractures.erase(cell)
	t.remember_cut(cell)
	assert(t.mat.get_shader_parameter("pick_strokes")[1]==Vector3.ZERO)
	for n in [Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3(1,1,0).normalized()]:
		var start = fx.powder_origin(Vector3.ZERO,n,0)
		var deep = fx.powder_origin(Vector3.ZERO,n,1)
		assert(deep.is_finite() and is_equal_approx(deep.dot(n),0.036))
		if absf(n.y)<1: assert(deep.y<start.y)
		else: assert(deep==start)
	if DisplayServer.get_name()!="headless":
		fx.cutting(Vector3.ZERO,Vector3.BACK,1,2,0.9,1)
		var stream = fx.tailings
		assert(stream.emitting and stream.amount==42)
		var jets = fx.swarf
		var speed = jets.initial_velocity_max
		var density = fx.drill_dust.color.a
		fx.cutting(Vector3.ZERO,Vector3.BACK,1,2,0.9,1,PI)
		assert(jets==fx.swarf and jets.initial_velocity_max<speed)
		assert(fx.drill_dust.color.a<density and jets.amount==20)
		fx.cutting(Vector3.ZERO,Vector3.BACK,1,2,0.9,0.01)
		assert(not jets.emitting and not fx.drill_dust.emitting)
		fx.cutting(Vector3.ZERO,Vector3.BACK,2,1,0.8,1)
		assert(fx.tailings==stream and stream.amount==18)
		fx.cutting(Vector3.ZERO,Vector3.UP,1,1,0.9,1)
		assert(not stream.emitting)
		fx.cutting(Vector3.ZERO,Vector3.BACK,1,1,0.05,1)
		assert(not stream.emitting)
		fx.cutting(Vector3.ZERO,Vector3.BACK,1,1,0.9,1)
		assert(stream.emitting and fx.drill_dust.emitting)
		fx.cutting(Vector3.ZERO,Vector3.BACK,1,0,0.9,1)
		assert(not stream.emitting and not fx.drill_dust.emitting)
	await process_frame
	g.free()
	print("CUT SURFACE PASS")
	quit()
