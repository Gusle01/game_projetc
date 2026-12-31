extends Node3D

# Camera-space axes, independent of the pick's reflected grip.
const TIP = Vector3(0,0,-1.49)
const CAP = 0.43
const FACE = Vector3(0,0.34,-0.145)
var chisel = Node3D.new()
var hammer = Node3D.new()
var hands = []
var tool
var phase = 0.0
var placement = 0.0
var recovery = 0.0
var shadows = Node3D.new()
var silhouettes = []

func setup(owner_tool):
	tool = owner_tool
	basis = Basis.FLIP_X
	add_child(chisel)
	add_child(hammer)
	tool.tube(chisel,Vector3.UP*0.07,0.14,0.027,0.004,"bed0d8")
	tool.tube(chisel,Vector3.UP*0.245,0.23,0.037,0.036,"282b29")
	for i in 7:
		tool.tube(chisel,Vector3.UP*(0.15+i*0.028),0.008,0.038,0.038,"493630")
	tool.tube(chisel,Vector3.UP*0.331,0.033,0.101,0.082,"cf902a")
	tool.tube(chisel,Vector3.UP*0.35,0.007,0.099,0.10,"ffc454")
	tool.tube(chisel,Vector3.UP*0.382,0.071,0.031,0.039,"748da4")
	tool.tube(chisel,Vector3.UP*0.419,0.022,0.046,0.043,"bed0d8")
	var handle = tool.tube(hammer,Vector3.UP*0.105,0.53,0.032,0.036,"925733")
	handle.material_override = tool.blade_material(false)
	handle.material_override.set_shader_parameter("shaft",true)
	for h in [-0.14,0.142,0.247]:
		tool.collar(hammer,h,0.016,0.039,"493630")
	var head = tool.block(hammer,Vector3.UP*0.34,Vector3(0.121,0.127,0.196),"57718b")
	head.material_override = tool.blade_material(true)
	for side in [-1,1]:
		for row in 2:
			var end = tool.tube(hammer,Vector3(0,0.34,side*(0.11+0.023*row)),0.024,0.065,0.062,"bed0d8" if row else "748da4")
			end.rotation.x = PI/2
			end.mesh.radial_segments = 10
	add_child(shadows)
	shadows.scale = Vector3.ONE*tool.SHADOW_SCALE
	for source in [chisel,hammer]:
		var pivot = Node3D.new()
		shadows.add_child(pivot)
		silhouettes.append(pivot)
		for body in source.get_children():
			if body.mesh is CylinderMesh and body.mesh.height<0.06: continue
			var proxy = MeshInstance3D.new()
			proxy.mesh = body.mesh
			proxy.transform = body.transform
			proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			pivot.add_child(proxy)
	for side in [-1,1]:
		var palm = Node3D.new()
		add_child(palm)
		var mat = tool.left_glove if side<0 else tool.glove_material
		var cuff = tool.make_hand(palm,mat,tool.SUPPORT_GRIPS[1] if side<0 else tool.GRIPS[2])
		tool.fit_hand(palm,0.037 if side<0 else 0.035,0.03596 if side<0 else 0.0372)
		hands.append([palm,cuff,mat,tool.left_sleeve if side<0 else tool.sleeve,side])

func hold(hand,center,axis):
	var palm = hand[0]
	var side = hand[4]
	var wrist_dir = Vector3(side*0.85,-0.50,0.84).slide(axis).normalized()
	var local: Transform3D
	var wrist: Vector3
	var elbow: Vector3
	var shoulder = tool.shoulder_for(-side)
	# Both tools retreat below the camera. Re-solve the palm around
	# the handle as the wrist passes the shoulder's height.
	for i in 3:
		var pose = Basis(axis.cross(wrist_dir),axis,wrist_dir)
		if side<0: pose *= Basis.FLIP_X
		palm.transform = Transform3D(pose,center)
		local = transform*palm.transform
		wrist = local*tool.WRIST
		var line = (shoulder-wrist).normalized()
		var distance = clampf(wrist.distance_to(shoulder),0.1,tool.UPPER_ARM+tool.FOREARM-0.001)
		var along = (tool.FOREARM**2-tool.UPPER_ARM**2+distance**2)/(2*distance)
		var pole = Vector3(-side*1.1,-0.54,0).slide(line).normalized()
		elbow = wrist+line*along+pole*sqrt(maxf(0,tool.FOREARM**2-along**2))
		var projected = (basis.transposed()*(elbow-wrist)).slide(axis)
		if projected.length_squared()>0.001: wrist_dir = projected.normalized()
	# Carry the cuff's line through the lower frame on a long reach.
	var end = wrist+(elbow-wrist)*1.36
	tool.bind_elbow(local,hand[1],hand[2],hand[3],end)

func pose_tools():
	var quiet = tool.reduced
	var lift = smoothstep(0.0,0.62,phase)*(1.0-smoothstep(0.62,1.0,phase))
	var recoil = sin(PI*smoothstep(0.0,0.27,phase))
	var axis = Vector3(0.47,-0.33,0.83).normalized()
	var seat = 0.0 if quiet else 1.0-smoothstep(0.0,0.5,placement)
	var tip = TIP+Vector3(-0.17,-0.36,0.24)*seat
	var retreat = smoothstep(0.0,0.23,0.25-recovery) if recovery>0 else 0.0
	tip += Vector3(0,-1.22,0.25)*retreat
	if not quiet and placement>=1.0: tip += axis*0.013*recoil
	chisel.transform = Transform3D(Basis(Quaternion(Vector3.UP,axis)),tip)
	var cap = tip+axis*CAP
	var x = Vector3.UP.cross(axis).normalized()
	var contact = Basis(x,axis.cross(x),axis)
	var arc = (0.45*lift+0.085*recoil)*(0.13 if quiet else 1.0)
	var square = contact*Basis(Vector3.BACK,0.78+0.46*retreat)
	hammer.basis = square*Basis(Vector3.BACK,-arc*0.97)*Basis(Vector3.RIGHT,arc)
	hammer.position = cap-square*FACE
	hammer.position += (axis*0.10+Vector3.RIGHT*0.21+Vector3.UP*0.175)*arc
	shadows.visible = tool.shadow_rig.visible
	if shadows.visible:
		silhouettes[0].transform = chisel.transform
		silhouettes[1].transform = hammer.transform
	hold(hands[0],tip+axis*0.216,axis)
	hold(hands[1],hammer.position,hammer.basis.y)
	hands[0][2].set_shader_parameter("squeeze",0.67)
	hands[1][2].set_shader_parameter("squeeze",0.48+0.46*(1.0-lift))
