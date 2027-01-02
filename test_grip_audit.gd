extends SceneTree

var peaks = {}
var previous = {}
var changes = {}
var tool

func _initialize(): run.call_deferred()

func check(label,pose,arm):
	var elbow = arm.transform*(Vector3.DOWN*0.5)
	var angle = rad_to_deg(pose.basis.z.angle_to(elbow-pose*tool.WRIST))
	assert(is_finite(angle))
	if previous.has(label):
		var turn = rad_to_deg(previous[label].angle_to(pose.basis.z))
		changes[label] = maxf(changes.get(label,0.0),turn)
	previous[label] = pose.basis.z
	peaks[label] = maxf(peaks.get(label,0.0),angle)

func pair(label,hands,base=Transform3D.IDENTITY):
	for hand in hands: check(label+str(hand[4]),base*hand[0].transform,hand[3])

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.steel = true
	g.drill = true
	g.rewarded = true
	tool = g.tool
	for kind in [0,2,3,1]:
		g.equip(kind)
		assert(tool.kind==kind)
		for fps in [30,60,120]:
			for quiet in [false,true]:
				tool.reduced = quiet
				for moving in [false,true]:
					tool.resistance = 1.0 if moving else 0.0
					tool.lowered = float(moving)
					previous.clear()
					for i in range(-fps,fps+1):
						tool.drilling = kind>=2 and moving and abs(i)<fps*0.64
						tool.pressure = 1.0 if tool.drilling else 0.0
						tool.percussion += 125.0/fps
						tool.windup = clampf(1.0+float(i)/fps,0,1) if i<0 else 0.0
						tool.animate(1.0/fps,1.0-float(i)/fps if i>=0 else 0.0,4.0 if moving else 0.0)
						if kind==0:
							assert(tool.rear.position==Vector3.DOWN*0.24 and tool.rear.basis.y.is_equal_approx(Vector3.RIGHT))
						else:
							assert(tool.rear.position==Vector3.ZERO and tool.rear.basis.y.is_equal_approx(Vector3.UP))
						assert(tool.support.basis.y.is_equal_approx(Vector3.UP))
						if kind>=2: assert(tool.support.position==tool.SIDE_HANDLE)
						check(str(kind)+" rear",tool.grip.transform*tool.rear.transform,tool.sleeve)
						check(str(kind)+" front",tool.grip.transform*tool.support.transform,tool.left_sleeve)
	# Keep a separate budget for the shaft grips. Bench and cart rigs
	# have different geometry and retain their own limits below.
	for kind in 4:
		for hand in [" rear"," front"]:
			var grip_id: String = str(kind)+hand
			assert(peaks[grip_id]<32.0 and changes[grip_id]<12.0)
	tool.reduced = false
	tool.begin_precision()
	var rig = tool.precision_rig
	for i in 121:
		rig.phase = i/120.0
		rig.placement = minf(i/30.0,1)
		rig.pose_tools()
		pair("precision",rig.hands,rig.transform)
	for i in 15:
		rig.recovery = 0.25-i/60.0
		rig.pose_tools()
		pair("release",rig.hands,rig.transform)
	tool.end_precision()
	g.bag = [5]
	var v = preload("res://bench_view.gd").new()
	g.add_child(v)
	var lot = g.assay.split(g,5)
	v.prepare(g,5,lot)
	v.place()
	v.begin_motion()
	for i in 121:
		v.rinse(i/120.0)
		pair("wash",v.station.hands)
	for i in 121:
		v.strike_pose(i/120.0)
		pair("hammer",v.station.hands)
	v.quiet = true
	v.split(lot.parts)
	v.start_sift()
	for i in 121:
		v.sift_pose(i/120.0)
		pair("sieve",v.station.hands)
	v.free()
	g.player.position = Vector3(0,0.55,5)
	for i in 4: await physics_frame
	var key = InputEventKey.new()
	key.keycode = KEY_F2
	key.pressed = true
	g._input(key)
	for load_size in [0,4,8]:
		g.haul.cargo = Vector2i(load_size,load_size)
		g.rail.push_pose()
		pair("cart",g.rail.arms.hands)
	g.rail.tip()
	assert(g.rail.tipping)
	for i in 100:
		g.rail.advance(1.0/60)
		for hand in g.rail.arms.hands:
			assert(hand[0].position==g.rail.art.push_grip(hand[4]))
			assert(is_equal_approx(absf(hand[0].basis.y.normalized().x),1.0))
		pair("tip",g.rail.arms.hands)
	for label in peaks:
		print(label," peak ",snappedf(peaks[label],0.1),"  step ",snappedf(changes[label],0.1))
		assert(peaks[label]<42.0,label)
		assert(changes[label]<26.0,label)
	g.free()
	print("GRIP AUDIT PASS")
	quit()
