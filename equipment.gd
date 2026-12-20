extends Node3D

const Loc = preload("res://locales.gd")

var blades = []
var grip = Node3D.new()
var sleeve = Node3D.new()
var bit: Node3D
var age = 0.0
var resistance = 1.0
var kind = 0
var grade = 0
var rank = 0
var module = 0
var display_only = false
var reduced = false
var lights = []
var rotor: Node3D
const ENERGY = ["8bff90","75f5ff","69bdff","ffb632"]
const _FINISH = ["기본","황동 보강","은빛 강철","공명","별빛","태양의 문장"]
static var FINISH:
	get: return Loc.group("equipment.FINISH", _FINISH)

func hue():
	return "be96ff" if rank==4 else ENERGY[kind]

func shine(node):
	var mat = node.material_override
	mat.albedo_color = Color(hue()).darkened(0.28)
	mat.emission = Color(hue())*0.78
	lights.append(mat)
	return node

func collar(parent,h,length,r,tint):
	var band = tube(parent,Vector3.UP*h,length,r,r,tint)
	band.material_override.metallic = 0.36
	band.material_override.roughness = 0.32
	return band

func part(parent, pos, mesh, tint):
	var node = MeshInstance3D.new()
	node.mesh = mesh
	if not display_only: node.layers = 2
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = 0.56
	if tint in ["bed0d8","57718b","748da4","335270","d5e4ea","69e3dd","efac49","ffce48","36445a"]:
		mat.metallic = 0.47
		mat.roughness = 0.27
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
	scale = Vector3.ONE if display_only else Vector3.ONE*0.23
	add_child(grip)
	add_child(sleeve)
	if display_only: return
	surface(tube(sleeve,Vector3.ZERO,1,0.078,0.11,"384943"),"384943",2)
	surface(tube(sleeve,Vector3.UP*0.36,0.18,0.081,0.098,"715039"),"715039",2)
	for y in [0.29,0.41]:
		tube(sleeve,Vector3.UP*y,0.012,0.098 if y<0.3 else 0.087,0.098 if y<0.3 else 0.087,"c69c62")
	tube(sleeve,Vector3.UP*0.47,0.09,0.077,0.085,"302923")

func surface(node,tint,finish):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://workwear.gdshader")
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("grain_map",preload("res://geology.res"))
	mat.set_shader_parameter("finish",finish)
	node.material_override = mat
	if finish==0: blades.append(mat)

func contact(color):
	for mat in blades:
		mat.set_shader_parameter("residue",color)
		mat.set_shader_parameter("buildup",0.92)

func glove(pos,dims,tint):
	var mesh = SphereMesh.new()
	mesh.radial_segments = 14
	mesh.rings = 8
	var node = part(grip,pos,mesh,tint)
	surface(node,tint,2)
	node.scale = dims
	return node

func equip(index,level=0,attachment=0,quality=0):
	grade = quality
	rank = level
	module = attachment
	lights.clear()
	blades.clear()
	rotor = null
	bit = null
	kind = index
	for child in grip.get_children():
		grip.remove_child(child)
		child.queue_free()
	if not display_only: hands()
	if index<2: shovel(index==1)
	else: drill(index==3)
	if grade>0:
		var color = preload("res://catalog.gd").TINTS[grade]
		var mount = Vector3(0,0.40,0.064) if index<2 else Vector3(0,0.18,0.20)
		var badge = block(grip,mount,Vector3(0.076,0.076,0.016),"18334c")
		badge.rotation.z = PI/4
		var gem = block(badge,Vector3(0,0,0.015),Vector3(0.052,0.052,0.026),color)
		gem.material_override.emission = Color(color)*0.9
		for j in grade:
			var band = collar(grip,0.14+j*0.022,0.014,0.054,color)
			band.material_override.emission = Color(color)*0.6
	animate(0,0,0)

func hands():
	glove(Vector3(0.043,0,0),Vector3(0.12,0.171,0.155),"67402c")
	for i in 4:
		var y = 0.054-i*0.035
		var length = 0.097-0.008*abs(i-1)
		glove(Vector3(0.009,y,0.049),Vector3(length,0.042,0.063),"91613c").rotate_z(0.09)
		glove(Vector3(-0.036,y,0.027),Vector3(0.052,0.041,0.083),"714326").rotate_y(0.56)
		glove(Vector3(0.003,y-0.002,0.077),Vector3(length*0.69,0.024,0.012),"5b3828").rotate_z(0.09)
	glove(Vector3(-0.042,0.045,-0.012),Vector3(0.062,0.111,0.082),"986441").rotate_z(-0.68)
	glove(Vector3(-0.052,0.06,0.027),Vector3(0.044,0.051,0.066),"a57348").rotate_y(0.49)

func shovel(steel):
	var rim = "69e3dd" if steel else "d5e4ea"
	var shaft = tube(grip,Vector3.UP*0.08,0.6,0.029,0.033,"39455a" if steel else "985a32")
	if not steel: surface(shaft,"985a32",1)
	for h in [0.1,0.245,0.29]:
		tube(grip,Vector3.UP*h,0.026,0.037,0.037,"a27a48")
	if steel:
		for side in [-1,1]:
			block(grip,Vector3(0.103*side,0.412,0.052),Vector3(0.022,0.19,0.028),rim).rotation.z = -side*0.1
		for i in 3:
			block(grip,Vector3(0.046*(i-1),0.568,0.012),Vector3(0.032,0.092,0.032),rim)
	blade(false,"4c636d" if steel else "797b78")
	blade(true,rim)
	tube(grip,Vector3(0,0.34,0.021),0.17,0.018,0.04,"4a6171")
	# Rolled shoulders and rivets catch the light on the back of the blade.
	for side in [-1,1]:
		var lip = block(grip,Vector3(side*0.136,0.43,0.053),Vector3(0.017,0.16,0.021),rim)
		lip.rotate_z(side*0.034)
		for h in [0.36,0.47]:
			block(grip,Vector3(side*0.083,h,0.021),Vector3(0.017,0.017,0.012),"efac49")
	if rank>0: reinforce_blade()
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
	surface(scoop,tint,0)

func drill(solar):
	var casing = "753852" if solar else "e58b2d"
	if rank>=2: casing = "392c50" if solar else "274467"
	var accent = "ffce48" if solar else "64dfe5"
	if rank>=3: accent = hue()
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

	# Two helical cutting edges make the bit rotation legible.
	for j in 12:
		var a = j*0.79
		var r = 0.099-j*0.0068
		for side in [-1,1]:
			var tooth = block(bit,Vector3(side*cos(a)*r,0.227+0.025*j,side*sin(a)*r),Vector3(0.018,0.029,r*0.89),"ffce48" if solar else "bed0d8")
			tooth.rotation.y = -a
			tooth.rotate_object_local(Vector3.RIGHT,side*0.42)
	for side in [-1,1]:
		for j in 3:
			var lamp = block(motor,Vector3(side*0.065,0.093,-0.13+j*0.038),Vector3(0.026,0.022,0.022),accent)
			lamp.material_override.emission = Color(accent)*0.66
	if rank>0: reinforce_motor(motor)

func reinforce_blade():
	var trim = "ffc454" if rank!=2 else "ceeafa"
	collar(grip,0.317,0.061,0.046,trim)
	collar(grip,0.196,0.091,0.034,"483436")
	for h in [-0.21,-0.18,0.15,0.24]: collar(grip,h,0.014,0.037,trim)
	for side in [-1,1]:
		var rail = block(grip,Vector3(side*0.116,0.433,0.046),Vector3(0.028,0.194,0.03),trim)
		rail.rotation.z = -side*0.12
		if module==2:
			block(grip,Vector3(side*0.153,0.459,0.056),Vector3(0.03,0.151,0.028),"e2e6ef").rotation.z = -side*0.09
		if rank>=2:
			var plate = block(grip,Vector3(side*0.061,0.414,0.028),Vector3(0.068,0.17,0.016),"32406a" if rank>=4 else "bfd6df")
			plate.rotation.z = -side*0.27
			plate.rotation.y = -side*0.22
			block(grip,Vector3(side*0.094,0.512,0.036),Vector3(0.044,0.036,0.022),trim).rotation.z = -side*0.24
		if rank>=3:
			var streak = shine(block(grip,Vector3(side*0.064,0.427,0.05),Vector3(0.012,0.15,0.009),hue()))
			streak.rotation.z = -side*0.27
		if rank>=4:
			block(grip,Vector3(side*0.106,0.551,0.047),Vector3(0.033,0.092,0.036),trim).rotation.z = -side*0.4
		if rank>=5:
			for j in 3:
				var feather = block(grip,Vector3(side*(0.111+j*0.019),0.483-j*0.043,0.068),Vector3(0.085,0.022,0.014),trim)
				feather.rotation.z = side*0.53
	if module==1:
		for j in 3: collar(grip,0.16+j*0.032,0.015,0.04,"61eac8")
	if rank>=3:
		shine(collar(grip,0.287,0.022,0.041,hue()))
		block(grip,Vector3(0,0.466,0.039),Vector3(0.083,0.083,0.024),trim).rotation.z = PI/4
		shine(block(grip,Vector3(0,0.466,0.057),Vector3(0.051,0.051,0.023),hue())).rotation.z = PI/4
	if rank==5:
		for j in 3:
			shine(block(grip,Vector3((j-1)*0.043,0.56,0.024),Vector3(0.018,0.065,0.018),hue()))

func reinforce_motor(motor):
	var trim = "ffd05e" if rank==5 else ("e1ecff" if rank>=2 else "fbb755")
	for h in [-0.146,0.115]: collar(motor,h,0.038,0.137,trim)
	collar(motor,-0.244,0.018,0.103,trim)
	if module==1:
		for j in 3: collar(motor,-0.06+j*0.048,0.016,0.133,"62e8cb")
	elif module==2:
		for j in 6:
			var a = j*TAU/6
			block(bit,Vector3(0.09,0.254,0).rotated(Vector3.UP,a),Vector3(0.033,0.101,0.044),trim).rotation.y = a
	if rank>=2:
		for j in 6:
			var a = j*TAU/6
			var p = Vector3.RIGHT.rotated(Vector3.UP,a)
			var casing = block(motor,p*0.128+Vector3.UP*0.006,Vector3(0.029,0.175,0.068),trim)
			casing.rotation.y = a
			if rank>=3:
				var strip = shine(block(motor,p*0.145,Vector3(0.009,0.128,0.032),hue()))
				strip.rotation.y = a
	if rank>=3:
		collar(motor,-0.267,0.027,0.077,"13253b")
		shine(collar(motor,-0.286,0.014,0.048,hue()))
		shine(collar(motor,0.157,0.025,0.135,hue()))
	if rank>=4:
		rotor = Node3D.new()
		motor.add_child(rotor)
		for j in 8:
			var a = j*TAU/8
			var p = Vector3.RIGHT.rotated(Vector3.UP,a)
			var fin = block(rotor,p*0.141+Vector3.UP*0.195,Vector3(0.053,0.084,0.042),trim)
			fin.rotation.y = a
			fin.rotate_object_local(Vector3.FORWARD,0.35)
			if rank==5:
				var jewel = shine(block(rotor,p*0.171+Vector3.UP*0.192,Vector3(0.015,0.044,0.026),hue()))
				jewel.rotation.y = a
				var ray = block(motor,p*0.075+Vector3.DOWN*0.275,Vector3(0.039,0.014,0.016),trim)
				ray.rotation.y = a
	if rank==5:
		for j in [1,3,5]:
			shine(collar(bit,0.255+j*0.045,0.016,0.096-j*0.012,hue()))

func animate(dt, swing, speed):
	age += dt
	if rank>=3:
		var brightness = 0.66 if reduced else 0.72+0.16*sin(age*2.6)+swing*0.4
		for mat in lights: mat.emission_energy_multiplier = brightness
	if rotor and not reduced: rotor.rotate_y(dt*(0.52+swing*4.6))
	if display_only: return
	# swing counts down from 1 to 0 within one strike, even with speed upgrades.
	var t = 1.0-swing
	# Reach the material on the first frames, hold briefly, recoil, then settle.
	var reach = [0.115,0.105,0.14,0.12][kind]
	# Compress the grip on contact, then release without moving the camera
	# or delaying the next input. Hard ore holds the edge a little longer.
	var compression = 0.0
	if not reduced:
		var hold = 0.16 + resistance*0.10
		compression = resistance*smoothstep(0.0,reach,t)*(1.0-smoothstep(hold,hold+0.13,t))
		if t>reach and t<0.40:
			t = reach+(0.40-reach)*maxf(0.0,t-hold)/(0.40-hold)
	var drive = 1.0-pow(1.0-clampf(t/reach,0,1),2)
	var hit = drive*(1.0-smoothstep(0.22,0.63 if kind<2 else 0.76,t))
	var rebound = sin(PI*smoothstep(0.22,0.58,t))*resistance
	var lift = sin(PI*smoothstep(0.42,1,t))
	if reduced: rebound = 0.0
	var strength = 0.32 if reduced else 1.0
	hit *= strength
	lift *= strength
	var sway = 0.0 if reduced else 0.004*sin(age*2)+speed*0.002*sin(age*10)
	grip.position = Vector3(0.48,-0.408+sway,-0.62)
	if kind<2:
		var steel = kind==1
		grip.position += Vector3(-0.224 if steel else -0.188,0.106,-0.22)*hit
		grip.position += Vector3(0.026,-0.026,0.074)*rebound
		grip.position += Vector3(0.018,0.055,0.071)*lift
		grip.rotation = Vector3(-0.68-0.93*hit+0.18*lift+0.12*rebound,0.06+0.12*hit,0.27-0.25*hit)
		# Scoop with the wooden handle, cut diagonally with the steel edge.
		grip.rotation.z += 0.21*hit if steel else -0.18*lift
		grip.position.x -= 0.046*lift if steel else 0.0
	else:
		var solar = kind==3
		var pulse = 0.0 if reduced else sin(t*TAU*(2 if solar else 3))*hit*resistance
		grip.position += Vector3(0.036,-0.024,-0.052)+Vector3(-0.096,0.033,-0.15)*hit
		grip.position.z += 0.033*lift+0.023*pulse+0.074*rebound
		grip.rotation = Vector3(-0.17+0.045*lift+0.065*rebound,0.48-0.08*hit,0.075*hit if solar else 0.035*pulse)
		if swing>0 and not reduced: bit.rotate_y(dt*(16+hit*(46 if solar else 27)))
	grip.position.z += compression*(0.042 if kind<2 else 0.028)
	grip.rotation.x += compression*(0.082 if kind<2 else 0.032)
	var wrist = grip.position + Vector3(0.046,-0.015,0.045)
	var elbow = Vector3(0.57,-0.56,-0.1)
	sleeve.position = (wrist+elbow)*0.5
	sleeve.basis = Basis(Quaternion(Vector3.UP,(wrist-elbow).normalized()))
	sleeve.scale.y = wrist.distance_to(elbow)
