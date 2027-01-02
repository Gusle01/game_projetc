extends RefCounted

# Local +Z is the handle end. Both vehicles share the hopper and rim hardware.
const WOOD = preload("res://nature/weathered_brown_planks.res")
const PAINT = preload("res://workshop/rusty_painted_metal.res")
var materials = {}

func material(tint):
	if materials.has(tint): return materials[tint]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color.WHITE if tint=="wood" else Color(tint)
	m.metallic = 0.42
	m.roughness = 0.58
	if tint=="wood": m = WOOD
	elif tint in ["87969f","48443d","736050"]:
		m.normal_enabled = true
		m.normal_texture = PAINT.normal_texture
		m.normal_scale = 0.24 if tint=="87969f" else 0.6
		m.roughness_texture = PAINT.roughness_texture
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 0.81
		m.roughness = 0.48 if tint=="87969f" else 0.91
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE*2.0
	elif tint in ["246561","bc6929"]:
		m.normal_enabled = true
		m.normal_texture = PAINT.normal_texture
		m.roughness_texture = PAINT.roughness_texture
		m.albedo_color = Color(tint).lightened(0.19)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE*2.3
	materials[tint] = m
	return m

func piece(parent,p,mesh,tint):
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = material(tint)
	parent.add_child(obj)
	obj.position = p
	return obj

func box(parent,p,d,tint):
	var mesh = BoxMesh.new()
	mesh.size = d
	return piece(parent,p,mesh,tint)

func rod(parent,a,b,r,tint):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.height = a.distance_to(b)
	mesh.top_radius = r
	mesh.bottom_radius = r
	var obj = piece(parent,(a+b)*0.5,mesh,tint)
	obj.basis = Basis(Quaternion(Vector3.UP,(a-b).normalized()))
	return obj

func wheel(parent,at,r):
	var w = Node3D.new()
	parent.add_child(w)
	w.position = at
	var tire = TorusMesh.new()
	tire.inner_radius = r*0.72
	tire.outer_radius = r
	tire.rings = 28
	tire.ring_segments = 8
	piece(w,Vector3.ZERO,tire,"25272a").rotation.z = PI/2
	rod(w,Vector3.LEFT*0.042,Vector3.RIGHT*0.042,r*0.78,"495662")
	rod(w,Vector3.LEFT*0.066,Vector3.RIGHT*0.066,r*0.32,"d49a49")
	for i in 4:
		box(w,Vector3.ZERO,Vector3(0.095,0.023,r*1.46),"74818a").rotation.x = i*PI/4
	return w

# The hands roll around the same crossbar as the cart tips forward.
func push_basis(side,lift):
	var pose = Basis(Vector3.RIGHT,1.13*lift)*Basis(Vector3.BACK,side*PI/2)
	return (pose*Basis.FLIP_X if side<0 else pose).scaled(Vector3.ONE*0.82)

func push_grip(side):
	return Vector3(side*0.319,1.03,0.754)

func vehicle(mine):
	var body = Node3D.new()
	var tint = "bc6929" if mine else "246561"
	var wheels = []
	var base = 0.48 if mine else 0.54
	var h = 0.51 if mine else 0.38
	box(body,Vector3(0,base,0),Vector3(0.72,0.066,0.88),"36434b")
	for side in [-1,1]:
		var x = 0.386*side
		box(body,Vector3(x,base+h/2,0),Vector3(0.032,h,0.99),tint).rotation.z = -0.18*side
		box(body,Vector3(0,base+h/2,side*0.46),Vector3(0.78,h,0.032),tint).rotation.x = 0.13*side
		box(body,Vector3(0.42*side,base+h,0),Vector3(0.055,0.047,1.05),"76858c")
		box(body,Vector3(0,base+h,side*0.497),Vector3(0.87,0.048,0.053),"d6a14b")
		box(body,Vector3(0.31*side,base-0.062,0),Vector3(0.064,0.088,1.09),"36434b")
		for end in [-1,1]:
			box(body,Vector3(side*0.397,base+h/2,end*0.39),Vector3(0.048,h,0.053),"48545b").rotation.z = -0.18*side
			for y in [0.08,h-0.07]:
				rod(body,Vector3(side*0.32,base+y,end*0.44),Vector3(side*0.32,base+y,end*0.515),0.017,"bbbfbb")
			if mine: wheels.append(wheel(body,Vector3(side*0.32,0.30,end*0.32),0.18))
		if not mine:
			wheels.append(wheel(body,Vector3(side*0.43,0.27,-0.12),0.27))
			var center = push_grip(side)
			rod(body,Vector3(x,base,0.23),center+Vector3.RIGHT*side*0.122,0.028,"657988")
			if side==1: rod(body,push_grip(-1),center,0.021,"657988")
			rod(body,center-Vector3.RIGHT*0.14,center+Vector3.RIGHT*0.14,0.029,"27302f")
			for end in [-1,1]:
				rod(body,center+Vector3.RIGHT*end*0.112,center+Vector3.RIGHT*end*0.136,0.034,"c89146")
	var load_mesh = MeshInstance3D.new()
	body.add_child(load_mesh)
	load_mesh.position.y = base+0.031
	load_mesh.hide()
	return {"body":body,"wheels":wheels,"fill":load_mesh,"depth":h-0.031,"rise":null}

func fill(v,cargo,haul,wet=0.0,animate=false):
	if v.rise and v.rise.is_valid(): v.rise.kill()
	var empty = not v.fill.visible
	v.fill.visible = cargo!=Vector2i.ZERO
	if not v.fill.visible: return
	var count = haul.units(cargo)
	var stone = cargo.y/float(count)
	var fraction = count/float(haul.LIMIT)
	v.fill.mesh = haul.Spoil.bed(roundi(4.0*stone))
	haul.Spoil.dress(v.fill,wet,stone,0.67)
	var size = Vector3(0.317+0.062*fraction,v.depth*pow(fraction,0.75),0.383+0.063*fraction)
	if not animate or haul.game.tool.reduced:
		v.fill.scale = size
		return
	if empty: v.fill.scale = Vector3(0.19,0.008,0.22)
	v.rise = v.fill.create_tween()
	v.rise.tween_property(v.fill,"scale",size,0.21+wet*0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# Static track hardware shares a draw per finish. A branch has its own
# bounds so it can be culled independently. Never batch the moving points.
func track(parent,path,extension=false):
	var ties = ceili(path.length/0.43)
	var groups = {"wood":[],"87969f":[],"48443d":[],"736050":[],"e5a442":[]}
	var previous = []
	for i in range(0 if extension else -1,ties+2):
		var d = clampf(path.length*i/ties,0,path.length)
		var frame = path.frame(d)
		if i<0: frame.origin += frame.basis.z*0.46
		if i>ties: frame.origin -= frame.basis.z*0.46
		groups.wood.append(frame.translated_local(Vector3.UP*0.018).scaled_local(Vector3(1.01,0.09,0.155)))
		var pair = []
		for side in [-1,1]:
			var end = frame*Vector3(side*0.32,0.085,0)
			if previous:
				var start = previous[pair.size()]
				var segment = Transform3D(Basis.looking_at(end-start,frame.basis.y),(start+end)*0.5)
				var span = start.distance_to(end)+0.013
				groups["48443d"].append(segment.scaled_local(Vector3(0.043,0.052,span)))
				groups["87969f"].append(segment.translated_local(Vector3.UP*0.026).scaled_local(Vector3(0.066,0.019,span)))
			pair.append(end)
			var seat = frame.translated_local(Vector3(side*0.32,0.066,0))
			groups["736050"].append(seat.scaled_local(Vector3(0.165,0.013,0.114)))
			for offset in [-0.061,0.061]:
				groups["48443d"].append(seat.translated_local(Vector3(offset,0.014,0)).scaled_local(Vector3(0.023,0.021,0.029)))
			if i<0 or i>ties:
				groups.e5a442.append(frame.translated_local(Vector3(side*0.32,0.17,0)).scaled_local(Vector3(0.13,0.24,0.10)))
		previous = pair
		if i>=0 and i<=ties and not path.supports.is_empty():
			var depth = path.supports[roundi(float(i)*(path.supports.size()-1)/ties)]
			if depth>0.07:
				for side in [-1,1]:
					var post = frame.origin+frame.basis.x*side*0.32-Vector3.UP*depth*0.5
					groups.wood.append(Transform3D(Basis.IDENTITY,post).scaled_local(Vector3(0.13,depth+0.14,0.16)))
	var unit = BoxMesh.new()
	for finish in groups:
		var frames = groups[finish]
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = unit
		batch.instance_count = frames.size()
		for i in frames.size(): batch.set_instance_transform(i,frames[i])
		var group = MultiMeshInstance3D.new()
		group.multimesh = batch
		group.material_override = material(finish)
		parent.add_child(group)

func arms(tool,body):
	var rig = Node3D.new()
	body.add_child(rig)
	var hands = []
	for side in [-1,1]:
		var palm = Node3D.new()
		rig.add_child(palm)
		palm.position = push_grip(side)
		palm.basis = push_basis(side,0.0)
		var mat = tool.workwear(true)
		var cuff = tool.make_hand(palm,mat,preload("res://workshop/barrow_grip.res"))
		tool.fit_hand(palm,0.029/0.82,0.03596)
		var arm = Node3D.new()
		rig.add_child(arm)
		var canvas = tool.part(arm,Vector3.ZERO,tool.canvas_shape(),"34463e")
		canvas.scale = Vector3(0.86,1,0.86)
		canvas.material_override = tool.workwear(false)
		var upper = tool.part(rig,Vector3.ZERO,tool.canvas_shape(),"34463e")
		upper.material_override = canvas.material_override
		hands.append([palm,cuff,mat,arm,side,upper])
	return {"rig":rig,"hands":hands}

func turnout(parent,main,branch,cut):
	var fork = Node3D.new()
	parent.add_child(fork)
	fork.transform = main.frame(main.distances[cut])
	var right = fork.basis.x.dot(branch.points[-1]-main.points[-1])>0
	var side = -1 if right else 1
	var p = Vector3(0.78*side,0.16,0)
	box(fork,p-Vector3.UP*0.07,Vector3(0.40,0.19,0.46),"3f484f")
	rod(fork,p,p+Vector3.UP*0.77,0.046,"d69a40")
	for y in [0.14,0.36,0.58]:
		rod(fork,p+Vector3.UP*y,p+Vector3.UP*(y+0.09),0.05,"292c32")
	var states = []
	for i in 2:
		var path = main if i==0 else branch
		var group = Node3D.new()
		parent.add_child(group)
		var color = "53e4c4" if i==0 else "ffc255"
		var lamp = material(color)
		lamp.emission_enabled = true
		lamp.emission = Color(color)
		lamp.emission_energy_multiplier = 1.25
		var dir = path.tangent(path.distances[cut]+1.35)
		var anchor = fork.transform*(p+Vector3.UP*0.85)
		var arrow = box(group,anchor,Vector3(0.13,0.105,0.44),color)
		arrow.basis = Basis.looking_at(dir)
		for sign_x in [-1,1]:
			rod(group,anchor+dir*0.34,anchor+dir*0.095+arrow.basis.x*0.19*sign_x,0.048,color)
		var lever = fork.transform*(p+Vector3.UP*0.1)
		rod(group,lever,lever+Vector3.UP*0.35+fork.basis.z*(0.33 if i else -0.33),0.035,color)
		for j in 6:
			var d = path.distances[cut]+j*0.23
			var blade = box(group,path.position_at(d)+Vector3.UP*0.13,Vector3(0.073,0.021,0.218),color)
			blade.basis = path.frame(d).basis
		states.append(group)
	return states
