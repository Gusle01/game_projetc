extends Node3D

# Vertex bone indices are baked in this order. Joint positions are stored
# in model space on each resident's ArrayMesh, in metres.
enum { ROOT, CHEST, HEAD, JAW, UPPER_LIDS, LOWER_LIDS, BROWS, LEFT, LEFT_ELBOW, RIGHT, RIGHT_ELBOW }
const JOINTS = ["Root","Chest","Head","Jaw","UpperLids","LowerLids","Brows","LeftArm","LeftElbow","RightArm","RightElbow"]
const PARENTS = [-1,ROOT,CHEST,HEAD,HEAD,HEAD,HEAD,CHEST,LEFT,CHEST,RIGHT]
const MODELS = [
	preload("res://settlement/resident0.res"),preload("res://settlement/resident1.res"),
	preload("res://settlement/resident2.res"),preload("res://settlement/resident3.res"),
	preload("res://settlement/resident4.res"),preload("res://settlement/resident5.res"),
	preload("res://settlement/resident6.res"),preload("res://settlement/resident7.res")
]
var rig = Skeleton3D.new()
var model = MeshInstance3D.new()
var age = 0.0
var phase = 0.0
var speaking = 0.0
var quiet = false
var gesture = 0.0
var settings
var greeted = false
var gaze = Vector2.ZERO
var pose_elapsed = 0.0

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
	add_child(rig)
	model.mesh = MODELS[i]
	var positions = []
	for p in model.mesh.get_meta("joints"):
		positions.append(Vector3(p[0],p[1],p[2]))
	for j in JOINTS.size():
		rig.add_bone(JOINTS[j])
		var offset = positions[j]
		if j!=ROOT:
			rig.set_bone_parent(j,PARENTS[j])
			offset -= positions[PARENTS[j]]
		rig.set_bone_rest(j,Transform3D(Basis.IDENTITY,offset))
	rig.reset_bone_poses()
	model.skin = rig.create_skin_from_rest_transforms()
	model.skeleton = NodePath("..")
	rig.add_child(model)
	var skin = model.mesh.surface_get_material(0).duplicate()
	skin.albedo_color = Color("f5e6da")
	skin.roughness = 0.64
	skin.metallic_specular = 0.30
	model.set_surface_override_material(0,skin)
	var cloth = model.mesh.surface_get_material(1).duplicate()
	cloth.albedo_color = Color(["edc39c","91b9cb","ffd5b6","aecee5","f2b076","b7c8a4","9dd1be","cca57d"][i])
	cloth.albedo_color = cloth.albedo_color.lerp(Color("b99e82"),0.16)
	cloth.roughness = 0.88
	cloth.metallic_specular = 0.22
	model.set_surface_override_material(1,cloth)
	if i in [0,2,3]:
		preload("res://apron.gd").attach(rig,{0:"834624",2:"e9cea0",3:"36594f"}[i])
	headgear(i,positions[UPPER_LIDS]-positions[HEAD])
	rest()

func headgear(i,eye):
	if i in [2,6]: return
	var mount = BoneAttachment3D.new()
	rig.add_child(mount)
	mount.bone_name = "Head"
	if i in [0,3]:
		var rim = TorusMesh.new()
		rim.rings = 32
		rim.ring_segments = 6
		rim.inner_radius = 0.023
		rim.outer_radius = 0.025
		for side in [-1,1]:
			var x = side*eye.x
			var frame = ball(mount,Vector3(x,0,eye.z+0.024),Vector3.ONE,"372a22")
			frame.mesh = rim
			frame.rotate_x(PI/2)
			ball(mount,Vector3(side*0.065,0,eye.z*0.57),Vector3(0.005,0.005,0.134),"382619").rotate_y(-side*0.15)
		ball(mount,Vector3(0,0.004,eye.z+0.024),Vector3(0.024,0.004,0.006),"392a20")
	else:
		var paint = "b97425" if i!=1 else "334c52"
		ball(mount,Vector3(0,0.068,-0.014),Vector3(0.208,0.168,0.25),paint)
		ball(mount,Vector3(0,0.05,0.043),Vector3(0.211,0.014,0.214),paint)
		ball(mount,Vector3(0,0.069,-0.013),Vector3(0.214,0.057,0.256),"332e28")
		if i in [1,5]:
			for side in [-1,1]:
				ball(mount,Vector3(side*0.04,0.082,0.102),Vector3(0.083,0.065,0.054),"292521")
				ball(mount,Vector3(side*0.04,0.082,0.115),Vector3(0.068,0.05,0.043),"587072")
		else:
			ball(mount,Vector3(0,0.085,0.11),Vector3.ONE*0.071,"34302a")
			ball(mount,Vector3(0,0.085,0.132),Vector3(0.054,0.054,0.03),"ddd6b3")

func speak(duration):
	speaking = duration
	gesture = 0.0 if quiet else 1.0
	if quiet: rest()

func rest():
	gaze = Vector2.ZERO
	gesture = 0.0
	rig.reset_bone_poses()
	pose(0,0,0,0,0)

func turn(j,angles):
	rig.set_bone_pose_rotation(j,Quaternion.from_euler(angles))

func shift(j,amount):
	rig.set_bone_pose_position(j,rig.get_bone_rest(j).origin+Vector3.UP*amount)

func pose(breath,look,nod,blink,voice):
	# The torso shares large turns. Preserve the gaze heading at the neck.
	var follow = 0.22*look*smoothstep(0.09,0.38,absf(look))
	turn(CHEST,Vector3(-0.009*breath,follow,0))
	turn(HEAD,Vector3(nod,look-follow,0.016*breath))
	turn(JAW,Vector3(voice*0.086,0,0))
	shift(UPPER_LIDS,-0.008*blink)
	shift(LOWER_LIDS,0.003*blink)
	shift(BROWS,0.003*voice)
	var progress = 1.0-gesture
	var wave = smoothstep(0.0,0.39,progress)*(1.0-smoothstep(0.55,1.0,progress))
	var elbow = smoothstep(0.08,0.48,progress)*(1.0-smoothstep(0.61,1.0,progress))
	turn(LEFT,Vector3(0.08,0,-0.66+wave*0.28))
	turn(LEFT_ELBOW,Vector3(-0.2-elbow*0.97,-0.23,-0.19))
	turn(RIGHT,Vector3(0.07,0,0.66+0.02*breath))
	turn(RIGHT_ELBOW,Vector3(-0.17,0.23,0.19))

func _process(dt):
	if not is_visible_in_tree(): return
	var camera = get_viewport().get_camera_3d()
	if not camera: return
	var offset = camera.global_position-global_position
	if settings and settings.reduced!=quiet:
		quiet = settings.reduced
		if quiet:
			gesture = 0
			rest()
	if quiet or offset.length_squared()>324: return
	if settings and offset.length_squared()<11.0 and not greeted:
		greeted = true
		gesture = 1.0
	if offset.length_squared()>25: greeted = false
	gesture = maxf(0,gesture-dt*0.87)
	age += dt
	speaking = maxf(0,speaking-dt)
	# Keep speech and close facial animation at full rate. Stagger idle
	# updates at distance without slowing the gesture or blink clocks.
	pose_elapsed += dt
	var distance_sq = offset.length_squared()
	if speaking<=0 and gesture<=0 and distance_sq>36:
		var interval = 1.0/15 if distance_sq>100 else 1.0/30
		if pose_elapsed<interval: return
	var step = pose_elapsed
	pose_elapsed = 0.0
	var t = age+phase
	var talking = minf(1,speaking*5)
	var cycle = fmod(t+1,4.15)
	var blink = smoothstep(0.0,0.072,cycle)*(1.0-smoothstep(0.078,0.22,cycle))
	var eye = to_local(camera.global_position)-rig.get_bone_global_rest(HEAD).origin
	var target = Vector2(clampf(eye.x*0.15,-0.48,0.48),clampf(-atan2(eye.y,maxf(0.3,eye.z)),-0.16,0.18))
	gaze = gaze.lerp(target,1.0-exp(-5.0*step))
	pose(sin(t*2.1),gaze.x,gaze.y+talking*0.048*sin(age*5+phase),blink,talking*absf(sin(age*(13+phase*0.5))))
