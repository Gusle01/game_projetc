extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	g.rewarded = true
	var a = g.atmosphere
	var t = g.tool
	var dt = 1.0/60
	g.player.position = Vector3(0,-17.45,2.18)
	g.graphics.quality = 2
	t.reduced = false
	for kind in [0,2,3,1]:
		g.equip(kind)
		t.animate(dt,0,0)
		a.update(dt)
		assert(t.shadow_rig.visible==a.advanced)
		assert(t.shadow_rig.get_child_count()==(1 if kind==0 else 2))
		for part in t.shadow_rig.get_children():
			assert(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	g.camera.rotation.x -= 0.10
	var camera = g.camera.global_transform
	a.update(dt)
	assert(a.head_lag.x>0 and g.camera.global_transform==camera)
	var axis = -a.beam.basis.z
	assert(axis.is_equal_approx(g.terrain.mat.get_shader_parameter("lamp_axis")))
	assert(axis.is_equal_approx(a.dust.mesh.material.get_shader_parameter("lamp_axis")))
	for i in 30: a.update(dt)
	assert(a.head_lag.length()<0.0001)
	t.reduced = true
	a.update(dt)
	assert(not t.shadow_rig.visible and a.beam.light_projector==null)
	t.reduced = false
	g.graphics.quality = 0
	a.update(dt)
	assert(not t.shadow_rig.visible and not a.dust.visible)
	a.enabled = false
	a.update(dt)
	assert(not a.beam.visible and not a.tracking_head)
	g.sound.space(1.0,false,0.6,35,2)
	var narrow = g.sound.reverb.predelay_msec
	g.sound.space(1.0,false,0.6,35,7)
	assert(g.sound.reverb.predelay_msec>narrow)
	var mark = {"point":Vector3.ZERO,"normal":Vector3.BACK}
	assert(g.strike.same_notch(mark,Vector3.FORWARD*0.14,Vector3.BACK))
	assert(not g.strike.same_notch(mark,Vector3.RIGHT*0.2,Vector3.BACK))
	for fps in [30,60,120]:
		var start
		for guided in [false,true]:
			g.equip(1)
			t.guided_cut = guided
			for frame in fps+1:
				t.windup = frame/float(fps)
				t.animate(1.0/fps,0,0)
				if frame==fps/3:
					if guided: assert(t.grip.position.y<start)
					else: start = t.grip.position.y
				var tip = t.grip.transform*t.POINT
				var silhouette = t.grip.transform*t.shadow_rig.transform*t.POINT
				assert(silhouette.normalized().is_equal_approx(tip.normalized()))
				if frame==fps: assert(tip.distance_to(Vector3(0,0,-1.32))<0.006)
	g.free()
	print("HEADLAMP PASS")
	quit()
