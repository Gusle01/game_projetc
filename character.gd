extends Node3D

const SKIN = ["f3bc8a","c98562","f9c386","e2ac7e","ae704b","dba373","efbb96","cb8861"]
const HAIR = ["85412b","302532","ce7641","d4d3bd","322438","573327","543321","453139"]
const COATS = ["845332","356063","99483e","50556a","354359","976537","446759","774636"]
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

const Batch = preload("res://village_batch.gd")
const EYE_HEIGHT = 1.62

# Horizontal sections in metres, bottom to top. Each section specifies
# height, half width, front depth and back depth relative to the pivot.
func form(parent,tint,rows):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N = 20
	for k in rows.size():
		var r = rows[k]
		for j in N:
			var a = j*TAU/N
			var z = lerpf(r[3],r[2],0.5+0.5*cos(a))
			st.add_vertex(Vector3(r[1]*sin(a),r[0],z))
			if k==0: continue
			var b = k*N+j
			var c = k*N+(j+1)%N
			for idx in [b-N,b,c,c,c-N,b-N]: st.add_index(idx)
	st.generate_normals()
	var part = MeshInstance3D.new()
	part.mesh = st.commit()
	var mat
	if tint in SKIN or tint in HAIR:
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = 0.78
	else:
		mat = ShaderMaterial.new()
		mat.shader = preload("res://workwear.gdshader")
		mat.set_shader_parameter("grain_map",preload("res://geology.res"))
		mat.set_shader_parameter("finish",3)
		mat.set_shader_parameter("tint",Color(tint))
	part.material_override = mat
	parent.add_child(part)
	return part

func build(i):
	phase = i*1.74
	var coat = COATS[i]
	var skin = SKIN[i]
	var leather = "53372a" if i!=2 else "dbc89e"
	add_child(head)
	head.position.y = EYE_HEIGHT
	face(i,skin,HAIR[i])
	form(self,skin,[[1.35,0.1,0.09,-0.1],[1.49,0.065,0.07,-0.08],[1.61,0.067,0.07,-0.08]])
	form(self,coat,[[0.82,0.17,0.12,-0.11],[0.92,0.19,0.14,-0.14],[1.04,0.17,0.13,-0.12],[1.26,0.205,0.154,-0.14],[1.405,0.226,0.114,-0.116],[1.463,0.095,0.09,-0.092],[1.47,0.055,0.05,-0.06]])
	form(self,leather,[[0.91,0.197,0.149,-0.147],[0.98,0.189,0.144,-0.14]])
	ball(self,Vector3(0,0.945,0.147),Vector3(0.077,0.052,0.018),"bc915b")
	for j in 5:
		ball(self,Vector3(0,1.04+j*0.074,0.156-abs(j-3)*0.006),Vector3.ONE*0.016,"c9af86")
	for s in [-1,1]:
		form(self,"384047",[[0.12,0.071,0.076,-0.081],[0.4,0.084,0.08,-0.09],[0.48,0.082,0.101,-0.086],[0.86,0.106,0.125,-0.131],[0.92,0.096,0.105,-0.11]]).position.x = s*0.099
		ball(self,Vector3(s*0.105,0.086,0.055),Vector3(0.184,0.172,0.32),"392920")
		ball(self,Vector3(s*0.105,0.029,0.055),Vector3(0.19,0.062,0.33),"201e1c")
		ball(self,Vector3(s*0.061,1.408,0.107),Vector3(0.049,0.128,0.03),"cfb589" if i==2 else "372e2a").rotate_z(s*0.75)
		ball(self,Vector3(s*0.126,1.209,0.112),Vector3(0.05,0.516,0.054),leather).rotate_z(s*0.066)
		ball(self,Vector3(s*0.125,1.265,0.14),Vector3(0.045,0.032,0.014),"bb9058")
		var arm = Node3D.new()
		add_child(arm)
		arms.append(arm)
		arm.position = Vector3(0.219*s,1.35,0)
		form(arm,coat,[[-0.49,0.052,0.149,0.035],[-0.32,0.079,0.095,-0.061],[-0.29,0.075,0.09,-0.079],[-0.25,0.083,0.093,-0.092],[-0.16,0.078,0.082,-0.085],[0,0.086,0.095,-0.095],[0.063,0.055,0.066,-0.067],[0.073,0,0,0]])
		form(arm,"373739",[[-0.535,0.049,0.172,0.067],[-0.474,0.061,0.146,0.024]])
		ball(arm,Vector3(0,-0.568,0.143),Vector3(0.087,0.152,0.112),leather)
		for j in 4:
			ball(arm,Vector3(-s*0.009,-0.633,0.117+j*0.022),Vector3(0.047,0.104-abs(j-2)*0.011,0.029),leather).rotate_z(-s*0.28)
		ball(arm,Vector3(-s*0.03,-0.573,0.195),Vector3(0.042,0.098,0.043),leather)
		Batch.combine(arm)
	if i in [1,2,5]:
		form(self,leather,[[0.69,0.221,0.171,-0.148],[0.99,0.186,0.153,-0.139],[1.25,0.146,0.17,0.062]])
		ball(self,Vector3(0,1.095,0.16),Vector3(0.172,0.105,0.019),"856042" if i!=2 else "c1aa82")
	Batch.combine(self)
	rest()

func face(i,skin,hair):
	var jaw = 0.063 if i in [1,2,6] else 0.076
	form(head,skin,[[-0.128,0,0.082,0.082],[-0.12,0.039,0.104,0.009],[-0.084,jaw,0.111,-0.059],[-0.032,0.089,0.116,-0.098],[0,0.088,0.105,-0.114],[0.031,0.092,0.113,-0.117],[0.083,0.085,0.096,-0.093],[0.119,0.043,0.049,-0.055],[0.127,0,0,0]])
	form(head,skin,[[-0.055,0.01,0.118,0.1],[-0.042,0.018,0.141,0.097],[-0.029,0.013,0.137,0.092],[0.024,0.009,0.11,0.089]])
	ball(head,Vector3(0,-0.081,0.11),Vector3(0.041,0.012,0.009),"b4715e")
	ball(head,Vector3(0,0.032,-0.043),Vector3(0.201,0.227,0.192),hair)
	for s in [-1,1]:
		ball(head,Vector3(s*0.088,-0.021,0),Vector3(0.039,0.072,0.047),skin)
		ball(head,Vector3(s*0.094,-0.019,0.017),Vector3(0.015,0.039,0.015),"ad6751")
		ball(head,Vector3(s*0.014,-0.046,0.119),Vector3(0.02,0.016,0.021),skin)
		ball(head,Vector3(s*0.012,-0.051,0.127),Vector3(0.009,0.004,0.007),"623e33")
		ball(head,Vector3(s*0.082,0.036,0.036),Vector3(0.031,0.135,0.084),hair)
		var eye = Node3D.new()
		eyes.append(eye)
		head.add_child(eye)
		eye.position = Vector3(s*0.035,0,0.098)
		eye.rotation.y = s*0.39
		ball(eye,Vector3.ZERO,Vector3(0.037,0.017,0.014),"e2d5c3")
		ball(eye,Vector3(-s*0.002,0,0.006),Vector3(0.015,0.016,0.007),"302720")
		ball(eye,Vector3(-s*0.002-0.002,0.003,0.01),Vector3.ONE*0.0038,"fff8e8")
		ball(eye,Vector3(0,0.008,0.003),Vector3(0.039,0.004,0.009),hair)
		var brow = Node3D.new()
		head.add_child(brow)
		brow.position = Vector3(s*0.035,0.021,0.102)
		brow.rotation.y = s*0.41
		ball(brow,Vector3.ZERO,Vector3(0.049,0.011,0.017),hair).rotate_z(s*0.08)
		brows.append(brow)
		if i in [0,3,7]:
			var rim = TorusMesh.new()
			rim.rings = 24
			rim.ring_segments = 6
			rim.inner_radius = 0.026
			rim.outer_radius = 0.029
			var frame = ball(head,Vector3(0.036*s,0,0.123),Vector3.ONE,"382f27")
			frame.mesh = rim
			frame.rotate_x(PI/2)
			if s==1: ball(head,Vector3(0,0.004,0.126),Vector3(0.021,0.005,0.006),"564330")
		if i in [0,3,5]:
			ball(head,Vector3(s*0.019,-0.065,0.115),Vector3(0.05,0.022,0.023),hair).rotate_z(-s*0.28)
		if i in [1,2,6]:
			ball(head,Vector3(s*0.085,-0.086,-0.044),Vector3(0.072,0.316,0.125),hair)
	if i in [3,5]:
		form(head,hair,[[-0.163,0.02,0.08,0.05],[-0.121,0.068,0.118,-0.019],[-0.091,0.079,0.114,-0.047],[-0.062,0.087,0.084,-0.058]])
	if i in [2,3,6]:
		for j in range(-3,4):
			ball(head,Vector3(j*0.025,0.102-j*j*0.004,0.046),Vector3(0.073,0.085,0.143),hair).rotate_z(-0.52)
		if i!=3: ball(head,Vector3(0,0.09,-0.122),Vector3(0.143,0.145,0.145),hair)
	else:
		var hat = "bc782b" if i in [4,5,7] else COATS[i]
		form(head,hat,[[0.063,0.114,0.138,-0.141],[0.099,0.117,0.132,-0.143],[0.151,0.079,0.083,-0.096],[0.17,0,0,0]])
		ball(head,Vector3(0,0.063,0.071),Vector3(0.235,0.017,0.251),hat)
		form(head,"3a3029",[[0.075,0.119,0.139,-0.148],[0.104,0.118,0.132,-0.145]])
		if i in [1,5]:
			for s in [-1,1]:
				ball(head,Vector3(s*0.048,0.101,0.12),Vector3(0.094,0.082,0.079),"352f27")
				ball(head,Vector3(s*0.048,0.101,0.139),Vector3(0.078,0.064,0.053),"608988")
	if i in [4,7]:
		ball(head,Vector3(0,0.108,0.137),Vector3(0.081,0.078,0.06),"383631")
		ball(head,Vector3(0,0.108,0.158),Vector3(0.062,0.062,0.032),"e1d6ba")
	Batch.combine(head)
	mouth = ball(head,Vector3(0,-0.073,0.112),Vector3(0.046,0.005,0.008),"482421")

func speak(duration):
	speaking = duration
	gesture = 0.0 if quiet else 1.0
	if quiet: rest()

func rest():
	head.rotation = Vector3.ZERO
	head.position.y = EYE_HEIGHT
	mouth.scale = Vector3(0.046,0.005,0.008)
	for eye in eyes: eye.scale.y = 1.0
	for brow in brows: brow.position.y = 0.021
	arms[0].rotation.x = -0.16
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
	mouth.scale.y = 0.005+talking*0.009*abs(sin(age*(13+phase*0.5)))
	mouth.scale.x = 0.046+0.005*talking*cos(age*10)
	for brow in brows: brow.position.y = 0.021+0.006*talking*(0.65+0.35*sin(age*8))
	head.rotation.x = talking*0.09*sin(age*5+phase)
	var t = age+phase
	head.position.y = EYE_HEIGHT+0.005*sin(t*2.4)
	head.rotation.y = clampf(to_local(global_position+offset).x*0.15,-0.48,0.48)
	head.rotation.z = 0.036*sin(t*1.4)+0.083*talking*sin(age*3.2)
	for eye in eyes: eye.scale.y = 0.09 if fmod(t,4.15)<0.12 else 1.0
	arms[0].rotation.x = -0.16+0.1*sin(t*2.2)
	arms[1].rotation.z = 0.18+sin(PI*gesture)*(0.94+0.29*sin(t*14))
