extends Node3D

const SKIN = ["f3bc8a","c98562","f9c386","e2ac7e","ae704b","dba373","efbb96","cb8861"]
const HAIR = ["85412b","302532","ce7641","d4d3bd","322438","573327","543321","453139"]
const COATS = ["e78735","347482","cc5255","7563aa","39445a","e19131","3f9a82","ac5f42"]
var head = Node3D.new()
var eyes = []
var arms = []
var age = 0.0
var phase = 0.0
var mouth
var speaking = 0.0
var quiet = false
var brows = []
var gesture = 0.0
var settings
var greeted = false

static func ball(parent,pos,dims,col):
	var mesh = SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 7
	var node = MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	node.position = pos
	node.scale = dims
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(col)
	mat.roughness = 0.82
	node.material_override = mat
	return node

func build(i):
	phase = i*1.74
	var coat = COATS[i]
	var hair = HAIR[i]
	var skin = SKIN[i]
	add_child(head)
	head.position.y = 1.48
	ball(self,Vector3(0,0.88,0),Vector3(0.71,0.92,0.52),coat)
	ball(self,Vector3(0,1.2,0),Vector3(0.59,0.16,0.54),"ffd16e" if i%2 else "497877")
	ball(self,Vector3(0,0.91,0.16),Vector3(0.46,0.6,0.27),"f5ddac" if i in [2,3] else "423b42")
	ball(head,Vector3.ZERO,Vector3(0.71,0.66,0.65),skin)
	ball(head,Vector3(0,0.1,-0.09),Vector3(0.76,0.63,0.61),hair)
	ball(head,Vector3(0,-0.048,0.323),Vector3(0.09,0.066,0.056),"c47750")
	mouth = ball(head,Vector3(0,-0.131,0.30),Vector3(0.109,0.038,0.029),"7c3740")
	for side in [-1,1]:
		ball(self,Vector3(side*0.16,0.39,0),Vector3(0.275,0.73,0.31),"284052")
		ball(self,Vector3(side*0.17,0.12,0.06),Vector3(0.32,0.25,0.46),"4e3733")
		var arm = Node3D.new()
		add_child(arm)
		arms.append(arm)
		arm.position = Vector3(0.33*side,1.11,0)
		ball(arm,Vector3(0,-0.16,0),Vector3(0.25,0.51,0.26),coat)
		ball(arm,Vector3(0,-0.4,0.03),Vector3(0.22,0.23,0.23),skin)
		ball(head,Vector3(0.335*side,0,0),Vector3(0.12,0.165,0.18),skin)
		ball(head,Vector3(side*0.19,-0.07,0.265),Vector3(0.106,0.04,0.025),"ed906d")
		var eye = Node3D.new()
		eyes.append(eye)
		head.add_child(eye)
		eye.position = Vector3(0.126*side,0.012,0.303)
		ball(eye,Vector3.ZERO,Vector3(0.065,0.094,0.046),"261e26")
		ball(eye,Vector3(-0.009,0.017,0.021),Vector3.ONE*0.018,"fff5df")
		var brow = ball(head,Vector3(0.125*side,0.105,0.29),Vector3(0.114,0.036,0.036),hair)
		brow.rotate_z(side*0.12)
		brows.append(brow)
		ball(head,Vector3(side*0.051,-0.122,0.299),Vector3(0.044,0.023,0.024),"7c3740").rotate_z(side*0.58)
		ball(arm,Vector3(0,-0.305,0.01),Vector3(0.242,0.115,0.237),"ffd88e")
		ball(self,Vector3(side*0.122,1.157,0.24),Vector3(0.26,0.16,0.108),["457677","ffd168","cf354a","765099","e59544"][i%5]).rotate_z(side*0.34)
		if i in [0,3,7]:
			var rim = TorusMesh.new()
			rim.inner_radius = 0.088
			rim.outer_radius = 0.101
			rim.rings = 18
			rim.ring_segments = 5
			var frame = ball(head,Vector3(0.118*side,0.01,0.335),Vector3.ONE,"412c27")
			frame.mesh = rim
			frame.rotate_x(PI/2)
		if i in [0,5]:
			ball(head,Vector3(0.066*side,-0.092,0.326),Vector3(0.16,0.068,0.06),hair).rotate_z(-side*0.26)
		if i in [1,6]:
			ball(head,Vector3(side*0.326,-0.1,-0.06),Vector3(0.17,0.53,0.3),hair)
	if i in [2,3]:
		for j in range(-2,3):
			ball(head,Vector3(j*0.137,0.34-abs(j)*0.036,0),Vector3(0.32,0.43,0.57),"fff2d9" if i==2 else hair)
	else:
		var color = "dfaa58" if i in [0,6,7] else coat
		ball(head,Vector3(0,0.26,0),Vector3(0.81,0.47,0.77),color)
		ball(head,Vector3(0,0.203,0.045),Vector3(1.04 if i==6 else 0.88,0.083,0.91),color)
		ball(head,Vector3(0,0.28,0.32),Vector3(0.19,0.19,0.1),"fff1a5" if i!=6 else "f87470")

	# Pins, braids, goggles and a work scarf distinguish the shopkeepers.
	ball(self,Vector3(0,1.146,0.31),Vector3.ONE*0.102,"ffc456")
	for j in 2: ball(self,Vector3(0,1.035-0.099*j,0.295),Vector3.ONE*0.042,"ffce77")
	match i:
		0,7:
			ball(head,Vector3(0,0.251,0.01),Vector3(0.82,0.153,0.78),"924931")
			ball(head,Vector3(0.22,0.33,0.34),Vector3(0.093,0.26,0.068),"77ccc2").rotate_z(-0.5)
		1,5:
			for side in [-1,1]:
				ball(head,Vector3(side*0.136,0.288,0.345),Vector3(0.259,0.215,0.13),"3e3646")
				ball(head,Vector3(side*0.136,0.292,0.389),Vector3(0.193,0.159,0.069),"61bbc4")
				ball(head,Vector3(side*0.136-0.035,0.321,0.423),Vector3(0.066,0.036,0.018),"f8ffed")
		2,6:
			for side in [-1,1]:
				for j in 3:
					ball(head,Vector3(side*0.319,0.071-0.109*j,0.065),Vector3(0.13,0.174,0.22),hair)
			if i==2: ball(head,Vector3(0,0.196,0),Vector3(0.804,0.125,0.77),"ce5250")
			for j in 5:
				var a = j*TAU/5
				ball(head,Vector3(0.24+0.068*cos(a),0.21+0.068*sin(a),0.302),Vector3.ONE*0.099,"fff5d7")
			ball(head,Vector3(0.24,0.21,0.351),Vector3.ONE*0.096,"ffb832")
		3:
			ball(head,Vector3(0,-0.211,0.177),Vector3(0.245,0.27,0.184),hair)
			ball(head,Vector3(0,0.03,0.332),Vector3(0.065,0.029,0.021),"ffce69")
		4:
			ball(head,Vector3(0,0.26,0.03),Vector3(0.845,0.105,0.76),"e8973c")
			for side in [-1,1]:
				ball(head,Vector3(side*0.351,0.0,0),Vector3(0.15,0.308,0.295),"503e48")

func speak(duration):
	speaking = duration
	gesture = 0.0 if quiet else 1.0
	if quiet: rest()

func rest():
	head.rotation = Vector3.ZERO
	head.position.y = 1.48
	mouth.scale = Vector3(0.109,0.038,0.029)
	for eye in eyes: eye.scale.y = 1.0
	for brow in brows: brow.position.y = 0.105
	arms[0].rotation.x = -0.32
	arms[1].rotation.z = 0.18

func _process(dt):
	if not is_visible_in_tree() or not get_viewport().get_camera_3d(): return
	var offset = get_viewport().get_camera_3d().global_position-global_position
	if offset.length_squared()>324: return
	if settings and settings.reduced!=quiet:
		quiet = settings.reduced
		if quiet: rest()
	if quiet: return
	if settings and offset.length_squared()<11.0 and not greeted:
		greeted = true
		gesture = 1.0
	if offset.length_squared()>25: greeted = false
	gesture = maxf(0,gesture-dt*0.87)
	age += dt
	speaking = maxf(0,speaking-dt)
	var talking = minf(1,speaking*5)
	mouth.scale.y = 0.038+talking*0.044*abs(sin(age*(13+phase*0.5)))
	mouth.scale.x = 0.109+0.022*talking*cos(age*10)
	for brow in brows: brow.position.y = 0.105+0.021*talking*(0.65+0.35*sin(age*8))
	head.rotation.x = talking*0.09*sin(age*5+phase)
	var t = age+phase
	head.position.y = 1.48+0.013*sin(t*2.4)
	head.rotation.y = clampf(to_local(global_position+offset).x*0.15,-0.48,0.48)
	head.rotation.z = 0.036*sin(t*1.4)+0.083*talking*sin(age*3.2)
	for eye in eyes: eye.scale.y = 0.09 if fmod(t,4.15)<0.12 else 1.0
	arms[0].rotation.x = -0.32+0.1*sin(t*2.2)
	arms[1].rotation.z = 0.18+sin(PI*gesture)*(1.78+0.29*sin(t*14))
