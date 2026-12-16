extends Node3D

var grip = Node3D.new()
var sleeve = Node3D.new()
var bit: Node3D
var age = 0.0
var kind = 0

func part(parent, pos, mesh, tint):
	var node = MeshInstance3D.new()
	node.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 0.56
	mat.emission_enabled = true
	mat.emission = Color(tint)*0.13
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = pos
	return node

func block(parent,pos,dimensions,tint):
	var mesh = BoxMesh.new()
	mesh.size = dimensions
	return part(parent,pos,mesh,tint)

func tube(parent,pos,length,r1,r2,tint):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 0
	mesh.height = length
	mesh.top_radius = r1
	mesh.bottom_radius = r2
	return part(parent,pos,mesh,tint)

func _ready():
	# Keep the entire first-person rig within the body collision radius.
	scale = Vector3.ONE*0.23
	add_child(grip)
	add_child(sleeve)
	tube(sleeve,Vector3.ZERO,1,0.078,0.11,"255363")
	tube(sleeve,Vector3.UP*0.38,0.12,0.084,0.09,"f3a93d")
	tube(sleeve,Vector3.UP*0.47,0.09,0.077,0.085,"293543")

func glove(pos,dims,tint):
	var node = part(grip,pos,SphereMesh.new(),tint)
	node.scale = dims
	return node

func equip(index):
	kind = index
	for child in grip.get_children(): child.queue_free()
	glove(Vector3(0.043,0,0),Vector3(0.12,0.17,0.15),"754737")
	for i in 4:
		glove(Vector3(-0.012,0.054-i*0.035,0.035),Vector3(0.122,0.045,0.092),"a96438").rotate_z(0.08)
	glove(Vector3(-0.047,0.043,-0.015),Vector3(0.067,0.114,0.088),"e09549").rotate_z(-0.65)
	if index<2: shovel(index==1)
	else: drill(index==3)
	animate(0,0,0)

func shovel(steel):
	var rim = "69e3dd" if steel else "d5e4ea"
	tube(grip,Vector3.UP*0.08,0.6,0.029,0.033,"39455a" if steel else "b16a35")
	for h in [0.1,0.245,0.29]:
		tube(grip,Vector3.UP*h,0.026,0.037,0.037,"efac49")
	if steel:
		for side in [-1,1]:
			block(grip,Vector3(0.103*side,0.412,0.052),Vector3(0.022,0.19,0.028),rim).rotation.z = -side*0.1
		for i in 3:
			block(grip,Vector3(0.046*(i-1),0.568,0.012),Vector3(0.032,0.092,0.032),rim)
	blade(false,"335270" if steel else "748da4")
	blade(true,rim)
	tube(grip,Vector3(0,0.34,0.021),0.17,0.018,0.04,"4a6171")
	for h in [0.32,0.38]:
		block(grip,Vector3(0,h,0.052),Vector3.ONE*0.013,rim)

func blade(edge,tint):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-5,5):
		for index in [0,1,2,2,1,3]:
			var t = (i+index%2)/5.0
			var end = 0.59-0.078*t*t
			var h = end if index>=2 else end-0.026
			if not edge: h = end-0.026 if index>=2 else 0.31+0.038*pow(t,6)
			st.add_vertex(Vector3(t*0.145,h,t*t*0.053))
	st.generate_normals()
	var scoop = part(grip,Vector3.ZERO,st.commit(),tint)
	scoop.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED

func drill(solar):
	var casing = "753852" if solar else "e58b2d"
	var accent = "ffce48" if solar else "64dfe5"
	tube(grip,Vector3.ZERO,0.28,0.042,0.05,"283443")
	var motor = Node3D.new()
	grip.add_child(motor)
	motor.position = Vector3(0,0.18,-0.08)
	motor.rotation.x = -PI/2
	tube(motor,Vector3.ZERO,0.38,0.105,0.124,casing)
	for h in [-0.19,-0.155,0.12,0.19]:
		tube(motor,Vector3.UP*h,0.028,0.127,0.127,"263747")
	for h in [-0.21,-0.08,0.155]:
		var band = tube(motor,Vector3.UP*h,0.024,0.122,0.122,accent)
		band.material_override.emission = Color(accent)*0.75
	tube(motor,Vector3.DOWN*0.235,0.035,0.108,0.085,"36445a")
	tube(motor,Vector3.DOWN*0.256,0.012,0.044,0.044,accent)
	if solar:
		for i in 8:
			var angle = TAU*i/8
			var fin = block(motor,Vector3(sin(angle)*0.138,0.018,cos(angle)*0.138),Vector3(0.022,0.19,0.057),accent)
			fin.rotation.y = angle
			fin.material_override.emission = Color("ff9524")*0.6
	else:
		for j in 4:
			block(motor,Vector3(-0.107,-0.033+j*0.03,0),Vector3(0.035,0.012,0.11),"273647")
	bit = Node3D.new()
	motor.add_child(bit)
	for j in 7:
		var r = 0.094-j*0.012
		tube(bit,Vector3.UP*(0.236+0.045*j),0.054,r*0.65,r,"bed0d8" if j%2 else "57718b").rotation.y = j*0.25

func animate(dt, swing, speed):
	age += dt
	var k = sin(PI*pow(swing/0.24,2.0))
	var sway = 0.004*sin(age*2)+speed*0.002*sin(age*10)
	grip.position = Vector3(0.48,-0.408+sway,-0.62)
	if kind<2:
		grip.position += Vector3(-0.16,0.065,-0.13)*k
		grip.rotation = Vector3(-0.68-1.2*k,0.06,0.27-0.25*k)
	else:
		grip.position += Vector3(-0.06,0.018,-0.09)*k
		grip.rotation = Vector3(-0.17,0.48,0.03*sin(swing*160))
		if swing>0: bit.rotate_y(dt*(18+24*swing/0.24))
	# Rebound just after the forward stroke. Keep the camera and aim steady.
	var recoil = sin(PI*clampf(swing/0.145,0,1))
	grip.position.z += recoil*(0.055 if kind<2 else 0.033)
	grip.rotation.x += recoil*(0.13 if kind<2 else 0.045)
	var wrist = grip.position + Vector3(0.046,-0.015,0.045)
	var elbow = Vector3(0.57,-0.56,-0.1)
	sleeve.position = (wrist+elbow)*0.5
	sleeve.basis = Basis(Quaternion(Vector3.UP,(wrist-elbow).normalized()))
	sleeve.scale.y = wrist.distance_to(elbow)
