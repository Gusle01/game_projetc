extends Node3D

const Spoil = preload("res://spoil.gd")
const Loc = preload("res://locales.gd")

var edge_part = 0
const EDGE = ["000000","abd197","899fd9","c08a50","5de5ff"]
var head_tier = 0
var blades = []
signal soil_sifted(origin,velocity,tint,water)
signal soil_released(origin,velocity,tint)
const SPADE_EDGE = Vector3(0,0.595,0.035)
var spade_pivot = SPADE_EDGE
var loaded_soil = false
var scoop_load = 0.0
var recoil_axis = Vector3.BACK
var drill_brace = 0.0
# Lateral weight, hip hinge and pelvic yaw in the unmirrored tool frame.
var stance = Vector3.ZERO
var tremor = Vector2.ZERO
var arm_load = Vector2.ZERO
var shoulder_load = Vector2.ZERO
var shoulder_speed = Vector2.ZERO
var handles = []
var perspiration = 0.0
var last_moisture = -1
var motor_pulse = Vector2.ZERO

# Moisture lingers between blows and tool changes, independently of rain and mud.
func update_workwear(dt):
	var target = smoothstep(0.25,0.92,fatigue)
	var rate = 0.19 if target>perspiration else 0.081
	perspiration = lerpf(perspiration,target,1.0-exp(-rate*dt))
	var level = roundi(perspiration*64.0)
	if level==last_moisture: return
	last_moisture = level
	for mat in [glove_material,left_glove,sleeve.get_child(0).material_override]:
		mat.set_shader_parameter("perspiration",level/64.0)


# Exact critically damped response for a constant target over this step.
# The tool stays on the contact while the torso catches the load.
func settle_shoulders(dt,target,mass):
	if reduced:
		shoulder_load = Vector2.ZERO
		shoulder_speed = Vector2.ZERO
		return
	var rate = 29.0/sqrt(mass)
	var offset = shoulder_load-target
	var velocity = shoulder_speed+offset*rate
	var decay = exp(-rate*dt)
	shoulder_load = target+(offset+velocity*dt)*decay
	shoulder_speed = (shoulder_speed-velocity*rate*dt)*decay

var sifted = false
var ring_rate = 1.26
var soil_color = Color.WHITE
var scoop: Node3D
var grip = Node3D.new()
var guided_cut = false
var precision_rig

func begin_precision():
	if not precision_rig:
		precision_rig = preload("res://chisel_rig.gd").new()
		add_child(precision_rig)
		precision_rig.setup(self)
		apply_dust()
	precision_rig.recovery = 0.0
	precision_rig.show()
	grip.hide()

func end_precision(finish=false):
	if finish and not reduced:
		precision_rig.recovery = 0.25
		return
	if precision_rig: precision_rig.hide()
	grip.show()

var shadow_rig: Node3D
const SHADOW_SCALE = 2.65

# The view model is scaled down to fit inside the player. Project only
# its main solid parts at arm's length so the lamp clears the camera.
func shadow_part(part_node,local_pose):
	if display_only: return
	var caster = MeshInstance3D.new()
	caster.mesh = part_node.mesh
	caster.transform = local_pose
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow_rig.add_child(caster)

var rear: Node3D
var support: Node3D
var left_sleeve: Node3D
var left_cuff: Node3D
var left_glove: ShaderMaterial
const SIDE_HANDLE = Vector3(-0.225,0.047,-0.16)
var sleeve = Node3D.new()
var cuff: Node3D
var glove_material: ShaderMaterial
var bit: Node3D
var fins: Node3D
var drilling = false
var pressure = 0.0
var penetration = 0.0
var surge = 0.0
var percussion = 0.0
const BIT_TIP = Vector3(0,0.18,-0.615)
var trigger: MeshInstance3D
var feed = 0.0
var spin = 0.0
var age = 0.0
var draw_time = 0.0
var stride_phase = 0.0
var stride_weight = 0.0
var aim_offset = Vector3.ZERO
var slope_roll = 0.0
var fatigue = 0.0
var breath_phase = 0.0
var chest = 0.0
var crouch = 0.0
var twist = 0.0
var squeeze = 0.0
var windup = 0.0
var cycle_scale = 1.0
var brace = 0.0
var burden = 0.0
var torso = 0.0
var transfer = 0.0
var cloth_dust = 0.0
# Physical right and left arms. The pick rig is mirrored.
var arm_dust = Vector2.ZERO
var glove_mud = 0.0
var cloth_tint = Color.WHITE
var abrasion = 0.0
var momentum = Vector2.ZERO
var last_aim = Vector2.ZERO
var tracking = false
var lowered = 0.0

func follow_aim(dt,yaw,pitch):
	# Let the idle shaft clear the view of items at the player's feet.
	lowered = smoothstep(0.57,1.37,-pitch)
	var target = Vector2(yaw,pitch)
	var turn = target-last_aim
	last_aim = target
	if not tracking or reduced or dt<=0 or draw_time>0:
		tracking = true
		momentum = Vector2.ZERO
		return
	turn.x = wrapf(turn.x,-PI,PI)
	var weight = [0.78,1.0,1.17,1.28][kind]
	var lag = (turn/dt).limit_length(3.4)*0.024*weight if turn.length()<0.5 else Vector2.ZERO
	momentum = momentum.lerp(lag,1.0-exp(-dt*13.0/weight))

var dirt = 0.0
var mud = 0.0
var residue_by_tool = {}
var release_phase = 0.71

var drying_time = 0.0

func soil_state():
	var tools = residue_by_tool.duplicate(true)
	tools[kind] = [dirt,mud,dust_color]
	return {"cloth":[cloth_dust,glove_mud,cloth_tint],"tools":tools,"arms":arm_dust}

func soil_layer(raw):
	if raw is Array and raw.size()==3 and raw[0] is float and raw[1] is float and raw[2] is Color:
		if is_finite(raw[0]) and is_finite(raw[1]):
			return [clampf(raw[0],0,1),clampf(raw[1],0,1),raw[2].clamp()]
	return [0.0,0.0,Color.WHITE]

func restore_soil(state):
	clean()
	if not state is Dictionary: return
	var cloth = soil_layer(state.get("cloth"))
	cloth_dust = cloth[0]
	glove_mud = cloth[1]
	cloth_tint = cloth[2]
	var arms = state.get("arms")
	if arms is Vector2 and arms.is_finite():
		arm_dust = arms.clamp(Vector2.ZERO,Vector2.ONE)
	var tools = state.get("tools")
	if tools is Dictionary:
		for i in 4:
			var layer = soil_layer(tools.get(i))
			if i==kind:
				dirt = layer[0]
				mud = layer[1]
				dust_color = layer[2]
			elif layer[0]>0:
				residue_by_tool[i] = layer
	apply_dust()

# Only moisture evaporates. The pigment stays until the next wash at home.
func dry_soil(dt):
	drying_time += dt
	if drying_time<0.25: return
	var elapsed = drying_time
	drying_time = 0.0
	for i in residue_by_tool:
		if i!=kind:
			var layer = residue_by_tool[i]
			layer[1] = maxf(0.0,layer[1]-elapsed/48.0)
	if glove_mud<=0 and mud<=0: return
	glove_mud = maxf(0.0,glove_mud-elapsed/26.0)
	mud = maxf(0.0,mud-elapsed/36.0)
	apply_dust()

func clean():
	perspiration = 0.0
	last_moisture = -1
	drying_time = 0.0
	glove_mud = 0.0
	cloth_dust = 0.0
	arm_dust = Vector2.ZERO
	residue_by_tool.clear()
	dirt = 0.0
	mud = 0.0
	apply_dust()

var dust_color = Color.WHITE
var embedded = false
var soil_drag = 0.0

# Compact soil briefly checks the edge before the blade breaks through.
func insertion(phase):
	var p = smoothstep(0.39,0.74,phase)
	return p-0.19*soil_drag*sin(PI*p)*sin(PI*p)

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
	if tint in ["ffc454","ceeafa","e2e6ef","bfd6df","ffd05e","e1ecff","fbb755","b78d49","b8b2a4"]:
		mat.albedo_color = Color(tint).darkened(0.19)
		mat.metallic = 0.54
		mat.roughness = 0.4
		mat.normal_enabled = true
		mat.normal_texture = PAINT.normal_texture
		mat.normal_scale = 0.45
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE*3.4
		mat.roughness_texture = PAINT.roughness_texture
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if tint in ["57718b","5e6464","444b50","96968b","484a46","454745","393b3a","86745b"]:
		mat.albedo_texture = PAINT.albedo_texture
		mat.albedo_color = Color(tint).lightened(0.39)
		mat.normal_enabled = true
		mat.normal_texture = PAINT.normal_texture
		mat.normal_scale = 0.46
		mat.uv1_scale = Vector3(0.65,0.38,1)
		mat.metallic = 0.64
		mat.roughness = 0.52
		mat.emission_enabled = false
	elif tint in ["282b29","3e403f","302925","493630"]:
		mat.normal_enabled = true
		mat.normal_texture = LEATHER.normal_texture
		mat.normal_scale = 0.55
		mat.roughness = 0.84
		mat.emission_enabled = false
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

# One shared, tapered canvas mesh. Gathered fabric at the wrist and
# diagonal folds on the inside of the elbow break up the sleeve silhouette.
static var canvas_mesh: ArrayMesh
static func canvas_shape():
	if canvas_mesh: return canvas_mesh
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous = []
	for row in 49:
		var u = row/48.0
		var ring = []
		for j in 32:
			var a = j*TAU/32.0
			var tuck = 0.5+0.5*cos(2.0*a+u*4.0)
			var crease = cos(u*46+sin(a*2+u*8)*1.85+2.6*cos(a))
			var radius = 0.074+0.029*u+0.012*sin(u*PI)
			radius += smoothstep(0,0.12,u)*(0.008*crease*(0.35+tuck)+0.003*sin(5*a+8*u))
			radius -= 0.008*exp(-pow((u-0.09)/0.034,2))
			radius += 0.0035*exp(-pow((u-0.14)/0.03,2))
			radius += 0.002*cos(7.0*a+u*3.0)*smoothstep(0.0,0.15,u)
			ring.append(Vector3(sin(a)*radius,0.5-u,cos(a)*radius*0.96))
		if row>0:
			for j in 32:
				# Duplicate only the seam. Each fold carries the weave around
				# the forearm rather than projecting through both sides.
				for corner in [0,1,3,0,3,2]:
					var col = j+(corner&1)
					var source = previous if corner<2 else ring
					st.set_uv(Vector2(col/32.0,(row-int(corner<2))/48.0))
					st.add_vertex(source[col%32])
		previous = ring
	st.generate_normals()
	st.generate_tangents()
	st.index()
	canvas_mesh = st.commit()
	return canvas_mesh

func _ready():
	# Keep the entire first-person rig within the body collision radius.
	scale = Vector3.ONE if display_only else Vector3.ONE*0.23
	add_child(grip)
	add_child(sleeve)
	if display_only: return
	var canvas = part(sleeve,Vector3.ZERO,canvas_shape(),"34463e")
	canvas.material_override = workwear(false)
	left_sleeve = Node3D.new()
	add_child(left_sleeve)
	part(left_sleeve,Vector3.ZERO,canvas_shape(),"34463e").material_override = canvas.material_override

func workwear(is_glove):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://workwear.gdshader")
	mat.set_shader_parameter("grain_map",preload("res://geology.res"))
	if is_glove:
		mat.set_shader_parameter("hide",LEATHER.albedo_texture)
		mat.set_shader_parameter("leather_normal",LEATHER.normal_texture)
		mat.set_shader_parameter("leather_rough",LEATHER.roughness_texture)
	else:
		mat.set_shader_parameter("denim",DENIM.albedo_texture)
		mat.set_shader_parameter("denim_normal",DENIM.normal_texture)
		mat.set_shader_parameter("denim_arm",DENIM.orm_texture)
	mat.set_shader_parameter("smear",glove_mud)
	mat.set_shader_parameter("glove",is_glove)
	mat.set_shader_parameter("abrasion",abrasion)
	mat.set_shader_parameter("residue",cloth_tint)
	mat.set_shader_parameter("buildup",cloth_dust)
	return mat

const DENIM = preload("res://workshop/denim.res")
const LEATHER = preload("res://workshop/brown_leather.res")
const PAINT = preload("res://workshop/rusty_painted_metal.res")
const SPADE = preload("res://workshop/spade.res")
const SUPPORT_GRIPS = [preload("res://workshop/spade_support.res"),preload("res://workshop/pick_support.res"),
	preload("res://workshop/drill_support.res"),preload("res://workshop/drill_support.res")]
const GRIP_BY_TOOL = [0,2,1,1]
const GRIPS = [preload("res://workshop/spade_glove.res"),preload("res://workshop/drill_glove.res"),preload("res://workshop/pick_glove.res")]
const WRIST = Vector3(0.069,-0.014,0.116)

func contact(color,water=0.0,volume=1,normal=Vector3.ZERO):
	# Use the reflected view ray in tool space, including the mirrored pick.
	recoil_axis = Vector3.BACK
	if kind==1 and normal.length_squared()>0.001:
		var face = global_basis.orthonormalized().inverse()*normal.normalized()
		recoil_axis = Vector3.BACK.lerp(Vector3.FORWARD.bounce(face),0.32).normalized()
	abrasion = minf(1.0,abrasion+0.0035+0.0015*resistance)
	cloth_tint = color if cloth_dust==0 else cloth_tint.lerp(color,0.25)
	cloth_dust = minf(1.0,cloth_dust+0.12+0.16*water)
	# The guide hand is closer to the cutting face. Wet clods splash the
	# shovel cuff while dry drill fines spread farther up the sleeve.
	var dose = 0.09+0.06*smoothstep(0.0,6.0,volume)
	if kind==0: dose += 0.18*water
	elif kind>=2: dose += 0.11*(1.0-water)
	var exposure = Vector2(1.0,0.39) if kind==1 else Vector2(0.39,1.0)
	arm_dust += (Vector2.ONE-arm_dust)*exposure*clampf(dose,0,1)
	glove_mud = maxf(water,glove_mud*0.85)
	mud = maxf(water,lerpf(mud*0.79,1.0,water*0.69))
	release_phase = 0.71+water*0.075
	dust_color = color if dirt==0.0 else dust_color.lerp(color,0.38)
	dirt = minf(1.0,dirt+0.16+0.17*water)
	if scoop:
		# The volume is the number of cells actually removed in this cut.
		scoop_load = clampf(0.18+0.52*smoothstep(1.0,7.0,volume)+0.45*water,0,1)
		sifted = false
		loaded_soil = not reduced
		soil_color = color
		for lump in scoop.get_children():
			lump.set_instance_shader_parameter("moisture",water)
	apply_dust()

func set_wear(fraction):
	for material in blades:
		material.set_shader_parameter("wear_level",clampf(fraction,0,1))

func apply_dust():
	if display_only: return
	if rear and support:
		var layers = Vector2(arm_dust.y,arm_dust.x) if kind==1 else arm_dust
		rear.get_child(0).set_instance_shader_parameter("fallout",layers.x)
		support.get_child(0).set_instance_shader_parameter("fallout",layers.y)
		sleeve.get_child(0).set_instance_shader_parameter("fallout",layers.x)
		left_sleeve.get_child(0).set_instance_shader_parameter("fallout",layers.y)
	for blade in blades: blade.set_shader_parameter("mud",mud)
	for mat in blades:
		mat.set_shader_parameter("residue",dust_color)
		mat.set_shader_parameter("buildup",dirt)
	for mat in [glove_material,left_glove,sleeve.get_child(0).material_override]:
		mat.set_shader_parameter("abrasion",abrasion)
		mat.set_shader_parameter("residue",cloth_tint)
		mat.set_shader_parameter("buildup",cloth_dust)
		mat.set_shader_parameter("smear",glove_mud)

var cart_side = 0.0
var last_buried = -1.0

func equip(index,level=0,attachment=0,quality=0,head_level=0,fitting=0):
	# Reflect both arms about the camera plane. Keep the local IK and
	# the forged point in the same coordinate system for contact tracking.
	if not display_only:
		basis = (Basis.FLIP_X if index==1 else Basis.IDENTITY).scaled(Vector3.ONE*0.23)
	if precision_rig:
		precision_rig.free()
		precision_rig = null
		grip.show()
	trigger = null
	cart_side = 0.0
	crouch = 0.0
	twist = 0.0
	squeeze = 0.0
	last_buried = -1.0
	tracking = false
	momentum = Vector2.ZERO
	if not display_only and index!=kind:
		residue_by_tool[kind] = [dirt,mud,dust_color]
		var saved = residue_by_tool.get(index,[0.0,0.0,Color.WHITE])
		dirt = saved[0]
		mud = saved[1]
		dust_color = saved[2]
	drilling = false
	aim_offset = Vector3.ZERO
	slope_roll = 0.0
	cycle_scale = 1.0
	ring_rate = 1.26
	feed = 0.0
	spin = 0.0
	fins = null
	embedded = false
	scoop_load = 0.0
	recoil_axis = Vector3.BACK
	drill_brace = 0.0
	stance = Vector3.ZERO
	tremor = Vector2.ZERO
	arm_load = Vector2.ZERO
	shoulder_load = Vector2.ZERO
	shoulder_speed = Vector2.ZERO
	motor_pulse = Vector2.ZERO
	last_moisture = -1
	handles.clear()
	pressure = 0.0
	surge = 0.0
	penetration = 0.0
	edge_part = fitting
	head_tier = head_level if index==1 else 0
	grade = quality
	rank = level
	module = attachment
	lights.clear()
	blades.clear()
	loaded_soil = false
	scoop = null
	rotor = null
	bit = null
	kind = index
	for child in grip.get_children():
		grip.remove_child(child)
		child.queue_free()
	guided_cut = false
	if not display_only:
		hands()
		shadow_rig = Node3D.new()
		shadow_rig.name = "LampSilhouette"
		shadow_rig.scale = Vector3.ONE*SHADOW_SCALE
		shadow_rig.hide()
		grip.add_child(shadow_rig)
	if index==0: shovel()
	elif index==1: pickaxe()
	else: drill(index==3)
	apply_dust()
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
	glove_material = workwear(true)
	rear = Node3D.new()
	rear.name = "RearGrip"
	if kind==0: rear.position = Vector3.DOWN*0.24
	grip.add_child(rear)
	cuff = make_hand(rear,glove_material)
	support = Node3D.new()
	support.name = "SupportGrip"
	grip.add_child(support)
	left_glove = workwear(true)
	left_cuff = make_hand(support,left_glove,SUPPORT_GRIPS[kind])

func fit_hand(palm,radius,rest_radius,hardware=Vector4.ZERO):
	var mesh = palm.get_child(0)
	var axis = palm.basis.orthonormalized()
	mesh.set_instance_shader_parameter("handle_fit",Vector4(radius,rest_radius,axis.x.z,axis.z.z))
	mesh.set_instance_shader_parameter("hardware",hardware)

func make_hand(parent,material,shape=null):
	var glove = part(parent,Vector3.ZERO,shape if shape else GRIPS[GRIP_BY_TOOL[kind]],"70442e")
	material.set_shader_parameter("wrist",WRIST)
	glove.material_override = material
	var strap = Node3D.new()
	parent.add_child(strap)
	strap.position = WRIST
	strap.rotation.x = PI/2
	# A rounded leather gusset bridges the glove and rigid strap during wrist flexion.
	var gusset = SphereMesh.new()
	gusset.radius = 0.069
	gusset.height = 0.138
	gusset.radial_segments = 28
	gusset.rings = 8
	part(strap,Vector3.DOWN*0.007,gusset,"573c28").material_override = LEATHER
	var leather = tube(strap,Vector3.UP*0.027,0.102,0.079,0.067,"573c28")
	leather.mesh.radial_segments = 36
	leather.material_override = material
	leather.set_instance_shader_parameter("wrist_band",1.0)
	for y in [-0.017,0.066]:
		var radius = 0.069 if y<0 else 0.079
		tube(strap,Vector3.UP*y,0.0035,radius,radius,"866043").mesh.radial_segments = 36
	var band = tube(strap,Vector3.UP*0.03,0.038,0.079,0.078,"302925")
	band.mesh.radial_segments = 36
	band.material_override = material
	band.set_instance_shader_parameter("wrist_band",2.0)
	for side in [-1,1]:
		var stud = tube(strap,Vector3(0.0,0.03,side*0.079),0.006,0.009,0.010,"b78d49")
		stud.rotation.x = PI*0.5
	var buckle = part(strap,Vector3(-0.080,0.030,0),preload("res://cuff_buckle.gd").build(),"a88c5d")
	buckle.material_override.emission_enabled = false
	buckle.material_override.metallic = 0.73
	buckle.material_override.roughness = 0.34

	return strap

func blade_material(steel):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://spade.gdshader")
	mat.set_shader_parameter("color_map",preload("res://workshop/spade_diff.res"))
	mat.set_shader_parameter("arm",preload("res://workshop/spade_arm.res"))
	mat.set_shader_parameter("relief",preload("res://workshop/spade_nor_gl.res"))
	mat.set_shader_parameter("steel",steel)
	var oak = preload("res://nature/weathered_brown_planks.res")
	mat.set_shader_parameter("timber",oak.albedo_texture)
	mat.set_shader_parameter("fibres",oak.normal_texture)
	blades.append(mat)
	return mat

func shovel():
	var tool = part(grip,Vector3.ZERO,SPADE,"ffffff")
	tool.material_override = null
	shadow_part(tool,tool.transform)
	for i in SPADE.get_surface_count():
		tool.set_surface_override_material(i,blade_material(false))
	if rank>0: reinforce_blade()
	if display_only: return
	scoop = Node3D.new()
	grip.add_child(scoop)
	scoop.hide()
	for j in 4:
		var lump = part(scoop,Vector3((j%2-0.5)*0.10,0.4+0.078*(j/2),0.042),Spoil.clod(j),"67442e")
		lump.rotation = Vector3(0.42*j,1.9*j,0.46*j)
		lump.scale = Vector3(1.15,1.22,0.74)
		Spoil.dress(lump,0.0,0.0,3.8)

func pickaxe():
	var head = part(grip,Vector3.ZERO,preload("res://pick_head.gd").build(),"73828a")
	head.name = "ForgedHead"
	head.material_override = blade_material(true)
	head.material_override.set_shader_parameter("head_tier",head_tier)
	if edge_part:
		head.material_override.set_shader_parameter("insert_tint",Color(EDGE[edge_part]))
		collar(grip,0.117,0.022,0.035,EDGE[edge_part])
	if head_tier>0:
		for i in head_tier:
			collar(grip,0.154+i*0.036,0.014,0.035,["b78d49","bfd6df","69e3dd"][head_tier-1])
		for side in [-1,1]:
			var pin = tube(grip,Vector3(side*0.024,0.505,0.05),0.009,0.009,0.009,"ffc454")
			pin.rotation.x = PI/2
			pin.mesh.radial_segments = 6
	var handle = tube(grip,Vector3.UP*0.16,0.83,0.032,0.027,"925733")
	handle.mesh.radial_segments = 36
	handle.name = "HickoryShaft"
	handle.scale.z = 1.11
	shadow_part(head,head.transform)
	shadow_part(handle,handle.transform)
	handle.material_override = blade_material(false)
	handle.material_override.set_shader_parameter("shaft",true)
	# Oval ferrule below the eye, wood end grain and a driven steel wedge.
	for h in [-0.227,-0.19,0.126,0.434]:
		var ferrule = collar(grip,h,0.018,0.037,"5e6464")
		ferrule.scale.z = 1.12
		ferrule.mesh.radial_segments = 24
	block(grip,Vector3(0,0.575,0),Vector3(0.008,0.005,0.059),"96968b")
	# Tapered socket between the forging and the leather wrap.
	var socket = tube(grip,Vector3.UP*0.448,0.044,0.043,0.035,"5e6464")
	socket.mesh.radial_segments = 32
	socket.scale.z = 1.12
	tube(grip,Vector3.UP*0.548,0.023,0.035,0.038,"454745").scale.z = 1.15
	tube(grip,Vector3.UP*0.36,0.1,0.039,0.034,"352c28").material_override = LEATHER
	for i in 5: collar(grip,0.322+0.019*i,0.004,0.039,"493630")
	if rank==0: return
	for h in [0.18,0.26,0.438]: collar(grip,h,0.019,0.042,"ffc454")
	if module==1: collar(grip,0.22,0.025,0.039,"61eac8")
	if module==2: head.scale.x = 1.12
	if rank>=2:
		for side in [-1,1]:
			block(grip,Vector3(0.049*side,0.502,0),Vector3(0.016,0.101,0.092),"bfd6df")
	if rank>=3:
		shine(collar(grip,0.288,0.015,0.038,hue()))
	if rank>=4:
		for side in [-1,1]:
			block(grip,Vector3(0.092*side,0.495,0),Vector3(0.016,0.079,0.069),"644c91").rotation.z = -side*0.25
	if rank==5:
		block(grip,Vector3(0,0.506,0.051),Vector3(0.057,0.057,0.016),"ffc454").rotation.z = PI/4
		shine(block(grip,Vector3(0,0.506,0.063),Vector3(0.032,0.032,0.01),hue())).rotation.z = PI/4

func rubber_handle(at,height,radius):
	var handle = tube(grip,at,height,0.038,radius,"282b29")
	handle.mesh.radial_segments = 28
	var rubber = ShaderMaterial.new()
	rubber.shader = preload("res://rubber_grip.gdshader")
	rubber.set_shader_parameter("grain",preload("res://geology.res"))
	handle.material_override = rubber
	handles.append(handle)

func drill(solar):
	var casing = "753852" if solar else "e58b2d"
	if rank>=2: casing = "392c50" if solar else "274467"
	var accent = "ffce48" if solar else "64dfe5"
	if rank>=3: accent = hue()
	rubber_handle(Vector3.ZERO,0.264,0.042)
	for j in 4:
		collar(grip,-0.081-j*0.012,0.006,0.043,"3e403f")
	collar(grip,-0.132,0.021,0.049,"69645b")
	trigger = block(grip,Vector3(0,0.052,-0.041),Vector3(0.032,0.027,0.016),"d46c24")
	trigger.name = "Trigger"
	# A second handle is bolted to the forward housing, clear of the rotating chuck.
	var brace = block(grip,Vector3(SIDE_HANDLE.x*0.5,0.18,SIDE_HANDLE.z),Vector3(0.266,0.055,0.064),"57718b")
	brace.name = "SideBracket"
	rubber_handle(SIDE_HANDLE,0.254,0.041)
	for side in [-1,1]:
		var ring = collar(grip,0,0.019,0.048,"748da4")
		ring.position = SIDE_HANDLE+Vector3.UP*side*0.123
	var motor = Node3D.new()
	grip.add_child(motor)
	motor.position = Vector3(0,0.18,-0.08)
	motor.rotation.x = -PI/2
	var housing = tube(motor,Vector3.ZERO,0.38,0.105,0.121,casing)
	housing.mesh.radial_segments = 32
	shadow_part(housing,motor.transform*housing.transform)
	var paint = ShaderMaterial.new()
	paint.shader = preload("res://motor.gdshader")
	paint.set_shader_parameter("paint",PAINT.albedo_texture)
	paint.set_shader_parameter("bump",PAINT.normal_texture)
	paint.set_shader_parameter("arm",PAINT.roughness_texture)
	paint.set_shader_parameter("tint",Color(casing))
	housing.material_override = paint
	blades.append(paint)
	for h in [-0.18,-0.145,0.116,0.184]:
		collar(motor,h,0.022,0.129,"393b3a").mesh.radial_segments = 32
	for h in [-0.158,0.132]:
		collar(motor,h,0.009,0.127,"96968b").mesh.radial_segments = 32
	for h in [-0.084,0.158]:
		var band = tube(motor,Vector3.UP*h,0.009,0.124,0.124,accent)
		band.mesh.radial_segments = 32
		band.material_override.emission = Color(accent)*0.48
	var cap = tube(motor,Vector3.DOWN*0.21,0.046,0.124,0.104,"3e4243")
	cap.mesh.radial_segments = 32
	cap.material_override = paint
	collar(motor,-0.235,0.012,0.105,"5e5c56")
	collar(motor,-0.242,0.012,0.086,"151819")
	var cover = part(motor,Vector3.ZERO,preload("res://motor_cover.gd").build(solar),"ffffff")
	cover.name = "MotorCover"
	var metal = cover.material_override
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	metal.emission_enabled = false
	metal.metallic = 0.63
	metal.roughness = 0.41
	metal.normal_enabled = true
	metal.normal_texture = PAINT.normal_texture
	metal.normal_scale = 0.32
	metal.uv1_triplanar = true
	metal.uv1_scale = Vector3.ONE*6.0
	collar(motor,-0.257,0.012,0.031,"454745")
	collar(motor,-0.264,0.006,0.018,accent)
	if solar:
		fins = Node3D.new()
		motor.add_child(fins)
		for i in 8:
			var angle = TAU*i/8
			var fin = block(fins,Vector3(sin(angle)*0.138,0.018,cos(angle)*0.138),Vector3(0.022,0.19,0.057),accent)
			fin.rotation.y = angle
			fin.material_override.emission = Color("ff9524")*0.22
	bit = Node3D.new()
	motor.add_child(bit)
	var chuck = tube(bit,Vector3.UP*0.215,0.058,0.092,0.119,"5e6464")
	chuck.mesh.radial_segments = 32
	for j in 3:
		var a = j*TAU/3
		var jaw = block(bit,Vector3(sin(a)*0.069,0.248,cos(a)*0.069),Vector3(0.039,0.04,0.029),"96968b")
		jaw.rotation = Vector3(-0.22,a,0)
	for h in [0.199,0.217]:
		var band = collar(bit,h,0.006,0.118 if h<0.21 else 0.109,"444b50")
		band.mesh.radial_segments = 32
	var shaft = tube(bit,Vector3.UP*0.38,0.31,0.005,0.066,"444b50")
	shadow_part(shaft,motor.transform*bit.transform*shaft.transform)
	part(bit,Vector3.ZERO,auger(),EDGE[edge_part] if edge_part else ("b78d49" if solar else "bed0d8"))
	for side in [-1,1]:
		for j in 3:
			var lamp = block(motor,Vector3(side*0.074,0.026+j*0.022,-0.085),Vector3(0.016,0.012,0.016),accent)
			lamp.material_override.emission = Color(accent)*0.66
	if rank>0: reinforce_motor(motor)

# Two continuous flutes taper towards the point. Both share the bit pivot.
static var cutter: ArrayMesh
static func auger():
	if cutter: return cutter
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for start in [0.0,PI]:
		var last = []
		for j in 81:
			var t = j/80.0
			var a = start+t*TAU*2.15
			var direction = Vector3(cos(a),0,sin(a))
			var axis = Vector3.UP*(0.233+0.298*t)
			var inner = direction*lerpf(0.061,0.003,t)
			var outer = direction*lerpf(0.108,0.009,t)
			var half = Vector3.UP*lerpf(0.012,0.003,t)
			var row = [axis+inner-half,axis+outer-half*0.42,axis+outer+half*0.42,axis+inner+half]
			if j>0:
				for k in 3:
					for p in [last[k],row[k],row[k+1],last[k],row[k+1],last[k+1]]: st.add_vertex(p)
			last = row
	st.generate_normals()
	st.index()
	cutter = st.commit()
	return cutter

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

# In view-model units. Solve the elbow on the intersection of the upper
# arm and forearm spheres. The pole keeps the elbow outside the sight line.
const FOREARM = 0.78
const UPPER_ARM = 0.79
const POINT = Vector3(0.325,0.347,0)
const PICK_CONTACT = Vector3(-0.96,1.34,0.11)

# Rotate the shoulder girdle around the spine. Keep wrist targets in
# tool space, independent of the body motion and camera aim.
func shoulder_for(side):
	var rest = Vector3(0.69,-0.48,0.31) if side==1 else Vector3(-0.59,-0.48,0.18)
	if reduced: return rest
	var pivot = Vector3(0,-0.48,0.25)
	var turn = Basis(Vector3.UP,twist)*Basis(Vector3.BACK,twist*0.29)
	var lean = Vector3(transfer*0.037,-0.13*crouch+chest,-0.105*crouch-0.061*transfer)
	lean += Vector3(0.073*stance.x,-0.070*stance.y,-0.082*stance.y-0.046*side*stance.z)
	var load_side = shoulder_load.x if side==1 else shoulder_load.y
	# Tired shoulders drop at rest and rise slightly on inhalation.
	lean += Vector3(0.009*side,-0.036,-0.018)*fatigue*(1.0-0.52*squeeze)
	lean.z -= chest*0.42
	# Absorb impact at the shoulders. The shaft and wrist targets stay locked.
	lean += Vector3(0.021*side,-0.047,0.034 if kind==1 else -0.018)*load_side
	# The motor impulse reaches the shoulders later and weaker than the elbows.
	lean += Vector3(0.002*side,-0.003,0.007)*motor_pulse[0 if side==1 else 1]
	return pivot+turn*(rest-pivot)+lean

func elbow_for(wrist,side=1):
	var shoulder = shoulder_for(side)
	var axis = (shoulder-wrist).normalized()
	var distance = minf(shoulder.distance_to(wrist),UPPER_ARM+FOREARM-0.001)
	var along = (FOREARM*FOREARM-UPPER_ARM*UPPER_ARM+distance*distance)/(2*distance)
	var pole: Vector3
	if kind==0:
		pole = Vector3(0.62,-1,-0.08) if side==1 else Vector3(-1,-0.42,-0.16)
	elif kind>=2:
		pole = Vector3(side,-0.23-0.1*brace,-0.12)
	elif side==1:
		# Open the trailing elbow as the shaft crosses the body. The
		# mirrored pick puts this arm on the left of the screen.
		pole = Vector3(1.0,0.46+0.72*absf(grip.basis.y.x),0)
	else:
		var spread = 0.68+transfer*0.13*side+brace*(0.29 if side>0 else -0.16)
		var swing_weight = 0.0 if reduced else stride_weight*cos(stride_phase)*0.076
		pole = Vector3(spread*side+swing_weight,-1.0-0.10*transfer*side,-0.18*brace-0.12*transfer)
	var reaction = arm_load.x if side==1 else arm_load.y
	pole += Vector3(0.11*side,-0.14,0.075)*reaction
	if kind>=2:
		# Rear elbow braces against the ribs while the front arm opposes torque.
		pole += (Vector3(-0.13,-0.16,0.07) if side>0 else Vector3(0.09,-0.11,0.04))*drill_brace
		pole += Vector3(side*0.012,0.021,0.015)*motor_pulse[0 if side==1 else 1]
	pole = pole.slide(axis).normalized()
	var radius = sqrt(maxf(0,FOREARM*FOREARM-along*along))
	# Swivel around the shoulder-wrist axis, never translating a planted hand.
	# The rear hand on the shovel follows the transverse handle.
	var bar = grip.basis.x if kind==0 and side==1 else grip.basis.y
	var tangent = axis.cross(pole)
	var deviation = (axis*along+pole*radius).dot(bar)/FOREARM
	# A small rotation about the reach axis changes shaft alignment by
	# this derivative. Damping avoids a flip near parallel configurations.
	var slope = tangent.dot(bar)*radius/FOREARM
	var excess = smoothstep(0.12,0.48,absf(deviation))
	var roll = clampf(-deviation*excess*slope/(0.48+slope*slope),-0.36,0.36)
	pole = pole*cos(roll)+tangent*sin(roll)
	return wrist+axis*along+pole*radius

# The hands are camera-scaled. Project the selected point onto the
# contact plane so a small head movement doesn't drag the edge sideways.
func track_contact(point,normal):
	aim_offset = Vector3.ZERO
	slope_roll = 0.0
	if reduced or kind>=2: return
	var p = to_local(point)
	if p.z>=0: return
	var reach = 1.43 if kind==0 else 1.32
	aim_offset = (Vector3(p.x,p.y,0)*(-reach/p.z)).limit_length(0.16)
	var n = global_basis.orthonormalized().inverse()*normal
	var across = Vector3.RIGHT.slide(n)
	if across.x>0.1: slope_roll = clampf(atan2(across.y,across.x),-0.24,0.24)

func animate(dt, swing, speed):
	if not display_only: dry_soil(dt)
	if reduced or (windup==0 and swing==0):
		aim_offset = Vector3.ZERO
		slope_roll = 0.0
	age += dt
	if rank>=3:
		var brightness = 0.66 if reduced else 0.72+0.16*sin(age*2.6)+swing*0.4
		for mat in lights: mat.emission_energy_multiplier = brightness
	if rotor and not reduced: rotor.rotate_y(dt*(0.52+swing*4.6))
	if display_only: return
	update_workwear(dt)
	if precision_rig and precision_rig.visible:
		if precision_rig.recovery>0:
			precision_rig.recovery -= dt
			if precision_rig.recovery<=0 or reduced:
				end_precision()
				draw_time = 0.24
		if precision_rig.visible:
			precision_rig.pose_tools()
			return
	# swing counts down from 1 to 0 within one strike, even with speed upgrades.
	var t = 1.0-swing
	# Lead with the elbows, then transfer the weight into the tool.
	var guided = kind==1 and guided_cut and windup>0 and not reduced
	var gather = 0.59 if guided else (0.72 if kind==1 else 0.62)
	var load_back = sin(PI*smoothstep(0.0,gather,windup)) if not reduced else 0.0
	if guided: load_back *= 0.54
	# The input windup reaches the face before the terrain breaks.
	var reach = [0.115,0.105,0.14,0.12][kind]
	# Compress the grip on contact, then release without rotating the camera
	# or delaying the next input. Hard ore holds the edge a little longer.
	var compression = 0.0
	if not reduced and kind>=2:
		var hold = 0.16 + resistance*0.10
		compression = resistance*smoothstep(0.0,reach,t)*(1.0-smoothstep(hold,hold+0.13,t))
		if t>reach and t<0.40:
			t = reach+(0.40-reach)*maxf(0.0,t-hold)/(0.40-hold)
	var drive = smoothstep(0.18,1.0,windup) if windup>0 else 1.0
	if kind==1 and windup>0:
		# A loaded pick accelerates towards the rock, then stops at contact.
		var u = smoothstep(0.12,1.0,windup)
		drive = u*(0.63+0.37*u)
		if guided:
			# Set the guide hand, then drive the last part of the arc
			# quickly. Both paths finish at the same contact and time.
			drive = 0.31*smoothstep(0.03,0.47,windup)+0.69*smoothstep(0.48,1.0,windup)
	var hit = drive*(1.0-smoothstep(0.22,0.63 if kind<2 else 0.76,t))
	if windup>0: hit = drive
	if kind==0:
		hit = smoothstep(0.02,0.46,windup) if windup>0 else 1.0-smoothstep(0.26,0.65,t)
	# Work in the unwarped time remaining after impact. A lodged point
	# stops the head while the hands load the shaft. A broken face yields.
	var lodged = kind==1 and embedded and not reduced and windup==0 and swing>0
	var hardness = clampf(resistance,0.45,1.4)
	var release_at = 0.22+0.11*hardness
	var pry = 0.0
	var snap = 0.0
	if kind==1 and windup==0:
		hit = 1.0-smoothstep(0.08,0.87,t)
		if lodged:
			hit = 1.0-smoothstep(release_at,0.93,t)
			pry = smoothstep(0.055,release_at,t)*(1.0-smoothstep(release_at,release_at+0.17,t))
			snap = sin(PI*smoothstep(release_at,release_at+0.30,t))

	# Release stored energy only once the tip unlocks. A broken face
	# still allows follow-through. The rebound peaks before the arms catch it.
	var recoil = 0.0
	if lodged:
		var phase = smoothstep(release_at,release_at+0.25,t)
		recoil = sin(PI*phase)*smoothstep(0.72,1.4,hardness)
	var payload = 0.0
	if kind==0 and windup==0 and not reduced:
		payload = scoop_load*smoothstep(0.20,0.46,t)*(1.0-smoothstep(release_phase-0.09,release_phase,t))
	# Shoulders follow sustained motor load rather than each percussion cycle.
	var thrust = clampf(pressure,0,1.35)*feed if kind>=2 and drilling else 0.0
	drill_brace = 0.0 if reduced else lerpf(drill_brace,thrust,1.0-exp(-dt*(10.0 if thrust>drill_brace else 16.0)))
	motor_pulse = Vector2.ZERO
	if not reduced and drilling and kind>=2:
		var drive_force = minf(thrust,drill_brace)*(0.38 if kind==3 else 1.0)
		motor_pulse = Vector2(0.62*sin(percussion-0.93),sin(percussion-0.38))*drive_force
	var rebound = sin(PI*smoothstep(0.22,0.58,t))*resistance
	var lift = sin(PI*smoothstep(0.42,1,t))
	if lodged: rebound = 0.36*snap
	if reduced: rebound = 0.0
	var strength = 0.32 if reduced else 1.0
	hit *= strength
	lift *= strength
	# Distance drives the walking rhythm. Keep the grip steady on contact.
	stride_phase = fmod(stride_phase+dt*speed*2.4,TAU)
	stride_weight = lerpf(stride_weight,clampf(speed/4.0,0.0,1.0),1.0-exp(-dt*12.0))
	# The rear elbow opens on the lift. The guide elbow folds toward the ribs.
	brace = (load_back+0.53*hit-0.35*lift) if kind<2 and not reduced else 0.0
	# Drive both elbows from the trunk. The contact point remains fixed
	# while the upper body follows through and recovers after the strike.
	var effort = (0.63*load_back+hit*resistance-0.41*lift) if kind<2 else feed*0.47
	if lodged: effort -= 0.57*pry+0.94*snap+0.36*recoil
	if kind==0: effort += payload*0.37
	if kind>=2:
		effort += 0.53*drill_brace-0.29*surge
		brace = 0.31*drill_brace
	transfer = 0.0 if reduced else lerpf(transfer,effort,1.0-exp(-dt*15.0))
	torso = 0.0 if reduced else lerpf(torso,burden,1.0-exp(-dt*5.0))
	var gait = 0.0 if reduced else stride_weight*(1.0-hit)*(1.0-windup)*(1.0-feed)
	var breath = 0.0 if reduced else (1.0-hit)*(1.0-windup)*(1.0-feed)
	breath_phase = fmod(breath_phase+dt*(1.72+1.55*fatigue),TAU)
	# Shorter intake, longer release after exertion. Match the existing audio clock.
	var breathing = sin(breath_phase)+0.15*sin(2.0*breath_phase)
	breathing += fatigue*(0.11*sin(2.0*breath_phase)-0.08*cos(3.0*breath_phase))
	# Brace through the hardest part of a stroke without stopping the audio clock.
	var held = maxf(pry,maxf(payload,clampf(thrust,0,1)))
	chest = 0.0 if reduced else (0.006+0.025*fatigue)*breathing*(1.0-0.62*held)
	var sway = breath*(chest-0.031*fatigue)+gait*0.009*sin(stride_phase*2)
	# Squat through insertion and rise with the load. The pick counter-rotates
	# during the backswing, then the driving shoulder follows the strike.
	var bend = 0.0
	var turn = 0.0
	var tension = 0.0
	if kind==0:
		bend = smoothstep(0.1,0.74,windup) if windup>0 else 1.0-smoothstep(0.14,0.67,t)
		turn = 0.085*bend+0.16*lift*(cart_side if cart_side!=0 else -1.0)
		bend += 0.32*payload
		tension = bend*(0.75+mud*0.23)+0.57*lift+0.29*payload
	elif kind==1:
		bend = hit*0.31
		turn = -0.29*load_back+0.19*hit-0.064*rebound
		tension = 0.41*load_back+hit*resistance
		if lodged:
			turn -= 0.15*pry+0.24*snap
			bend -= 0.12*pry+0.17*snap
			tension = 0.52*hit+0.65*pry+0.21*snap+0.28*recoil
	else:
		bend = 0.26*feed+0.23*drill_brace
		turn = -0.12*feed-0.05*drill_brace
		tension = feed*(0.48+0.46*pressure)
	# The guiding arm catches the head first. The driving arm follows,
	# with different loads for shovelling and sustained motor pressure.
	var load_target = Vector2.ZERO
	var balance = Vector3.ZERO
	if not reduced:
		if kind==1 and windup>0:
			# The forward hand lifts the head, the rear hand accelerates the shaft.
			var leverage = 1.0+0.045*head_tier
			# Weight crosses from the rear boot before the head hits.
			var plant = smoothstep(0.40,0.92,windup)
			balance = Vector3(0.64*load_back-0.56*plant,0.34*plant,plant-0.78*load_back)*leverage
			turn += 0.043*balance.z
			load_target = Vector2(0.32*load_back+0.48*drive,0.54*load_back+0.14*drive)*leverage
		elif kind==1 and swing>0:
			var impact = hardness*sin(PI*smoothstep(0.0,0.26,t))
			var follow = 1.0-smoothstep(0.13,0.69,t)
			balance = Vector3(-0.56,0.34,1.0)*follow*(1.0+0.045*head_tier)
			balance += Vector3(0.33,-0.14,-0.43)*pry
			turn += 0.043*balance.z
			load_target = Vector2(0.61*impact+0.52*snap,impact+0.31*pry)
			if lodged:
				# Pull from the rear grip before the head unlocks, then catch its weight.
				load_target += Vector2(0.45*pry*hardness,0.38*recoil)
				brace -= 0.19*pry
				tension += 0.14*pry*hardness
		elif kind==0:
			var moment = payload*(1.0+0.31*mud)
			var catch = scoop_load*sin(PI*smoothstep(release_phase,release_phase+0.19,t)) if windup==0 else 0.0
			# Hinge before squatting. Hips rise first when lifting a full blade.
			var hinge = smoothstep(0.03,0.53,windup) if windup>0 else 1.0-smoothstep(0.25,0.70,t)
			var push = insertion(windup)*(1.0-smoothstep(0.73,1.0,windup))
			balance = Vector3(-0.31*hinge+0.34*moment,hinge+0.19*moment,0.26*hinge)
			bend += 0.14*push-0.13*moment
			load_target = Vector2(0.39*bend+0.25*moment+0.23*catch+0.31*push,0.81*moment+0.24*push)
			turn += (cart_side if cart_side!=0 else -1.0)*0.055*moment
		elif kind>=2:
			var torque = (0.54 if kind==3 else 1.0)*drill_brace
			balance = Vector3(-0.24*torque,0.33*drill_brace,-0.41*torque)
			load_target = Vector2(0.42,0.64)*drill_brace+Vector2(0.08,0.12)*motor_pulse
	stance = Vector3.ZERO if reduced else stance.lerp(balance,1.0-exp(-dt*12.0))
	arm_load = Vector2.ZERO if reduced else Vector2(
		lerpf(arm_load.x,load_target.x,1.0-exp(-dt*14.0)),
		lerpf(arm_load.y,load_target.y,1.0-exp(-dt*26.0)))
	var mass = [0.86+mud*0.32+payload*0.36,1.12+0.045*head_tier,1.32,1.46][kind]
	settle_shoulders(dt,arm_load*mass,mass)
	var response = 1.0-exp(-dt*22.0)
	crouch = 0.0 if reduced else lerpf(crouch,bend,response)
	twist = 0.0 if reduced else lerpf(twist,turn,response)
	squeeze = 0.0 if reduced else lerpf(squeeze,clampf(tension,0,1),response)
	glove_material.set_shader_parameter("squeeze",squeeze)
	left_glove.set_shader_parameter("squeeze",minf(1.0,squeeze*(0.76 if kind==1 else 0.95)+arm_load.y*0.18))
	grip.position = Vector3(0.385,-0.439+sway,-0.69)
	if kind<2:
		var steel = kind==1
		grip.position += Vector3(0.085, -0.025, 0) if steel else Vector3(0.045,-0.055,0)*(1.0-hit)
		if steel:
			# The point, not the centre of the head, lands on the reticle.
			var contact = Basis.from_euler(PICK_CONTACT)
			var end = Vector3(0,0,-1.32)+aim_offset-contact*POINT
			grip.position = grip.position.lerp(end,hit)
			# Drive from the rear grip, then pull free below the outward arc.
			var arc = sin(hit*PI)
			var forward = windup>0
			var path = Vector3(0.067,0.135,0.026) if forward else Vector3(-0.025,-0.045,0.063)
			if guided: path = Vector3(0.024,0.048,-0.042)
			grip.position += path*arc*strength
			grip.position += Vector3(0.022,-0.022,0.066)*rebound
			grip.position += Vector3(0.012,-0.036,0.060)*lift
			var angle = hit-0.062*arc*strength if forward else hit+0.05*arc*strength
			grip.basis = Basis.from_euler(Vector3(-0.52,0.79,0.49)).slerp(contact,angle)
			grip.rotation.x += 0.12*rebound+0.08*lift
			if lodged:
				# The projected contact stays fixed until the point breaks free.
				var depth = (0.043+0.023*hardness)*smoothstep(0.0,0.075,t)
				var lock = 1.0-smoothstep(release_at,release_at+0.135,t)
				var pivot = (Vector3(0,0,-1.32)+aim_offset)*(1.0+depth/1.32)
				grip.rotation.z += (0.19+0.068*hardness)*pry-0.125*snap
				grip.rotation.x -= 0.10*pry
				grip.position = grip.position.lerp(pivot-grip.basis*POINT,lock)
				grip.position += Vector3(0.044,-0.042,0.155)*snap*hardness
				var released_tip = grip.transform*POINT
				grip.rotation.x += 0.105*recoil
				grip.rotation.z += 0.075*recoil*recoil_axis.x
				grip.position = released_tip+0.108*recoil*recoil_axis-grip.basis*POINT
			elif not reduced and windup==0:
				# Follow through the broken face, then catch the weight low.
				var through = sin(PI*smoothstep(0.0,0.36,t))
				grip.position += Vector3(-0.018,-0.064,-0.090)*through
				grip.rotation.x -= 0.096*through
			grip.position += Vector3(0.067,0.136,0.096)*load_back
			grip.rotation += Vector3(0.19,-0.08,0.09)*load_back
			# The heavy end trails the wrists as the forearms change direction.
			if forward and not reduced:
				grip.rotation.x += 0.084*sin(TAU*windup)*arc
				grip.rotation.y -= 0.048*arc
				grip.position += Vector3(0.070,-0.021,0.043)*stance.x*arc
				grip.rotation.z += 0.065*stance.z*arc
			grip.position.x -= 0.046*lift
			if forward and not reduced:
				# Rotate around the rear palm, resolving the lag before contact.
				var palm = grip.transform*rear.position
				grip.rotation.z += (0.046+0.009*head_tier)*load_back*(1.0-drive)
				grip.position = palm-grip.basis*rear.position
		else:
			scoop_soil(t,hit,load_back,strength,payload)
		grip.position.z += compression*0.042
		grip.rotation.x += compression*0.082
	else:
		bore(dt,swing,hit,strength)
	# Starting an action immediately takes priority over drawing the tool.
	draw_time = 0.0 if reduced or windup>0 or swing>0 else maxf(0,draw_time-dt)
	var draw = smoothstep(0.0,0.54,draw_time)
	grip.position += Vector3(0.08,-0.38,0.15)*draw
	grip.rotation += Vector3(0.45,-0.12,0.28)*draw
	grip.position.x += 0.015*gait*sin(stride_phase)+0.004*breath*sin(age*1.72-0.83)
	grip.rotation.x += 0.016*gait*sin(stride_phase*2-0.58)
	grip.rotation.z += 0.028*gait*cos(stride_phase)
	var clearance = lowered*(1.0-smoothstep(0.0,0.40,maxf(windup,maxf(feed,swing))))
	grip.position += Vector3(0.31,-0.09,0.0)*clearance
	if kind==0:
		# Only park an idle blade lower. Insertion and lifting keep their anchors.
		grip.position += Vector3(0.058,-0.092,0.015)*clearance*lowered
	grip.rotation.z -= 0.15*clearance
	# The heavier head trails the shoulder as weight crosses to the other boot.
	var inertia = gait*[0.74,0.94,1.18,1.23][kind]
	grip.position.z += 0.021*inertia*cos(stride_phase*2.0-0.55)
	grip.rotation.y += 0.022*inertia*sin(stride_phase-0.45)
	var shift = (1.0-hit)*(1.0-feed)
	grip.position += Vector3(-0.045*transfer,-0.055*torso-0.031*transfer,0.038*torso)*shift
	grip.rotation.z += shift*(0.065*transfer-0.052*torso)
	tremor = Vector2.ZERO
	if not reduced:
		var free = shift*(1.0-windup)
		# Involuntary movement is confined to a resting grip. Never move the
		# camera, the aim ray, a planted edge or a bit under load.
		var strain = smoothstep(0.45,1.0,fatigue)*free*(1.0-squeeze)*(1.0-gait)
		if strain>0 and swing<=0 and windup<=0 and not drilling:
			var pulse = 0.71-0.24*breathing
			tremor = Vector2(sin(age*49.7)+0.32*sin(age*65.2),cos(age*53.3))*strain*pulse*0.006
			grip.position += Vector3(tremor.x,tremor.y,0)
			grip.rotation.z += tremor.x*1.3
		grip.position.z += free*fatigue*chest*0.68
		grip.rotation.z += free*chest*0.48
		var lag = momentum*free
		grip.position += Vector3(lag.x,-lag.y,0)*0.46
		grip.rotation += Vector3(-lag.y,-lag.x,lag.x*0.45)
	if not reduced and windup==0 and kind==1:
		var recovery = sin(PI*smoothstep(0.58,1.0,t))
		grip.rotation.y += recovery*(-0.10)
		grip.position.y -= recovery*0.029*resistance
	# Pivot the handle around the contact instead of displacing the tip.
	# This is evaluated in stroke time, so both hands agree at any frame rate.
	var flex = 0.0
	if not reduced and windup==0 and swing>0:
		var u = clampf(t*cycle_scale,0.0,1.0)
		var pulse = sin(TAU*ring_rate*2.4*u)*exp(-8.0*u)*resistance/mass
		if kind==1:
			# A second, slower settling motion follows the initial vibration.
			flex = pulse*0.105+0.026*(arm_load.y-shoulder_load.y)*sin(PI*t)
			var anchor = grip.transform*POINT
			grip.rotation.x += flex
			grip.position = anchor-grip.basis*POINT
		elif kind==0:
			var heave = sin(PI*smoothstep(0.29,release_phase,t))
			flex = 0.072*mass*heave
			grip.position.y -= 0.032*mass*heave
			grip.rotation.z += flex
		else:
			# A hammer pulse is axial. Preserve the bit contact during a cutting cycle.
			var bit_anchor = grip.transform*BIT_TIP
			flex = 0.036*pulse
			grip.rotation.z += flex
			if drilling: grip.position = bit_anchor-grip.basis*BIT_TIP
			grip.position.z += 0.016*pulse
	shadow_rig.position = grip.basis.transposed()*grip.position*(SHADOW_SCALE-1.0)
	# The rear hand drives the tool. The forward hand slides down the pick
	# on impact, stays behind the shovel blade, or braces the side handle.
	var slide = hit if not reduced else 0.0
	if kind==1:
		var lead = smoothstep(0.04,0.91,slide) if windup>0 else smoothstep(0.13,0.91,slide)
		if guided: lead = smoothstep(0.27,0.98,slide)
		support.position = Vector3.UP*(0.262+0.044*load_back-0.086*lead+0.022*pry+0.031*snap-0.007*arm_load.y)
	elif kind==0:
		support.position = Vector3.UP*(0.195-0.014*slide+0.016*lift+0.006*load_back+0.015*payload)
	else:
		support.position = SIDE_HANDLE
	rear.basis = shaft_palm(rear.position,1)
	support.basis = shaft_palm(support.position,-1)
	if kind==1:
		var bands = float(rank>0)
		var profile = Vector4(1.0+support.position.y,bands,bands*float(module==1),0)
		fit_hand(rear,0.02854,0.0372,Vector4(1,0,0,0))
		fit_hand(support,0.030,0.03596,profile)
	elif kind>=2:
		var travel = 0.009*(1.0-smoothstep(0.0,0.58,feed))
		trigger.position.z = -0.032-travel
		fit_hand(rear,0.040,0.0372,Vector4(0,0,0,travel))
		fit_hand(support,0.0395,0.04092)
	else:
		fit_hand(rear,0.022,0.031)
		fit_hand(support,0.031,0.03208)
	if kind>=2:
		for i in handles.size():
			handles[i].set_instance_shader_parameter("pressure",clampf(squeeze+arm_load[i]*0.28,0,1))
	else:
		var grasp = Vector3(rear.position.y,support.position.y,squeeze)
		blades[1].set_shader_parameter("grasp",grasp)
		if kind==0: blades[0].set_shader_parameter("grasp",grasp)
	solve_arm(grip.transform*rear.transform,cuff,glove_material,sleeve,1)
	solve_arm(grip.transform*support.transform,left_cuff,left_glove,left_sleeve,-1)

func scoop_soil(t,hit,load_back,strength,payload):
	# Brace the edge at the reticle. Lower the handle about that edge before
	# pulling the loaded blade back and rolling the shaft to empty it.
	var plant = insertion(windup)
	var pry = smoothstep(0.67,1.0,windup)
	var lever = smoothstep(0.0,0.26,t) if windup==0 else 0.0
	var buried = plant if windup>0 else 1.0-smoothstep(0.26,0.44,t)
	if reduced: buried = 0.0
	# Keep the visible soil line at the target, extending the cutting lip
	# behind it by 10 cm until the clod is pried free.
	spade_pivot = SPADE_EDGE.lerp(Vector3(0,0.495,0.019),buried)
	if last_buried!=buried:
		last_buried = buried
		blades[0].set_shader_parameter("buried",buried)
	var drag = 0.0 if reduced else clampf(resistance-0.46,0,1)*0.075
	var carry = smoothstep(0.26,0.54+drag+0.058*payload,t)*(1.0-smoothstep(release_phase,1.0,t))
	var roll = smoothstep(0.39,release_phase,t)*(1.0-smoothstep(release_phase,1.0,t))
	var weight = 0.0 if reduced else resistance
	var rest = grip.position + Vector3(0.015,-0.126,0.095)*load_back
	rest += Vector3(0.019,-0.063,-0.048)*stance.y
	# Reach forward on insertion and draw a low arc toward the hip on return.
	rest += Vector3(-0.042,-0.048,0.038)*sin(PI*carry)*strength
	# The cutting lip stops on the surface before the short axial thrust.
	# During the pry it is the fulcrum, not the hand, that stays still.
	var pitch = -1.13+0.33*lever
	if windup>0:
		pitch -= (0.13*(1.0-pry)+0.075*soil_drag*sin(PI*plant))*strength
	var angle = Vector3(pitch,0.41+0.08*lever,0.09-0.055*lever)
	var blade = Basis(Vector3.BACK,slope_roll)*Basis.from_euler(angle)
	var fulcrum = Vector3(0,0,-1.43)+aim_offset
	if windup>0:
		fulcrum.z += 0.135*(1.0-plant)*strength
		fulcrum.y -= 0.015*(1.0-plant)*strength
	grip.position = rest.lerp(fulcrum-blade*spade_pivot,hit)
	if windup>0:
		# Drop the rear hand first, before driving the cutting lip forward.
		grip.position.y -= 0.241*strength*sin(PI*smoothstep(0.07,0.53,windup))
	var idle = Basis.from_euler(Vector3(-0.66,0.39,0.42))
	grip.basis = idle.slerp(blade,hit)
	var side = cart_side if cart_side!=0 else -1.0
	var raised = Basis.from_euler(Vector3(-0.79,0.52,0.13+side*0.29*roll))
	var edge = Vector3(-0.075+side*0.16*roll,0.045-0.103*weight-0.046*roll,-1.03-0.077*weight)
	edge += Vector3(0,-0.085-0.035*mud,0.049+0.023*mud)*payload
	# The hands rise briefly as the last clods leave the blade.
	if not reduced and windup==0:
		edge.y += 0.095*scoop_load*sin(PI*smoothstep(release_phase,release_phase+0.17,t))
	if cart_side!=0: edge += Vector3(side*0.14,0.21,-0.05)*roll
	edge += Vector3(0.052,0.052,-0.084)*sin(PI*carry)*strength
	grip.position = grip.position.lerp(edge-raised*SPADE_EDGE,carry*strength)
	grip.basis = grip.basis.slerp(raised,carry*strength)*Basis(Vector3.UP,side*1.12*roll*strength)
	if reduced or windup>0: loaded_soil = false
	scoop.visible = not reduced and windup==0 and t<release_phase and (loaded_soil or t>0.10)
	if scoop.visible:
		var tip = smoothstep(0.53+0.1*mud,release_phase,t)
		scoop.position = Vector3(side*0.085*tip,0.046*(1.0-carry),0.023*tip)
		# The outside clumps slip first. Wet earth holds together longer.
		for i in scoop.get_child_count():
			var lump = scoop.get_child(i)
			var outer = (i%2==0)==(side<0)
			var slip = smoothstep(0.16 if outer else 0.54,1.0,tip)
			var gather = smoothstep(0.025*(3-i),0.24,t)
			lump.position.x = (i%2-0.5)*(0.105-0.024*mud)+side*slip*0.049*(1.0-0.6*mud)
			lump.position.y = 0.4+0.078*(i/2)+0.05*(1.0-gather)
			lump.position.z = 0.042+0.016*gather-0.022*slip
			lump.rotation.z = 0.46*i-side*slip*(0.82-0.54*mud)
			lump.scale = Vector3(1.15,1.22,0.68+0.19*mud+0.31*scoop_load)*(0.38+0.62*gather)*(1.0-0.34*slip)
		if loaded_soil and not sifted and tip>0.18:
			sifted = true
			var spill = scoop.global_transform*Vector3(side*0.092,0.49,0.055)
			soil_sifted.emit(spill,global_basis.orthonormalized()*Vector3(side*0.86,-0.43,-0.68),soil_color,mud)
		var fill = smoothstep(0.0,0.24,t)
		scoop.scale = Vector3(0.86+0.14*fill,1.0,0.25+0.75*fill)
	if mud>0 and not reduced and windup==0 and t>release_phase:
		var u = smoothstep(release_phase,1.0,t)
		var flick = sin(TAU*u)*sin(PI*u)*mud
		grip.rotation.z += side*0.22*flick
		grip.position.y += 0.043*flick
	if loaded_soil and t>=release_phase:
		loaded_soil = false
		var release = grip.global_transform*Vector3(side*0.09,0.46,0.065)
		soil_released.emit(release,global_basis.orthonormalized()*Vector3(side*1.36,0.19,-1.04),soil_color)

func bore(dt,swing,hit,strength):
	# Keep pressure between cuts. The motor coasts down independently of the hands.
	var solar = kind==3
	var active = drilling or windup>0 or swing>0
	if dt>0:
		var target = 1.0 if drilling else hit/strength
		feed = move_toward(feed,target,dt*cycle_scale*(8.0 if target>feed else 5.5))
		spin = move_toward(spin,1.0 if active and not reduced else 0.0,dt*(10.0 if active else 4.0))
	var push = feed*strength if dt>0 else hit
	var phase = 1.0-swing
	var kick = 0.0 if reduced or drilling else sin(PI*smoothstep(0.0,0.81,phase))*resistance
	grip.position += Vector3(0.04,0.055,-0.066)
	grip.rotation = Vector3(-0.17,0.63,0)
	if solar:
		# Longer, smooth thrust with a torque roll and counter-rotating heat fins.
		grip.position += Vector3(-0.031,0.217,-0.185)*push
		grip.position.z += 0.051*kick
		grip.rotation += Vector3(0.12,0.003,0.23)*push
		if not reduced: fins.rotate_y(-dt*spin*3.6)
	else:
		# Short axial hammer strokes against the stone.
		var hammer = sin(phase*TAU*3)*kick
		grip.position += Vector3(-0.041,0.23,-0.123)*push
		# Percussion travels down the drill axis instead of sideways across the face.
		grip.position += Basis.from_euler(Vector3(-0.042,0.717,-0.07)).z*(0.046*kick+0.014*hammer)
		grip.rotation += Vector3(0.128*push+0.028*kick,0.087*push,-0.07*push+0.043*hammer)
	if not reduced:
		var torque = spin*(1.0-feed)*0.075
		grip.rotation.z += torque if solar else -torque
		# Keep the rotating point on the reticle. Motor torque twists the
		# handles about that point instead of swinging the whole tool back.
		grip.rotation.x += (0.30 if solar else 0.36)*feed
		var hammer_load = pressure*(0.44 if solar else 1.0)
		var ripple = sin(percussion)+0.28*sin(2.0*percussion)
		# Short axial punch, followed by a softer recoil under high load.
		var impact = pow(maxf(0.0,cos(percussion)),6.0)
		ripple -= (impact-0.15625)*smoothstep(0.36,1.28,pressure)*0.72
		# Roll against motor torque about the bit before pinning its tip.
		grip.rotation.z += (0.050 if solar else -0.052)*drill_brace
		grip.rotation.z += 0.021*hammer_load*ripple
		grip.rotation.x += 0.009*hammer_load*cos(percussion)
		# Brace under load, then let the hands follow the bit through the rock.
		var travel = 0.075*penetration+0.14*surge
		grip.rotation.z += (-0.035 if solar else 0.062)*surge
		grip.rotation.x -= 0.042*surge
		var depth = -1.35-travel-0.026*pressure+0.009*hammer_load*ripple
		grip.position = grip.position.lerp(Vector3(0,0,depth)-grip.basis*BIT_TIP,smoothstep(0.05,1.0,feed))
		bit.rotate_y(dt*spin*sqrt(cycle_scale)*(53 if solar else 39)*(1.0-0.14*pressure))

func shaft_palm(offset,side):
	# Rotate only around the shaft. Turning the palm also moves the wrist,
	# so refine the elbow from a neutral pose each frame, without time lag.
	var mirror = Basis.IDENTITY if side==1 else Basis.FLIP_X
	# The spade ends in a transverse T bar. Its rear glove closes
	# around the crossbar, while the guide glove stays on the stem.
	var socket = Basis(Vector3.BACK,-PI/2) if kind==0 and side==1 else Basis.IDENTITY
	var palm = socket*mirror
	var inverse = (grip.basis*socket).transposed()
	var center = grip.transform*offset
	for i in 3:
		var wrist = center+grip.basis*(palm*WRIST)
		var local = inverse*(elbow_for(wrist,side)-wrist)
		palm = socket*Basis(Vector3.UP,atan2(local.x,local.z))*mirror
	return palm

func solve_arm(hand,strap,material,arm,side):
	# Solve in tool space, including the reflected left palm, so the fingers
	# never drift away from the handle as the wrist and elbow turn.
	var elbow = elbow_for(hand*WRIST,side)
	bind_elbow(hand,strap,material,arm,elbow)
	# Independent folds on the two instances of the same canvas material.
	var cloth = Vector3.ZERO
	if not reduced:
		var inside = arm.basis.orthonormalized().inverse()*(shoulder_for(side)-elbow).normalized()
		var load_side = shoulder_load.x if side==1 else shoulder_load.y
		cloth = Vector3(inside.x,inside.z,clampf(load_side+0.21*squeeze,0,1))
	arm.get_child(0).set_instance_shader_parameter("fold",cloth)

func bind_elbow(hand,strap,material,arm,elbow):
	var forearm = hand.affine_inverse()*elbow-WRIST
	var bend = Basis(Quaternion(Vector3.BACK,forearm.normalized()))
	strap.basis = bend * Basis(Vector3.RIGHT,PI/2)
	material.set_shader_parameter("bend",bend)
	var wrist = hand * (strap.transform * (Vector3.UP*0.067))
	arm.position = (wrist+elbow)*0.5
	arm.basis = Basis(Quaternion(Vector3.UP,(wrist-elbow).normalized()))
	arm.scale.y = wrist.distance_to(elbow)
