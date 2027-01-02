extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var tool = preload("res://equipment.gd").new()
	root.add_child(tool)
	var buckle = preload("res://cuff_buckle.gd").build()
	assert(buckle==preload("res://cuff_buckle.gd").build())
	var mesh = buckle.surface_get_arrays(0)
	var indices = mesh[Mesh.ARRAY_INDEX]
	for j in range(0,indices.size(),3):
		var p = mesh[Mesh.ARRAY_VERTEX][indices[j]]
		var q = mesh[Mesh.ARRAY_VERTEX][indices[j+1]]
		var r = mesh[Mesh.ARRAY_VERTEX][indices[j+2]]
		var normal = mesh[Mesh.ARRAY_NORMAL][indices[j]]
		assert((r-p).cross(q-p).dot(normal)>0)
	var loads = []
	for fps in [30,60,120]:
		tool.equip(1)
		tool.reduced = false
		assert(tool.shoulder_load==Vector2.ZERO and tool.shoulder_speed==Vector2.ZERO)
		for frame in fps/10: tool.settle_shoulders(1.0/fps,Vector2(0.4,0.9),1.12)
		assert(tool.shoulder_load.x>0 and tool.shoulder_load.y<0.9)
		loads.append(tool.shoulder_load)
		for frame in fps: tool.settle_shoulders(1.0/fps,Vector2.ZERO,1.12)
		assert(tool.shoulder_load.length()<0.0001)
	for load_at in loads: assert(load_at.is_equal_approx(loads[0]))
	for kind in 4:
		tool.equip(kind)
		tool.reduced = false
		var relaxed = tool.shoulder_for(1)
		tool.fatigue = 1.0
		assert(tool.shoulder_for(1).y<relaxed.y)
		tool.fatigue = 0.0
		tool.resistance = 1.1
		tool.drilling = kind>=2
		tool.pressure = 1.0
		tool.scoop_load = 0.9
		for i in 24: tool.animate(1.0/60,1.0-i/48.0,0)
		var rear = tool.sleeve.get_child(0)
		var front = tool.left_sleeve.get_child(0)
		var a = rear.get_instance_shader_parameter("fold")
		var b = front.get_instance_shader_parameter("fold")
		assert(a.is_finite() and b.is_finite() and a!=b)
		assert(tool.shoulder_load.length()>0.01)
		if kind>=2:
			assert(tool.handles.size()==2 and tool.handles[1].get_instance_shader_parameter("pressure")>0.0)
		else:
			var grip = tool.blades[1].get_shader_parameter("grasp")
			assert(is_equal_approx(grip.y,tool.support.position.y))
		tool.reduced = true
		tool.animate(1.0/60,0,0)
		assert(rear.get_instance_shader_parameter("fold")==Vector3.ZERO)
		assert(tool.shoulder_load==Vector2.ZERO and tool.shoulder_speed==Vector2.ZERO)
	tool.free()
	print("SHOULDER RESPONSE PASS")
	quit()
