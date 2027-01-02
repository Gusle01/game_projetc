extends Node3D

# The surface index drives both the sound and the shape of the ejecta.
const SURFACES = ["soil","rock","crystal","gravel","roots","basalt","water","ruins"]
const SPEED = [2.4,3.2,3.5,2.9,2.5,3.3,2.8,3.1]
# Relative chip size, bounce and retention of speed along the surface.
# Use the same layer indices as SURFACES. Soil uses its moisture model.
const BREAKAGE = [
	Vector3.ONE, Vector3(1.0,1.0,0.66), Vector3(0.72,1.17,0.78),
	Vector3(0.66,0.64,0.43), Vector3(0.82,0.55,0.48), Vector3(1.21,0.82,0.55),
	Vector3(0.86,0.91,0.75), Vector3(1.04,0.78,0.59)]
const SHAPE = [Vector3(1,0.8,1),Vector3(1,0.45,1.3),Vector3(0.55,1.7,0.5),
	Vector3(0.7,0.7,0.9),Vector3(0.45,1.6,0.6),Vector3(1,0.65,1.3),
	Vector3(0.65,1.2,0.7),Vector3(1.4,0.42,0.9)]
static var meshes = {}
static var taper: Curve

static func surface(y):
	if y > -5: return 0
	if y >= -19: return 1
	if y >= -48: return 2
	if y >= -99: return 3
	if y >= -149: return 4
	if y >= -200: return 1
	if y >= -250: return 2
	if y >= -300: return 5
	if y >= -369: return 6
	if y >= -439: return 5
	return 7

static func shard(layer,variant=0):
	var key = layer+variant*SURFACES.size()
	if meshes.has(key): return meshes[key]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rim = [Vector3(-0.41,0,0.23),Vector3(0.18,-0.12,0.51),Vector3(0.51,0.14,0.15),
		Vector3(0.26,-0.06,-0.46),Vector3(-0.48,0.09,-0.26)]
	# Four fixed fracture profiles, shared by all bursts. Avoid consuming
	# gameplay random numbers just to vary the outline of a rock.
	if variant:
		for i in rim.size():
			var phase = float(i*5+variant*7)
			rim[i] *= Vector3(1.0+0.29*sin(phase),1.0+0.37*cos(phase),1.0+0.25*cos(phase*1.6))
	for j in rim.size():
		var a = rim[j]
		var b = rim[(j+1)%rim.size()]
		for face in [[b,a,Vector3(0.16,0.43,0)],[a,b,Vector3(-0.19,-0.37,0.1)]]:
			if layer==0:
				# Round off the soil while keeping the angular fracture faces on rock.
				var ab = (face[0]+face[1]).normalized()*0.46
				var bc = (face[1]+face[2]).normalized()*0.44
				var ca = (face[2]+face[0]).normalized()*0.44
				face = [face[0],ab,ca,ab,face[1],bc,ca,bc,face[2],ab,bc,ca]
			# Pale fresh cleavage contrasts with the weathered outer crust.
			var fresh = face[0]==b
			for v in face:
				var value = 1.0
				if layer!=0:
					value = (0.88 if fresh else 0.57)+0.11*sin(v.dot(Vector3(11,7,17))+variant)
				st.set_color(Color(value,value,value))
				st.add_vertex(v*SHAPE[layer]*0.13)
	st.generate_normals()
	var mesh = st.commit()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.88
	mesh.surface_set_material(0,mat)
	meshes[key] = mesh
	if not taper:
		taper = Curve.new()
		taper.add_point(Vector2(0,1))
		taper.add_point(Vector2(0.54,0.9))
		taper.add_point(Vector2(1,0))
	return mesh

func burst(hit,normal,layer,tint,tool,ore,reduced,partial=false,incoming=Vector3.ZERO):
	if DisplayServer.get_name()=="headless": return
	var fast = tool>=2
	var count = 4 if reduced else (15 if fast else 11)
	var origin = hit+normal*(0.11 if partial else 0.21)
	# Glancing blows sweep debris along the wall while dust rises.
	var tangent = incoming.slide(normal)
	var eject = (normal+tangent*0.9).normalized()
	var drift = (normal*0.67+tangent*1.1+Vector3.UP*0.32).normalized()
	if tool==0:
		# Only loosen a little dust here. The soil leaves the blade on release.
		if not reduced: plume(origin,drift,tint,true,true,get_parent().tool.mud)
		return
	if not partial and not reduced and layer in [1,2,5,7]:
		loosen(hit+normal*0.65)
	if partial:
		spray(origin,eject,layer,tint.lightened(0.12),2 if reduced else 6,SPEED[layer]*0.69,fast,false,true)
		if not reduced:
			plume(origin,drift,tint,false,true)
			scatter(origin,eject,layer,tint.lightened(0.08),Vector3.ZERO,false,0.0,true)
		return
	spray(origin,eject,layer,tint.lightened(0.16),count,SPEED[layer],fast,false)
	if reduced: return
	scatter(origin,eject,layer,tint)
	plume(origin,drift,tint,layer in [0,3,4])
	if ore>=0:
		var hue = Color(preload("res://catalog.gd").COLORS[ore])
		reflect_at(origin,hue)
		spray(origin,eject,2,hue,9,4.7,fast,true)
	elif layer in [2,5,6] or tool==3:
		var accent = "ffbb59" if layer==5 or tool==3 else "91edff"
		spray(origin,eject,2,Color(accent),5,3.6,fast,true)

func spray(origin,normal,layer,tint,count,speed,fast,bright,partial=false):
	var p = CPUParticles3D.new()
	p.mesh = shard(layer)
	if bright:
		var glow = StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo = true
		p.material_override = glow
	p.color = tint
	if layer==0 and partial and not bright:
		p.color = tint.darkened(0.46)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.amount = count
	p.one_shot = true
	p.lifetime = 0.32 if bright else 0.46
	p.explosiveness = 1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.07 if partial else (0.24 if bright else 0.39)
	p.direction = normal
	p.spread = 39 if partial else (74 if fast else 58)
	p.gravity = Vector3.DOWN*16.0
	p.initial_velocity_min = speed*0.52
	p.initial_velocity_max = speed
	p.particle_flag_rotate_y = true
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -520
	p.angular_velocity_max = 520
	p.scale_amount_min = 0.26 if bright else 0.48
	p.scale_amount_max = 0.59 if bright or partial else (0.97 if fast else 1.32)
	if layer==0 and partial:
		p.scale_amount_min = 0.055
		p.scale_amount_max = 0.19
	p.scale_amount_curve = taper
	p.position = origin
	p.finished.connect(p.queue_free)
	add_child(p)
	p.restart()

# Exposed rock determines the contact, even before a partial strike
# releases an item. Depth remains the fallback for bare strata.
static func material_layer(kind,fallback):
	match kind:
		2,4,5,13,25,34,35,37,38,41,44,46,53: return 2
		36,43,52: return 5
		0,9,10,11,33,45,50,51: return 1
		8: return 3
	return fallback

# Relative tool load for the host and mineral together, not a Mohs rating.
static func mineral_load(kind):
	match kind:
		8: return 0.76
		0,10: return 0.88
		9,50: return 0.97
		2,5,34,46: return 1.06
		4,11,43,51: return 1.10
		13,52: return 1.15
		53: return 1.20
	return 1.0

static func hardness(layer,has_ore):
	return 1.15 if has_ore else [0.46,1.0,0.86,0.77,0.62,1.12,0.54,1.05][layer]

# One brief reflected light per strike, shared across even the fastest drills.
var bounce: OmniLight3D
var remaining = 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(false)
	set_physics_process(false)

func reflect_at(origin,tint):
	if not bounce:
		bounce = OmniLight3D.new()
		bounce.omni_range = 2.25
		add_child(bounce)
	bounce.position = origin
	bounce.light_color = tint.lightened(0.38)
	bounce.show()
	remaining = 0.14
	set_process(true)
	_process(0.0)

# Larger chips trace against the same rock faces as the player. Reuse a bounded set even
# during continuous drilling. These never participate in pickup queries.
var chips = []
var cursor = 0
# Resting stones have no collision layer, pickup or inventory value.
const RUBBLE_LIMIT = [0,18,36]
var rubble = []
var loose_floor = false

func check_floor(_cells):
	if rubble.is_empty(): return
	loose_floor = true
	set_physics_process(true)

func trim_rubble(limit):
	while rubble.size()>limit: rubble.pop_front().queue_free()

# Project the actual rotated vertices onto the support plane once at rest.
# The ray radius used in flight is too large for slate and too small for crystals.
static func seat_stone(stone,point,normal):
	var transform = stone.global_transform
	var lowest = INF
	for vertex in stone.mesh.get_faces():
		lowest = minf(lowest,normal.dot(transform.basis*vertex))
	stone.global_position = point+normal*(0.001-lowest)

func settle(chip,contact=null):
	var g = get_parent()
	var limit = RUBBLE_LIMIT[g.graphics.quality]
	if limit==0 or g.tool.reduced: return
	trim_rubble(limit-1)
	var stone = MeshInstance3D.new()
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stone.mesh = chip.node.mesh
	stone.set_meta("layer",chip.layer)
	stone.material_override = chip.node.material_override.duplicate()
	add_child(stone)
	stone.transform = chip.node.transform
	stone.scale = Vector3.ONE*chip.size
	if contact: seat_stone(stone,contact.position,contact.normal)
	rubble.append(stone)
	chip.node.hide()
	chip.life = 0.0

func resettle(space):
	loose_floor = false
	ray.collision_mask = 1
	for stone in rubble.duplicate():
		ray.from = stone.global_position+Vector3.UP*0.08
		ray.to = stone.global_position+Vector3.DOWN*0.18
		var floor_hit = space.intersect_ray(ray)
		if floor_hit and floor_hit.normal.y>0.65:
			seat_stone(stone,floor_hit.position,floor_hit.normal)
			continue
		# Reuse the bounded physical pool when a support is excavated.
		for chip in chips:
			if chip.life>0: continue
			chip.node.mesh = stone.mesh
			chip.node.material_override = stone.material_override
			chip.node.transform = stone.transform
			chip.node.show()
			chip.size = stone.scale.x
			chip.earth = false
			chip.layer = stone.get_meta("layer")
			chip.dusted = false
			chip.thrown = false
			chip.velocity = Vector3.ZERO
			chip.resting = false
			chip.spin = 1.0
			chip.life = 2.4
			chip.fade = 0.38
			set_process(true)
			break
		rubble.erase(stone)
		stone.queue_free()

var ray = PhysicsRayQueryParameters3D.new()
var last_revision = -1

var skip_delay = 0.0
var dust_delay = 0.0
# One reusable wedge of earth. The edge stays under the blade while the
# back rises. Only a confirmed cut hands the load to the shovel and cart.
var clod: MeshInstance3D

func lift_soil(point,normal,across,pressure,pry):
	if not clod:
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng = RandomNumberGenerator.new()
		rng.seed = 8412
		# Duplicate the two tear lines with buried skirts. The vertex shader
		# moves the strips apart without rebuilding geometry on each frame.
		var grid = PackedVector3Array()
		for row in 9:
			for col in 11:
				var x = (col-5)*0.2
				var z = (row-4)*0.25
				var rim = x*x+z*z
				var h = (1.0-smoothstep(0.09,1.12,rim))*(0.094+0.035*z)
				h += rng.randf_range(-0.023,0.023)-0.034*rim
				if col in [3,7]: h -= 0.028
				grid.append(Vector3(0.265*x+rng.randf_range(-0.011,0.011),h,-0.105+0.225*z))
		var start = 0
		for strip in 3:
			var lo = [0,3,7][strip]
			var hi = [3,7,10][strip]
			var stride = hi-lo+3
			for row in 9:
				for col in range(lo-1,hi+2):
					var v = grid[row*11+clampi(col,lo,hi)]
					if col<lo or col>hi: v.y = -0.12
					st.set_uv(Vector2(strip*0.5,0))
					st.set_color(Color(0.51,0.32,0.19,0))
					st.add_vertex(v)
					if col>lo-1 and row>0:
						var i = start+row*stride+col-lo+1
						for id in [i-stride-1,i-stride,i,i-stride-1,i,i-1]: st.add_index(id)
			start += 9*stride
		st.generate_normals()
		clod = MeshInstance3D.new()
		clod.mesh = st.commit()
		clod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clod.material_override = get_parent().terrain.mat
		add_child(clod)
	var back = across.cross(normal)
	var frame = Basis(across,normal,back)
	var rise = pressure*(0.29+0.95*pry)
	clod.global_transform = Transform3D(frame*Basis.from_scale(Vector3(1,maxf(0.02,rise),1)),point-normal*0.007)
	clod.visible = pressure>0.12

var drill_dust: CPUParticles3D
var swarf: CPUParticles3D
var swarf_layer = -1
var tailings: CPUParticles3D

# Gravity projected onto the face locates the lower lip. A horizontal
# floor has no downhill tangent, so leave the grit at the bore mouth.
static func powder_origin(at,normal,depth):
	var downhill = Vector3.DOWN.slide(normal)
	var radius = lerpf(0.035,0.15,smoothstep(0.0,0.47,depth))
	return at+normal*0.036+downhill.normalized()*radius*smoothstep(0.0,0.28,downhill.length())

func spill_powder(at,normal,depth,bite,quality):
	if not tailings:
		tailings = CPUParticles3D.new()
		tailings.emitting = false
		tailings.local_coords = false
		tailings.lifetime = 0.46
		tailings.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		tailings.emission_sphere_radius = 0.024
		tailings.gravity = Vector3.DOWN*9.81
		tailings.spread = 24
		tailings.scale_amount_curve = taper
		tailings.scale_amount_min = 0.009
		tailings.scale_amount_max = 0.024
		tailings.initial_velocity_min = 0.12
		tailings.initial_velocity_max = 0.43
		tailings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tailings)
	var budget = 42 if quality==2 else 18
	if tailings.amount!=budget: tailings.amount = budget
	tailings.mesh = swarf.mesh
	tailings.color = swarf.color.lightened(0.21)
	tailings.position = powder_origin(at,normal,depth)
	tailings.direction = (normal*0.35+Vector3.DOWN.slide(normal)).normalized()
	tailings.emitting = bite>0.08 and normal.y<0.96


func stop_cutting():
	if tailings: tailings.emitting = false
	if drill_dust and drill_dust.emitting: drill_dust.emitting = false
	if swarf and swarf.emitting: swarf.emitting = false

func cutting(at,normal,layer,quality,depth=0.0,load_factor=1.0,phase=0.0):
	if quality==0 or DisplayServer.get_name()=="headless":
		stop_cutting()
		return
	if not swarf:
		swarf = CPUParticles3D.new()
		swarf.emitting = false
		swarf.local_coords = false
		swarf.lifetime = 0.34
		swarf.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		swarf.emission_sphere_radius = 0.042
		swarf.spread = 78
		swarf.gravity = Vector3.DOWN*9.81
		swarf.initial_velocity_min = 0.58
		swarf.initial_velocity_max = 2.0
		swarf.angular_velocity_max = 720
		swarf.scale_amount_min = 0.08
		swarf.scale_amount_max = 0.29
		swarf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(swarf)
	var budget = 20 if quality==2 else 10
	if swarf.amount!=budget: swarf.amount = budget
	if layer!=swarf_layer:
		swarf_layer = layer
		swarf.mesh = shard(layer)
		swarf.scale_amount_curve = taper
		swarf.color = Color("c39663" if layer==0 else ("a9ddff" if layer==2 else "c4b9a5"))
	# Chips give way to finer dust as the flights carry powder out of the bore.
	var compression = smoothstep(0.15,1.42,load_factor)
	var pulse = pow(maxf(0.0,cos(phase)),6.0)*compression
	var bite = smoothstep(0.12,0.94,depth)*clampf(load_factor,0.0,1.0)
	# Modulate velocity, not particle count (resizing restarts an emitter).
	swarf.spread = 74.0-24.0*compression+9.0*pulse
	spill_powder(at,normal,depth,bite,quality)
	swarf.scale_amount_max = lerpf(0.29,0.15,bite)
	swarf.initial_velocity_max = lerpf(1.45,2.6,bite)+0.72*pulse
	if not drill_dust:
		prepare_mist()
		drill_dust = CPUParticles3D.new()
		drill_dust.mesh = mist_mesh
		drill_dust.local_coords = false
		drill_dust.lifetime = 0.54
		drill_dust.spread = 56
		drill_dust.gravity = Vector3.DOWN*1.25
		drill_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drill_dust.color_ramp = Gradient.new()
		drill_dust.color_ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		add_child(drill_dust)
	var count = 8 if quality==2 else 4
	if drill_dust.amount!=count: drill_dust.amount = count
	drill_dust.position = at+normal*0.085
	drill_dust.direction = normal
	drill_dust.initial_velocity_min = 0.24
	drill_dust.initial_velocity_max = 0.54+0.82*bite+0.44*pulse
	drill_dust.scale_amount_min = 0.19
	drill_dust.scale_amount_max = 0.29+0.49*bite
	drill_dust.color = Color(swarf.color,0.08+bite*(0.28+0.14*compression+0.08*pulse))
	drill_dust.emitting = bite>0.04
	swarf.position = at+normal*0.048
	swarf.direction = normal
	swarf.emitting = load_factor>0.08

func sift(origin,velocity,tint,mud):
	if mud>=0.88 or DisplayServer.get_name()=="headless": return
	spray(to_local(origin),velocity.normalized(),0,tint,roundi(7-6*mud),velocity.length(),false,false,true)

func dump_soil(origin,velocity,tint,loaded=false,mud=0.0,catch_time=0.0):
	# Reuse the capped physics pool. This material cannot be picked up.
	scatter(to_local(origin),Vector3.UP,0,tint,velocity,loaded,mud,false,catch_time)

func reserve_chip():
	if cursor==chips.size():
		var node = MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = StandardMaterial3D.new()
		add_child(node)
		chips.append({"node":node,"life":0.0})
	var chip = chips[cursor]
	cursor = (cursor+1)%16
	return chip

# At most one delayed release. A subsequent drill pulse cannot postpone it.
var grit_delay = 0.0
var grit_origin = Vector3.ZERO
var grit_cooldown = 0.0

func loosen(origin):
	var g = get_parent()
	if origin.y> -6.0 or g.tool.reduced or g.graphics.quality==0 or grit_delay>0 or grit_cooldown>0: return
	grit_origin = origin
	grit_delay = 0.23
	set_physics_process(true)

func shed_grit(space):
	var g = get_parent()
	if g.tool.reduced or g.graphics.quality==0 or g.camera.global_position.distance_squared_to(grit_origin)>36: return 0
	# Probe only at release, once the excavation has updated the collider.
	ray.collision_mask = 1
	ray.from = grit_origin
	ray.to = grit_origin+Vector3.UP*3.65
	var roof = space.intersect_ray(ray)
	if not roof or roof.collider!=g.terrain or roof.normal.y> -0.54: return 0
	var source = roof.position+roof.normal*0.064
	if source.distance_squared_to(g.camera.global_position)<0.36: return 0
	var count = 2 if g.graphics.quality==2 else 1
	for i in count:
		var chip = reserve_chip()
		chip.node.mesh = shard(1,1+i)
		chip.node.global_position = source
		chip.layer = 1
		chip.earth = false
		chip.thrown = false
		chip.dusted = true
		chip.resting = false
		chip.mud = 0.0
		chip.life = 1.8
		chip.fade = 0.32
		chip.size = 0.46-0.15*i
		chip.node.scale = Vector3.ONE*chip.size
		chip.velocity = Vector3(0.19-0.41*i,-0.24-0.46*i,0.12)
		chip.axis = Vector3(0.28,1,0.61).normalized()
		chip.spin = 7.3-13.6*i
		var mat = chip.node.material_override
		mat.vertex_color_use_as_albedo = true
		mat.albedo_texture = preload("res://nature/rock_face.res")
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE*3.2
		mat.roughness = 0.86
		mat.metallic = 0.0
		mat.albedo_color = g.terrain.strata(source.y,roof.normal.y).lightened(0.37)
		chip.node.show()
	set_process(true)
	return count

func scatter(origin,normal,layer,tint,throw_velocity=Vector3.ZERO,loaded=false,mud=0.0,partial=false,catch_time=0.0):
	for i in 4:
		var chip = reserve_chip()
		chip.node.mesh = shard(layer,i if layer!=0 else 0)
		chip.thrown = loaded
		chip.mud = mud
		chip.earth = layer==0
		chip.layer = layer
		chip.dusted = false
		if chip.earth and loaded:
			chip.node.mesh = preload("res://spoil.gd").clod(i)
		chip.node.material_override.vertex_color_use_as_albedo = true
		chip.node.material_override.roughness = 0.98-0.56*mud if chip.earth else (0.30 if layer==2 else 0.78)
		chip.node.material_override.metallic = 0.14 if layer==2 else 0.0
		chip.node.material_override.albedo_texture = preload("res://nature/gravelly_sand.res") if chip.earth else preload("res://nature/rock_face.res")
		chip.node.material_override.uv1_triplanar = true
		chip.node.material_override.uv1_scale = Vector3.ONE*3.2
		chip.node.material_override.albedo_color = tint.lightened(randf_range(0.22,0.45))
		chip.node.position = origin
		chip.size = randf_range(0.16,0.32) if throw_velocity!=Vector3.ZERO else randf_range(0.74,1.42)
		if not chip.earth:
			chip.size = [1.65,1.12,0.79,0.52][i]*randf_range(0.91,1.09)*BREAKAGE[layer].x
		if loaded:
			chip.size = 0.65+0.37*mud if i==0 else randf_range(0.29,0.51)*(1.0-0.34*mud)
		chip.node.scale = Vector3.ONE*chip.size
		chip.node.show()
		if throw_velocity!=Vector3.ZERO:
			chip.velocity = throw_velocity+(1.0-0.72*mud)*Vector3(randf_range(-0.44,0.44),randf_range(-0.28,0.28),randf_range(-0.4,0.4))
		else:
			chip.velocity = (normal+Vector3(randf_range(-0.8,0.8),randf_range(-0.6,1.0),randf_range(-0.8,0.8))).normalized()*randf_range(1.5,3.4)
		if partial:
			chip.size *= 0.42+0.33*get_parent().strike.progress
			chip.node.scale = Vector3.ONE*chip.size
			chip.velocity *= 0.72
		if loaded and i==0: chip.velocity = throw_velocity
		chip.spin = randf_range(-14,14)*(1.0-0.57*mud)
		if not chip.earth:
			var mobility = 1.0/sqrt(chip.size)
			# Split the pieces to either side of the impact, with a narrower
			# spray for dense blocks and a wider fan for brittle minerals.
			var across = normal.cross(Vector3.UP)
			if across.length_squared()<0.01: across = normal.cross(Vector3.RIGHT)
			chip.velocity += across.normalized()*[-0.46,0.46,-0.95,0.95][i]/BREAKAGE[layer].x
			chip.velocity *= mobility
			chip.spin *= mobility
		chip.axis = Vector3(randf_range(-1,1),1,randf_range(-1,1)).normalized()
		chip.resting = false
		chip.life = catch_time+0.05 if catch_time>0 else 1.55
		chip.fade = 0.09 if catch_time>0 else 0.38
	set_physics_process(true)
	set_process(true)

func _process(dt):
	remaining = maxf(0.0,remaining-dt)
	if bounce:
		bounce.light_energy = 0.62*pow(remaining/0.14,2)
		bounce.visible = remaining>0
	var active = remaining>0 or grit_delay>0
	for chip in chips:
		if chip.life<=0: continue
		chip.life -= dt
		var node = chip.node
		if chip.life<=0:
			node.hide()
			continue
		active = true
		node.scale = Vector3.ONE*chip.size*smoothstep(0.0,chip.fade,chip.life)
	set_process(active)
	if not active and not loose_floor and grit_cooldown<=0: set_physics_process(false)

func _physics_process(dt):
	dust_delay = maxf(0,dust_delay-dt)
	skip_delay = maxf(0,skip_delay-dt)
	var terrain = get_parent().terrain
	var moved = terrain.revision!=last_revision
	last_revision = terrain.revision
	var space = get_world_3d().direct_space_state
	grit_cooldown = maxf(0.0,grit_cooldown-dt)
	if grit_delay>0:
		grit_delay = maxf(0,grit_delay-dt)
		if grit_delay==0:
			shed_grit(space)
			grit_cooldown = 0.55
	if loose_floor: resettle(space)
	if not is_processing() and grit_cooldown<=0 and grit_delay<=0: set_physics_process(false)
	for chip in chips:
		if chip.life<=0 or (chip.resting and not moved): continue
		chip.resting = false
		var node = chip.node
		var radius = 0.038*chip.size
		var step = chip.velocity*dt+Vector3.DOWN*4.905*dt*dt
		chip.velocity.y -= 9.81*dt
		ray.collision_mask = (1|16) if chip.thrown else 1
		ray.from = node.global_position
		ray.to = ray.from+step+step.normalized()*radius
		var contact = space.intersect_ray(ray)
		if contact:
			var n = contact.normal
			node.global_position = contact.position+n*(radius+0.001)
			var tangent = chip.velocity.slide(n)
			if not chip.earth and skip_delay<=0 and -chip.velocity.dot(n)>2.2:
				var audio = get_parent().sound
				audio.play_at(contact.position,audio.clips.stone_skip,1.35-0.29*chip.size,-23.0+3.0*minf(chip.size,1.5))
				skip_delay = 0.13
			# Loose dirt sticks on first contact. Stone skips and rolls, with
			# smaller chips losing less energy to deformation.
			var restitution = 0.055*(1.0-chip.mud) if chip.earth else clampf(0.54-chip.size*0.17,0.24,0.44)
			var friction = 0.23-0.19*chip.mud if chip.earth else BREAKAGE[chip.layer].z
			if not chip.earth:
				restitution *= BREAKAGE[chip.layer].y
				var impact = -chip.velocity.dot(n)*chip.size
				if not chip.dusted and impact>1.85:
					chip.dusted = true
					var g = get_parent()
					if dust_delay<=0 and not g.tool.reduced and g.graphics.quality>0 and DisplayServer.get_name()!="headless":
						dust_delay = 0.18
						var drift = (n+tangent.limit_length(2.0)*0.42).normalized()
						plume(node.position,drift,node.material_override.albedo_color,false,true,0.0,true)
			chip.velocity = tangent*friction-n*minf(0,chip.velocity.dot(n))*restitution
			# Transfer glancing momentum to rotation on the contact plane.
			if tangent.length_squared()>0.09:
				chip.axis = n.cross(tangent).normalized()
				chip.spin = minf(19.0,tangent.length()/radius)*friction
			else:
				chip.spin *= 0.36
			chip.resting = n.y>0.65 and chip.velocity.length_squared()<0.12
		else:
			node.global_position += step
		node.rotate(chip.axis,chip.spin*dt)
		if chip.resting and not chip.earth: settle(chip,contact)
	collide_stones()

# The pool holds at most 16 pieces. Skip soil, which follows the haulage
# trajectory, and separating pairs (including newly emitted siblings).
func collide_stones():
	for i in chips.size():
		var a = chips[i]
		if a.life<=0 or a.earth: continue
		for j in i:
			var b = chips[j]
			if b.life<=0 or b.earth or (a.resting and b.resting): continue
			var delta = a.node.position-b.node.position
			var span = 0.038*(a.size+b.size)
			var d2 = delta.length_squared()
			if d2>=span*span or d2<0.000001: continue
			var n = delta/sqrt(d2)
			var approach = (b.velocity-a.velocity).dot(n)
			if approach<=0.02: continue
			# Equal density. Share the impulse in inverse proportion to volume.
			var ma = a.size*a.size*a.size
			var mb = b.size*b.size*b.size
			var impulse = n*(1.34*approach/(ma+mb))
			a.velocity += impulse*mb
			b.velocity -= impulse*ma
			a.resting = false
			b.resting = false

static var mist_mesh: QuadMesh

func prepare_mist():
	if not mist_mesh:
		mist_mesh = QuadMesh.new()
		mist_mesh.size = Vector2.ONE*0.88
		var image = Image.create(96,96,false,Image.FORMAT_RGBA8)
		var noise = FastNoiseLite.new()
		noise.frequency = 0.069
		for y in 96:
			for x in 96:
				var r = Vector2(x-48,y-48).length()/48.0
				var density = (1.0-smoothstep(0.04,1.0,r))*(0.69+noise.get_noise_2d(x,y))
				image.set_pixel(x,y,Color(1,1,1,clampf(density,0,1)))
		image.generate_mipmaps()
		var texture = ImageTexture.create_from_image(image)
		var mat = StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		mat.roughness = 1.0
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 0.42
		mat.distance_fade_max_distance = 1.15
		mist_mesh.material = mat

func plume(origin,normal,tint,soft,partial=false,mud=0.0,secondary=false):
	prepare_mist()
	var p = CPUParticles3D.new()
	p.mesh = mist_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.amount = 3 if partial else (10 if soft else 6)
	var fine = not soft and not partial and get_parent().graphics.quality>0
	p.lifetime = 1.72 if fine else (0.44 if partial else (1.18 if soft else 0.87))
	p.explosiveness = 0.94
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1 if partial else 0.38
	p.direction = (normal+Vector3.UP*0.45).normalized() if fine else normal
	p.spread = 42 if partial else 64
	p.gravity = Vector3.DOWN*(1.24 if fine else 0.49)
	p.damping_min = 0.4 if fine else 1.2
	p.damping_max = 0.85 if fine else 2.3
	p.angle_max = 360
	p.angular_velocity_min = -42
	p.angular_velocity_max = 42
	p.initial_velocity_min = 0.74
	p.initial_velocity_max = 1.94
	p.color = Color(tint.lightened(0.28),0.52*(1.0-0.86*mud) if soft else 0.42)
	p.color_ramp = Gradient.new()
	p.color_ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0,0.4))
	if fine:
		p.color_ramp.add_point(0.34,Color(1,1,1,0.58))
		p.scale_amount_curve.add_point(Vector2(0.42,1.35))
	p.scale_amount_curve.add_point(Vector2(1,2.24 if fine else (0.83 if partial else 1.86)))
	if secondary:
		p.amount = 3
		p.lifetime = 0.38
		p.emission_sphere_radius = 0.035
		p.initial_velocity_min = 0.26
		p.initial_velocity_max = 0.72
		p.scale_amount_min = 0.32
		p.scale_amount_max = 0.55
		p.gravity = Vector3.DOWN*1.6
	p.position = origin
	p.finished.connect(p.queue_free)
	add_child(p)
	p.restart()
