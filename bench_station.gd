extends Node3D

const BASIN = Vector3(-0.405,0,0)
const SCALE = Vector3(0.405,0,0)
var hands = []
var tool
var display = Label3D.new()
var pan = Node3D.new()
var wet = 0.0
var grams = 0
var on_scale = false
var depth = 0.11
var width = 0.08
var ripples = []
var water_finish = ShaderMaterial.new()

func block(parent,p,s,tint,metal=0.4):
	var obj = MeshInstance3D.new()
	obj.mesh = BoxMesh.new()
	obj.mesh.size = s
	obj.position = p
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 0.74-0.36*metal
	mat.metallic = metal
	mat.normal_enabled = true
	mat.normal_texture = tool.PAINT.normal_texture
	mat.normal_scale = 0.37
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE*3.0
	obj.material_override = mat
	parent.add_child(obj)
	return obj

func rod(p,end,r,color):
	var tube = tool.tube(self,(p+end)*0.5,p.distance_to(end),r,r,color)
	tube.basis = Basis(Quaternion(Vector3.UP,(end-p).normalized()))
	return tube

func build(g,raw):
	tool = g.tool
	grams = raw.x
	for i in range(-7,5):
		var board = block(self,Vector3(0,-0.192,i*0.197),Vector3(3.5,0.07,0.195),"926444")
		var wood = preload("res://nature/weathered_brown_planks.res").duplicate()
		wood.uv1_triplanar = true
		wood.uv1_scale = Vector3(1.25,1.0,1.9)
		wood.albedo_color = Color("a8896a")
		board.material_override = wood
	block(self,Vector3(0,-0.132,0),Vector3(0.414,0.05,0.48),"22292c")
	block(self,Vector3(0,-0.122,0),Vector3(0.397,0.05,0.454),"526169",0.8)
	for x in [-1,1]:
		for z in [-1,1]:
			rod(Vector3(x*0.18,-0.103,z*0.20),Vector3(x*0.18,-0.092,z*0.20),0.011,"b39159")
	# Enamel sink, pipe and brass control.
	block(self,BASIN+Vector3.DOWN*0.151,Vector3(0.36,0.012,0.44),"142d32")
	for side in [-1,1]:
		block(self,BASIN+Vector3(0.18*side,-0.088,0),Vector3(0.015,0.138,0.455),"839b99")
		block(self,BASIN+Vector3(0,-0.088,0.22*side),Vector3(0.36,0.138,0.015),"839b99")
	var water = MeshInstance3D.new()
	water.mesh = PlaneMesh.new()
	water.mesh.size = Vector2(0.35,0.42)
	water.position = BASIN+Vector3.DOWN*0.035
	water_finish.shader = preload("res://basin_water.gdshader")
	water.material_override = water_finish
	add_child(water)
	for i in 2:
		var ring = MeshInstance3D.new()
		ring.mesh = TorusMesh.new()
		ring.mesh.inner_radius = 0.96
		ring.mesh.outer_radius = 1.0
		ring.mesh.rings = 36
		ring.mesh.ring_segments = 6
		ring.material_override = StandardMaterial3D.new()
		ring.material_override.albedo_color = Color("76adb0")
		ring.position = BASIN+Vector3.DOWN*0.032
		add_child(ring)
		ring.hide()
		ripples.append(ring)
	var neck = BASIN+Vector3(0,0.245,-0.27)
	rod(neck,neck+Vector3.DOWN*0.40,0.021,"8e6945")
	rod(neck,neck+Vector3.BACK*0.27,0.019,"c7975c")
	rod(neck+Vector3.BACK*0.27,BASIN+Vector3.UP*0.205,0.022,"ab804f")
	rod(neck+Vector3.DOWN*0.155,neck+Vector3(-0.074,-0.155,0),0.012,"d49d68")
	block(self,neck+Vector3(-0.074,-0.155,0),Vector3(0.019,0.085,0.022),"953922")
	block(self,SCALE+Vector3(0,-0.118,0.025),Vector3(0.34,0.081,0.44),"18444b")
	add_child(pan)
	pan.position = SCALE
	block(pan,Vector3(0,-0.059,-0.02),Vector3(0.312,0.031,0.293),"99a9a9",0.82)
	block(pan,Vector3(0,-0.041,-0.02),Vector3(0.284,0.006,0.267),"5b7177")
	block(self,SCALE+Vector3(0,-0.074,0.193),Vector3(0.245,0.012,0.076),"061818")
	display.position = SCALE+Vector3(0,-0.065,0.193)
	display.rotation.x = -PI/2
	display.font_size = 54
	display.pixel_size = 0.00082
	display.modulate = Color("89ffd3")
	display.text = "0 g"
	add_child(display)
	for side in [-1,1]:
		var palm = Node3D.new()
		add_child(palm)
		var mat = tool.workwear(true)
		var strap = tool.make_hand(palm,mat)
		palm.get_child(0).mesh = tool.GRIPS[1]
		var sleeve = Node3D.new()
		add_child(sleeve)
		tool.part(sleeve,Vector3.ZERO,tool.canvas_shape(),"34463e").material_override = tool.workwear(false)
		hands.append([palm,strap,mat,sleeve,side])
	rest()

func hold(hand,p,basis,radius=0.0,pressure=0.0):
	hand[2].set_shader_parameter("squeeze",pressure)
	tool.fit_hand(hand[0],lerpf(0.0372,radius/0.72,pressure) if radius>0 else 0.0,0.0372 if radius>0 else 0.0)
	var side = hand[4]
	var palm = hand[0]
	# Rotate about the handle, keeping its axis fixed through the fingers.
	var line = Vector3(side*0.32,0.075,0.81)-p
	var z = line.slide(basis.y)
	if z.length_squared()>0.001:
		z = z.normalized()
		basis = Basis(basis.y.cross(z),basis.y,z)
	palm.transform = Transform3D(basis*(Basis.FLIP_X if side<0 else Basis.IDENTITY),p)
	palm.scale *= 0.72
	var wrist = palm.transform*tool.WRIST
	# Carry the forearm past the lower edge even on a cross-body reach.
	var elbow = Vector3(lerpf(wrist.x,side*0.42,0.60),0.06,0.81)
	var direction = (elbow-wrist).normalized()
	var straight = palm.basis.z.normalized()
	var bend = straight.angle_to(direction)
	if bend>0.52:
		elbow = wrist+straight.slerp(direction,0.52/bend)*wrist.distance_to(elbow)
	tool.bind_elbow(palm.transform,hand[1],hand[2],hand[3],elbow)
	var cloth = hand[3].get_child(0).material_override
	for mat in [hand[2],cloth]:
		mat.set_shader_parameter("damp",wet)
		mat.set_shader_parameter("buildup",tool.cloth_dust*(1.0-0.55*wet))
		mat.set_shader_parameter("residue",tool.cloth_tint)

func rest():
	for hand in hands:
		hold(hand,Vector3(hand[4]*0.235,-0.025,0.31),Basis.from_euler(Vector3(0.1,hand[4]*0.24,0)))

func wash(t,pivot):
	var left = smoothstep(0.06,0.26,t)
	var right = smoothstep(0.47,0.66,t)
	var back = smoothstep(0.79,0.96,t)
	var rub = smoothstep(0.23,0.30,t)*(1.0-smoothstep(0.43,0.49,t))
	for i in 2:
		var ring = ripples[i]
		var r = fposmod(t*8.0+0.5*i,1.0)
		ring.visible = rub>0.01
		ring.scale = Vector3(0.001+0.16*r,0.001+0.145*rub*(1.0-r),0.001+0.16*r)
	var dip = smoothstep(0.2,0.28,t)-smoothstep(0.4,0.49,t)
	water_finish.set_shader_parameter("time_step",t)
	water_finish.set_shader_parameter("silt",smoothstep(0.23,0.44,t)*(1.0-0.48*smoothstep(0.49,1.0,t)))
	var lifted = sin(left*PI)+sin(right*PI)+sin(back*PI)
	var weighed = right-back
	var pos = BASIN*(left-right)+SCALE*weighed
	pos.y = depth-0.097+0.104*lifted+0.046*weighed+dip*(-0.042+0.012*sin(t*TAU*10))
	pos.z += 0.025*dip*sin(t*TAU*7)
	pivot.position = pos
	pivot.rotation.z += 0.35*rub*sin(t*TAU*7)
	pan.position.y = -0.008*weighed
	on_scale = weighed>0.96
	display.text = "%d g"%grams if on_scale else "0 g"
	wet = smoothstep(0.23,0.40,t)*0.83
	for hand in hands:
		var side = hand[4]
		var contact = smoothstep(0,0.07,t)*(1.0-smoothstep(0.94,1.0,t))
		var grip = pos+Vector3(side*width,0.004,0.01+side*0.018*rub*sin(t*TAU*7))
		grip.x += side*0.047*(smoothstep(0.65,0.70,t)-smoothstep(0.75,0.80,t))
		hold(hand,Vector3(side*0.235,-0.025,0.31).lerp(grip,contact),Basis.from_euler(Vector3(0.42-0.63*contact,side*0.54,side*0.18*contact)))

	rub *= smoothstep(0.31,0.355,t)
	brush.visible = rub>0.05
	if brush.visible:
		brush.position = pos+Vector3(0.045*sin(t*TAU*16),depth-0.008,0.024)
		brush.rotation = Vector3(0.07,0.24*sin(t*TAU*12),-0.14)
		var palm = hands[1][0]
		var target = brush.position+Vector3(0.024,0.063,0.006)
		hold(hands[1],palm.position.lerp(target,rub),Basis.from_euler(Vector3(-0.18,0.57,-1.32*rub)))

func hammer_hand(hammer,weight):
	var pose = hammer.transform
	var right = pose*Vector3(0.271,0.072,0)
	var right_basis = Basis.from_euler(Vector3(0.1,0.24,0)).slerp(pose.basis*Basis(Vector3.BACK,-PI/2),weight)
	hold(hands[1],Vector3(0.235,-0.025,0.31).lerp(right,weight),right_basis,0.022,weight)
	var target = chisel.transform*Vector3.UP*0.098
	var left_basis = Basis.from_euler(Vector3(0.1,-0.24,0)).slerp(chisel.basis,weight)
	hold(hands[0],Vector3(-0.235,-0.025,0.31).lerp(target,weight),left_basis,0.021,weight)

var chisel
var brush

func make_tools():
	chisel = Node3D.new()
	brush = Node3D.new()
	add_child(chisel)
	add_child(brush)
	chisel.hide()
	brush.hide()
	# Origin at the cutting edge. Align the hammer with the steel cap.
	tool.tube(chisel,Vector3.UP*0.04,0.08,0.014,0.003,"bed0d8")
	tool.tube(chisel,Vector3.UP*0.116,0.095,0.021,0.021,"282b29")
	tool.tube(chisel,Vector3.UP*0.174,0.028,0.019,0.015,"57718b")
	tool.tube(chisel,Vector3.UP*0.192,0.012,0.024,0.023,"bed0d8")
	tool.tube(chisel,Vector3.UP*0.149,0.014,0.046,0.049,"b78d49")
	for j in 4: tool.tube(chisel,Vector3.UP*(0.076+j*0.018),0.004,0.023,0.023,"493630")
	block(brush,Vector3(0,0.043,0),Vector3(0.142,0.025,0.064),"9d6038",0.0)
	for i in 12:
		block(brush,Vector3((i-5.5)*0.011,0.016,0),Vector3(0.010,0.033,0.06),"cc9955" if i%3 else "865534",0.0)

func set_chisel(t,active):
	chisel.visible = active
	var press = smoothstep(0.53,0.61,t)*(1.0-smoothstep(0.61,0.75,t))
	chisel.position = Vector3(0,2*depth-0.10-0.014*press,0)
	chisel.position += Vector3(-0.19,-0.06,0.22)*(1.0-smoothstep(0.0,0.19,t)+smoothstep(0.76,1.0,t))
	chisel.rotation.z = 0.36
	return chisel.transform*Vector3.UP*0.198
