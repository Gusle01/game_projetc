extends Node3D

const Assay = preload("res://assay.gd")
const Quality = preload("res://ore_quality.gd")
const DroppedItem = preload("res://dropped_item.gd")
const Catalog = preload("res://catalog.gd")
const COLORS = Catalog.COLORS
var veins = preload("res://veins.gd").new()
var quality
var ores := {}
var visible_ores := {}
var clusters = {}

# Both halves of a seam meet at the same irregular point on the shared edge.
# The offset is keyed by the edge, independent of excavation order.
func junction(cell,other,side):
	var a = exposed_position(cell+side,cell)
	var b = exposed_position(other+side,other)
	var cross_axis = Vector3(side).cross(Vector3(other-cell)).abs()
	var offset = posmod(hash([world_seed,cell+other,side]),201)*0.001-0.1
	return (a+b)*0.5+cross_axis*offset

func append_face(tips,cell,side,exposure):
	var n = Vector3(side)
	var center = exposed_position(cell+side,cell)
	var exits = []
	for direction in veins.DIRECTIONS:
		if direction.abs()==side.abs(): continue
		var other = cell+direction
		if veins.members.get(other,-1)!=ores[cell] or ores.get(other,-1)!=ores[cell]: continue
		if not terrain.protected_cells.has(other): exits.append(direction)
	# Short tapered inclusions for a vein ending or diving into the wall.
	if exits.is_empty():
		var axis = Vector3i.RIGHT if side.x==0 else Vector3i.BACK
		exits = [axis,-axis]
		for direction in exits:
			append_arm(tips,cell,side,center,center+Vector3(direction)*0.32,exposure)
		return
	for direction in exits:
		var other = cell+direction
		var end = center+Vector3(direction)*0.46-n*0.085
		# A mined neighbor leaves the broken root on this side of the seam.
		if not terrain.solid(other): end = center+Vector3(direction)*0.29-n*0.036
		elif not terrain.solid(other+side): end = junction(cell,other,side)
		append_arm(tips,cell,side,center,end,exposure)

func append_arm(tips,cell,side,center,end,exposure):
	var normal = Vector3(side)
	var axis = (end-center).slide(normal).normalized()
	var across = normal.cross(axis)
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([world_seed,cell,side,Vector3i(axis.round())])
	var bend = rng.randf_range(-0.115,0.115)
	for j in range(1,6):
		var u = (j-0.5)*0.2
		var at = center.lerp(end,u)+across*(sin(PI*u)*bend+rng.randf_range(-0.023,0.023))
		at -= normal*(1.0-exposure)*(0.042+0.052*u)
		var tilt = (normal+axis*rng.randf_range(-0.6,0.6)+across*0.21).normalized()
		var size = rng.randf_range(0.31,0.52)*(1.0-0.32*u)
		var basis = Basis(Quaternion(Vector3.UP,tilt)).rotated(tilt,rng.randf_range(0,TAU))
		tips.append(Transform3D(basis*Basis.from_scale(Vector3(size,size*1.24,size)),at-Vector3(cell)))

func mark_face(part,exposure,cut):
	part.set_instance_shader_parameter("brushed",exposure)
	part.set_instance_shader_parameter("matrix_cover",1.0-exposure)
	var point = cut.get("point",Vector3.ZERO)
	var strength = cut.get("fraction",0.0) if cut.has("point") else 0.0
	part.set_instance_shader_parameter("ore_hit",Vector4(point.x,point.y,point.z,strength))
	part.set_instance_shader_parameter("ore_normal",cut.get("normal",Vector3.UP))

# A single instanced mesh per vein cell. Decorative crystals stay on the
# rock, separate from the one collectible and its picking shape.
func expose_cluster(cell):
	if not terrain or not visible_ores.has(cell) or not Assay.FEED.has(ores.get(cell,-1)): return
	var obj = visible_ores[cell]
	var faces = veins.faces(terrain,cell)
	var cut = terrain.fractures.get(cell,{})
	var damage = cut.get("fraction",0.0)
	var exposure = minf(1.0,0.24+0.23*maxi(0,faces-1)+0.69*damage)
	# Limit the visible crown while the crystal is still in the wall.
	# Always derive it from the unmodified grade size, including on reload.
	if not obj.has_meta("full_size"): obj.set_meta("full_size",obj.scale)
	obj.scale = obj.get_meta("full_size")*lerpf(0.73,1.0,exposure)
	for part in [obj]+obj.get_children():
		if part.material_override is ShaderMaterial:
			mark_face(part,exposure,cut)
	if not veins.members.has(cell): return
	var tips = []
	for side in veins.DIRECTIONS:
		if terrain.solid(cell+side): continue
		append_face(tips,cell,side,exposure)
	if tips.is_empty(): return
	if not clusters.has(cell):
		var group = MultiMeshInstance3D.new()
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_end = 12
		group.position = Vector3(cell)
		group.material_override = obj.material_override
		group.multimesh = MultiMesh.new()
		group.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		group.multimesh.mesh = obj.mesh
		add_child(group)
		clusters[cell] = group
	if obj.material_override is ShaderMaterial:
		mark_face(clusters[cell],exposure,cut)
	var batch = clusters[cell].multimesh
	batch.instance_count = tips.size()
	for i in tips.size(): batch.set_instance_transform(i,tips[i])

# Fixed crystals only need checking near the camera's current depth.
var crystal_layers := {}
var sparkle_mesh: QuadMesh
# A mined piece retains its source cell even after falling. Inventory drops use integer IDs.
var loose := {}
var aim_shapes := {}
var hulls := {}
# Limit expensive convex contacts when a drill leaves a moving pile in a shaft.
# Keep the newest specimens detailed. Picking always uses the original faces.
const HULL_BUDGET = 24
var detailed = []
signal ore_landed(point,normal,speed,kg)
var next_id = 1
var collected := {}
var world_seed: int
var starter_seam = true
var legacy_voids = {}
var terrain

func generate(seed_value: int,starter=true):
	starter_seam = starter
	world_seed = seed_value
	var rng = RandomNumberGenerator.new()
	rng.seed = world_seed
	for y in range(0,-49,-1):
		for x in range(-6,7):
			for z in range(-6,7):
				# A starter seam runs directly below the spawn.
				if rng.randf() < 0.14 or (x == 0 and z == 4):
					var roll = rng.randf()
					ores[Vector3i(x,y,z)] = 3 if roll < 0.04 else (2 if roll < 0.25 else (1 if roll < 0.55 else 0))

					if y < -18 and roll < 0.4:
						ores[Vector3i(x,y,z)] = 5 if y <= -33 else 4

	if starter_seam: balance_starter()

	# Preserve the old RNG sequence and use sparser seams in the deeper layers.
	for depth in range(49,201):
		var base = 8 if depth<100 else (14 if depth<150 else 20)
		for x in range(-6,7):
			for z in range(-6,7):
				if rng.randf()>0.055 and not (x==0 and z==4 and depth%4==0): continue
				var roll = rng.randf()
				var tier = 5 if roll<0.03 else (4 if roll<0.13 else (rng.randi_range(2,3) if roll<0.49 else rng.randi_range(0,1)))
				ores[Vector3i(x,-depth,z)] = 29 if roll>0.87 else base+tier
	# Keep at least one of each deep collectible outside the generated chambers.
	for region in 3:
		for n in 6:
			ores[Vector3i(n-3,-86-46*region,-6)] = 8+6*region+n
	ores[Vector3i(0,-52,4)] = 29

	# A separate stream leaves all previous deposits and rooms unchanged.
	rng.seed = seed_value ^ 0xA611
	for depth in range(201,301):
		var base = 33 if depth<=250 else 36
		for x in range(-6,7):
			for z in range(-6,7):
				if rng.randf()>0.065 and not (x==0 and z==4 and depth%4==0): continue
				var roll = rng.randf()
				ores[Vector3i(x,-depth,z)] = base+(2 if roll<0.09 else (1 if roll<0.39 else 0))
	for n in 3:
		ores[Vector3i(n-1,-242,-6)] = 33+n
		ores[Vector3i(n-1,-292,-6)] = 36+n

	rng.seed = seed_value ^ 0x53AE
	for depth in range(301,501):
		var base = 41 if depth<370 else (43 if depth<440 else 45)
		for x in range(-6,7):
			for z in range(-6,7):
				if rng.randf()<0.058 or (x==0 and z==4 and depth%4==0):
					ores[Vector3i(x,-depth,z)] = base+int(rng.randf()<0.23)
	for i in 6:
		ores[Vector3i(i%2,-315-65*(i/2),-6)] = 41+i

	# A separate stream never moves older deposits or consumes their RNG.
	rng.seed = world_seed ^ 0x54CA
	for i in Catalog.BANDS.size():
		var band = Catalog.BANDS[i]
		for depth in range(band[0],band[1]+1):
			if rng.randf()>[0.73,0.54,0.44,0.23][i]: continue
			var start = Vector3i(rng.randi_range(-5,5),-depth,rng.randi_range(-5,5))
			var along = Vector3i.RIGHT if rng.randi()%2 else Vector3i.BACK
			for offset in [-1,0,1]:
				if offset and rng.randf()>0.58: continue
				var p = start+along*offset
				if not ores.has(p) and not (p.x==0 and p.z==4):
					ores[p] = Catalog.NICKEL+i

	veins.grow(ores,world_seed)

func migrate_seams(data):
	veins.migrate(ores,data)
	# Only on the first load of an old world: never populate a dug-out cell.
	if data.has("legacy_voids"):
		legacy_voids = data.legacy_voids
	else:
		for cell in data.holes:
			if ores.get(cell,-1)>=Catalog.NICKEL: legacy_voids[cell] = true
	for cell in legacy_voids:
		if ores.get(cell,-1)>=Catalog.NICKEL: ores.erase(cell)

# Keep the first four guaranteed cells worth at least a steel pickaxe.
# Move a nearby quartz up when possible, without consuming another RNG draw.
func balance_starter():
	var value = 0
	var copper = null
	for depth in 4:
		var p = Vector3i(0,-depth,4)
		value += Catalog.VALUES[ores[p]]
		if ores[p]==0: copper = p
	if value>=220 or copper==null: return
	for depth in range(4,10):
		var p = Vector3i(0,-depth,4)
		if ores[p]==2:
			ores[p] = 0
			break
	ores[copper] = 2

func reveal(removed,flash=false,impact_normal=Vector3.ZERO,precise=null,method=0):
	var exposed = {}
	var richest = -1
	for cell in removed:
		for offset in [Vector3i.ZERO,Vector3i.DOWN,Vector3i.UP,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
			var p = cell + offset
			if not ores.has(p) or collected.has(p): continue
			if loose.has(p): continue
			if offset == Vector3i.ZERO:
				if clusters.has(p):
					clusters[p].hide()
					clusters[p].queue_free()
					clusters.erase(p)
				var obj = visible_ores.get(p)
				var start = Vector3(p)
				var peel = obj!=null and impact_normal!=Vector3.ZERO
				if obj:
					if peel: start = obj.position
					if obj.has_meta("full_size"):
						obj.scale = obj.get_meta("full_size")
						obj.remove_meta("full_size")
					remove_child(obj)
					visible_ores.erase(p)
					if crystal_layers.has(p.y): crystal_layers[p.y].erase(p)
				else:
					obj = mineral_at(p)
				var grade = Quality.at(world_seed,p,ores[p])
				if p==precise and grade<4:
					grade += 1
					obj.queue_free()
					obj = graded(ores[p],grade,p)
				var cut = (DroppedItem.INTACT if p==precise else method) if Assay.FEED.has(ores[p]) else 0
				var piece = release(p,ores[p],obj,start,grade,cut)
				if peel:
					var outward = (start-Vector3(p)).normalized()
					piece.linear_velocity = outward*0.53+impact_normal*0.23
					piece.angular_velocity = Vector3(0.63,0.31,0.72).cross(outward)*5.6
				if richest<0 or Catalog.VALUES[ores[p]]>Catalog.VALUES[richest]:
					richest = ores[p]
				if flash: sparkle(Vector3(p))
			elif not visible_ores.has(p) and (not terrain or terrain.solid(p)):
				var obj = mineral_at(p)
				add_child(obj)
				visible_ores[p] = obj
				if ores[p] in LUMINOUS:
					if not crystal_layers.has(p.y): crystal_layers[p.y] = {}
					crystal_layers[p.y][p] = obj
				obj.position = exposed_position(cell,p)
				if flash: sparkle(obj.position - Vector3(offset)*0.17)
			if visible_ores.has(p) and Assay.FEED.has(ores[p]): exposed[p] = true
	# Opening the next face changes the endpoint on the older exposed face too.
	for p in exposed.keys():
		if not veins.members.has(p): continue
		for side in veins.DIRECTIONS:
			var neighbor = p+side
			if clusters.has(neighbor) and ores.get(neighbor,-1)==ores[p]: exposed[neighbor] = true
	for p in exposed: expose_cluster(p)
	# Rebuilding a chunk can remove the resting surface of a sleeping body.
	if not removed.is_empty():
		for body in loose.values():
			if body.sleeping and body.position.distance_squared_to(Vector3(removed[0]))<49:
				body.sleeping = false
	return richest

func mineral_at(cell):
	var kind = ores[cell]
	return graded(kind,Quality.at(world_seed,cell,kind),cell)

# Natural deposits retain the same silhouette from the wall to inspection.
# Inventory stacks have no source cell and share the base mesh and collider.
const FORMS = 5
var natural_meshes = {}

func natural_form(kind,source):
	if not source is Vector3i or not Assay.FEED.has(kind): return 0
	return 1+posmod(hash([world_seed,source,kind,0x1545]),FORMS)

func shaped_mesh(original,kind,form):
	var key = kind*FORMS+form
	if natural_meshes.has(key): return natural_meshes[key]
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var phase = kind*2.31+form*4.73
	var cleavage = Vector3(cos(phase),0.65,sin(phase)).normalized()
	var stretch = Vector3(1.0+0.18*sin(phase),1.0+0.16*cos(phase),1.0-0.13*sin(phase))
	# Sample the same displacement at shared corners to keep every edge closed.
	var corners = original.get_faces()
	if kind==53:
		# Retain the octahedral habit, with chipped ridges between the tips.
		var facets = PackedVector3Array()
		for i in range(0,corners.size(),3):
			var a = corners[i]
			var b = corners[i+1]
			var c = corners[i+2]
			var ab = (a+b)*0.54
			var bc = (b+c)*0.54
			var ca = (c+a)*0.54
			facets.append_array(PackedVector3Array([a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,ca]))
		corners = facets
	for v in corners:
		var p = v*stretch
		p.x += v.y*0.23*sin(phase)
		p.z += v.y*0.18*cos(phase)
		p *= 1.0+0.083*sin(v.dot(Vector3(23,17,31))+phase)
		p -= cleavage*maxf(0.0,p.dot(cleavage)-0.148)*0.78
		surface.add_vertex(p)
	surface.generate_normals()
	natural_meshes[key] = surface.commit()
	return natural_meshes[key]

func graded(kind,q,source=null):
	var obj = loot_model(kind)
	var form = natural_form(kind,source)
	if form:
		var original = obj.mesh
		obj.mesh = shaped_mesh(original,kind,form)
		for part in obj.get_children():
			if part.mesh==original:
				part.mesh = shaped_mesh(original,kind,1+form%FORMS)
				part.rotation.y += form*0.61
			elif part.material_override==host_material:
				part.rotation.y += form*1.17
				part.scale.x *= 0.95+0.14*sin(form*2.4)
	obj.visibility_range_end = 18.0
	for part in obj.get_children(): part.visibility_range_end = 18.0
	if not q and not form: return obj
	obj.scale = Vector3.ONE*Quality.SIZES[q]
	if form: obj.scale *= specimen_scale(mass_band(kind,q,source))
	var tint = Color(Quality.COLORS[q])
	var mat = obj.material_override.duplicate()
	if mat is ShaderMaterial:
		mat.set_shader_parameter("grade",float(q))
		set_purity(mat,kind,q,source)
		if quality and form:
			var finish = quality.certificates.get(Assay.serial(source),{}).get("finish",0)
			if finish:
				mat.set_shader_parameter("cleaned",1.0)
				mat.set_shader_parameter("polish",1.0 if finish==2 else 0.0)
		for child in obj.get_children():
			if child.material_override==obj.material_override: child.material_override = mat
		if q: mat.set_shader_parameter("tint",Color(COLORS[kind]).lerp(tint,0.04+q*0.023 if Assay.FEED.has(kind) else 0.08+q*0.05))
	else:
		mat.emission_enabled = true
		mat.emission = mat.emission.lerp(tint,0.13*q)
	obj.material_override = mat
	return obj

# Five sizes bound the number of shared pick meshes and convex hulls.
# Physics and assay values retain the exact mass.
func mass_band(kind,q,source):
	if not source is Vector3i or not Assay.FEED.has(kind): return -1
	return clampi(int((Assay.sample(world_seed,kind,q,source).x-520)/204),0,4)

func specimen_scale(band):
	return pow((622.0+204.0*band)/900.0,1.0/3.0)

func grams(kind,q):
	return Assay.sample(world_seed,kind,q).x if Assay.FEED.has(kind) else 0

func release(key,kind,obj,pos,q=0,cut=0,source=null):
	var body = DroppedItem.new()
	body.grade = q
	body.cut = cut
	body.pickup_key = key
	var weight = grams(kind,q)
	if weight>0:
		body.origin_cell = key if key is Vector3i else source
		# Natural specimens already carry their size from the exposed face.
		body.mass = Assay.sample(world_seed,kind,q,body.origin_cell).x*0.001
		if not body.origin_cell is Vector3i: obj.scale *= pow(weight/900.0,1.0/3.0)
		obj.scale *= body.size_factor()
	# Picking keeps the gaps between crystals. Movement uses a shared convex
	# envelope including the side crystals, with the same rotation and scale.
	obj.position = Vector3.ZERO
	var form = natural_form(kind,body.origin_cell)
	var size_key = mass_band(kind,q,body.origin_cell)+1
	var shape_id = kind+(q+cut*5+(form+size_key*(FORMS+1))*15)*Catalog.VALUES.size()
	if weight>0:
		for part in [obj]+obj.get_children():
			if part.material_override is ShaderMaterial:
				part.set_instance_shader_parameter("matrix_cover",0.0)
				part.set_instance_shader_parameter("ore_hit",Vector4.ZERO)
	if not aim_shapes.has(shape_id):
		var faces = obj.transform * obj.mesh.get_faces()
		for part in obj.get_children():
			faces.append_array((obj.transform * part.transform) * part.mesh.get_faces())
		var shape = ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		aim_shapes[shape_id] = shape
		if weight>0:
			var vertices = {}
			for v in faces: vertices[v] = true
			var hull = ConvexPolygonShape3D.new()
			hull.points = PackedVector3Array(vertices.keys())
			hull.margin = 0.002
			hulls[shape_id] = hull
	body.setup(kind,obj,pos,hulls.get(shape_id))
	if weight>0:
		if detailed.size()>=HULL_BUDGET:
			var old = loose[detailed.pop_front()]
			old.use_sphere()
		detailed.append(key)
		body.clean_to(0.0)
		body.landed.connect(ore_landed.emit)
	body.add_aim_shape(aim_shapes[shape_id])
	if q>=2:
		var beam = MeshInstance3D.new()
		beam.mesh = QuadMesh.new()
		beam.mesh.size = Vector2(0.5,1.1)
		beam.extra_cull_margin = 1.2
		beam.visibility_range_end = 9
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://ore_beam.gdshader")
		mat.set_shader_parameter("hue",Color(Quality.COLORS[q]))
		beam.material_override = mat
		body.add_child(beam)
	loose[key] = body
	add_child(body)
	return body

func drop(kind,pos,q=0,cut=0,source=null):
	var body = release(next_id,kind,graded(kind,q,source),pos,q,cut,source)
	next_id += 1
	return body

func snapshot():
	var result = {}
	for key in loose: result[key] = loose[key].state()
	return result

func restore_drops(saved):
	for key in saved:
		var data = saved[key]
		if key is int: next_id = maxi(next_id,key+1)
		elif not ores.has(key) or collected.has(key): continue
		var q = data[4] if data.size()>4 else 0
		var cut = clampi(data[5],0,DroppedItem.INTACT) if data.size()>5 else 0
		var source = key if key is Vector3i else (data[7] if data.size()>7 else null)
		var body = release(key,data[0],graded(data[0],q,source),data[1].origin,q,cut,source)
		body.restore(data)

func location(cell):
	return loose[cell].position if loose.has(cell) else Vector3(cell)

func aimed(camera,feet,reach):
	if loose.is_empty(): return null
	var eye = camera.global_position
	# Stop on the first terrain or loot hit, ignoring the player's collision layer.
	var ray = PhysicsRayQueryParameters3D.create(eye,eye-camera.global_basis.z*(reach+2.0),1|8)
	ray.collide_with_areas = true
	var hit = get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit or not hit.collider is Area3D: return null
	var item = hit.collider.get_parent()
	if not item is DroppedItem: return null
	if not loose.has(item.pickup_key): return null
	if item.position.distance_to(feet+Vector3.UP*0.6)>reach+0.9: return null
	return item.pickup_key

func reachable(key,feet,reach):
	var origin = feet+Vector3.UP*0.6
	var pos = loose[key].position
	if origin.distance_squared_to(pos)>reach*reach: return false
	var ray = PhysicsRayQueryParameters3D.create(origin,pos,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func closest(feet,reach):
	var origin = feet+Vector3.UP*0.6
	var best = reach*reach
	var target = null
	for key in loose:
		var pos = loose[key].position
		var distance = pos.distance_squared_to(origin)
		if distance>best: continue
		if not reachable(key,feet,reach): continue
		best = distance
		target = key
	return target

func take(key):
	var body = loose[key]
	if key is Vector3i: collected[key] = true
	detailed.erase(key)
	loose.erase(key)
	body.queue_free()
	return body.kind

func model(kind):
	var obj = MeshInstance3D.new()
	var gem = CylinderMesh.new()
	gem.radial_segments = 6
	gem.rings = 0
	gem.height = 0.44
	gem.top_radius = 0.08
	gem.bottom_radius = 0.23
	match kind:
		0: gem.top_radius = 0.17
		1:
			gem.radial_segments = 16
			gem.height = 0.07
			gem.top_radius = 0.23
		2: gem.height = 0.63
		4,5:
			gem.height = 0.72
			gem.top_radius = 0.0
			gem.radial_segments = 5
	if kind>=8:
		gem.radial_segments = 4+kind%5
		gem.height = 0.22+0.08*(kind%4)
		gem.top_radius = 0.21 if kind%2==0 else 0.035
		if kind==29:
			gem.radial_segments = 4
			gem.top_radius = 0.23
			gem.height = 0.35
	obj.mesh = ingot() if kind==3 else gem
	match kind:
		3:
			var stamp = BoxMesh.new()
			stamp.size = Vector3(0.082,0.012,0.082)
			detail(obj,stamp,Vector3.UP*0.094,"ffdc74").rotate_y(PI/4)
		8,9,10,11,14,16,24,25,42:
			var stone = SphereMesh.new()
			stone.radial_segments = 7
			stone.rings = 4
			stone.radius = 0.21
			stone.height = 0.52 if kind==24 else 0.34
			obj.mesh = stone
		12,20,22,23:
			gem.radial_segments = 16
			gem.top_radius = gem.bottom_radius
			gem.height = 0.09
			var edge = TorusMesh.new()
			edge.inner_radius = 0.16
			edge.outer_radius = 0.22
			edge.rings = 16
			edge.ring_segments = 6
			detail(obj,edge,Vector3.UP*0.05,"ffc679")
			if kind==12:
				for hand in 2:
					var needle = BoxMesh.new()
					needle.size = Vector3(0.025,0.02,0.13)
					detail(obj,needle,Vector3(0.06*hand,0.055,-0.06*(1-hand)),"493e32").rotate_y(hand*PI/2)
		15,17,18,19:
			for i in 5:
				var petal = SphereMesh.new()
				petal.radius = 0.072
				petal.height = 0.29
				petal.radial_segments = 6
				petal.rings = 4
				var a = TAU*i/5
				detail(obj,petal,Vector3(sin(a)*0.15,0.11,cos(a)*0.15),"aff780").rotation = Vector3(0.93,a,0)
		29:
			var chest = BoxMesh.new()
			chest.size = Vector3(0.4,0.34,0.39)
			obj.mesh = chest
			for i in 2:
				var strap = BoxMesh.new()
				strap.size = Vector3(0.048,0.365,0.42)
				detail(obj,strap,Vector3.ZERO,"f6c641").rotate_y(i*PI/2)
	match kind:
		2,4,5,13,32,34,35,37,38,41,44,46:
			obj.mesh = crystal(kind)
			if kind in [2,5,34,37]:
				for side in [-1,1]:
					var shard = detail(obj,obj.mesh,Vector3(side*0.16,-0.095,0.04),Color(COLORS[kind]).lightened(0.23))
					shard.scale = Vector3.ONE*(0.52 if side<0 else 0.71)
					shard.rotation.z = -side*0.49
		53:
			obj.mesh = diamond()
		0,8,9,10,11,33,36,43,45,50,51,52:
			obj.mesh = nugget(kind)
		25:
			var pupil = SphereMesh.new()
			detail(obj,pupil,Vector3(0,0,0.18),"302039").scale = Vector3(0.064,0.27,0.1)
	obj.rotation = Vector3(0.55,0.4,0.3)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(COLORS[kind])
	mat.emission_enabled = true
	mat.emission = mat.albedo_color*(0.73 if kind in LUMINOUS else 0.36)
	mat.roughness = 0.26 if kind in LUMINOUS else 0.58
	mat.metallic = 0.25
	obj.material_override = mat
	# A falling nugget can pass through the first-person camera.
	obj.visibility_range_begin = 0.44
	obj.visibility_range_begin_margin = 0.035
	for part in obj.get_children():
		part.visibility_range_begin = 0.44
		part.visibility_range_begin_margin = 0.035
	return obj

func sparkle(pos):
	var star = MeshInstance3D.new()
	if sparkle_mesh==null:
		sparkle_mesh = QuadMesh.new()
		sparkle_mesh.size = Vector2(0.31,0.39)
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://sparkle.gdshader")
		sparkle_mesh.material = mat
	star.mesh = sparkle_mesh
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(star)
	star.position = pos
	var tween = star.create_tween()
	tween.tween_property(star,"position:y",pos.y+0.32,0.48)
	tween.parallel().tween_property(star,"scale",Vector3.ONE*0.001,0.38).set_delay(0.1)
	tween.tween_callback(star.queue_free)

func detail(parent,mesh,pos,color):
	var node = MeshInstance3D.new()
	parent.add_child(node)
	node.mesh = mesh
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	node.material_override = mat
	return node

const LUMINOUS = [2,4,5,13,15,19,25,32,34,35,37,38,41,42,44,46,53]
var glow_art
var pool = []
var light_timer = 0.0

func _process(dt):
	light_timer -= dt
	if light_timer>0: return
	light_timer = 0.15
	var camera = get_viewport().get_camera_3d()
	if camera: illuminate(camera.global_position)

# Reuse two lights regardless of the number of uncovered crystals.
func illuminate(eye):
	var nearest = []
	var y = roundi(eye.y)
	for layer in range(y-6,y+7):
		if not crystal_layers.has(layer): continue
		var crystals = crystal_layers[layer]
		for cell in crystals:
			# A regenerated seam can lose its ore before the visible layer refreshes.
			var kind = ores.get(cell,-1)
			if kind<0 or not is_instance_valid(crystals[cell]): continue
			var pos = crystals[cell].position
			consider(nearest,eye,kind,pos,pos+(pos-Vector3(cell))*0.82)
	for key in loose:
		var item = loose[key]
		consider(nearest,eye,item.kind,item.position,item.position)
	for i in 2:
		if i>=nearest.size():
			if i<pool.size(): pool[i].hide()
			continue
		if i>=pool.size():
			var lamp = OmniLight3D.new()
			add_child(lamp)
			lamp.omni_range = 1.95
			lamp.light_energy = 0.85
			if glow_art: glow_art.halo(lamp,Vector3.ZERO,0.81,"ffffff",0.17)
			pool.append(lamp)
		pool[i].light_energy = 0.18 + 0.051*Catalog.TIERS[nearest[i][2]]
		pool[i].position = nearest[i][1]
		pool[i].light_color = Color(COLORS[nearest[i][2]]).lightened(0.14)
		if pool[i].get_child_count()>0:
			pool[i].get_child(0).mesh.material.albedo_color = Color(pool[i].light_color,0.22)
		pool[i].show()

func consider(nearest,eye,kind,pos,light_pos):
	if kind not in LUMINOUS: return
	var d = eye.distance_squared_to(pos)
	if d>25: return
	if nearest.is_empty() or d<nearest[0][0]:
		nearest.push_front([d,light_pos,kind])
	elif nearest.size()<2 or d<nearest[1][0]:
		nearest.insert(1,[d,light_pos,kind])
	if nearest.size()>2: nearest.pop_back()

# One faceted mesh per ore type, shared by embedded and detached pieces.
var nuggets = {}

func nugget(kind):
	if nuggets.has(kind): return nuggets[kind]
	var rng = RandomNumberGenerator.new()
	rng.seed = 310000+kind
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var prior = []
	var sides = {50:9,51:7,52:5}.get(kind,12)
	for row in 5:
		var ring = []
		for j in sides:
			var radius = [0.106,0.19,0.232,0.204,0.12][row]*rng.randf_range(0.77,1.12)
			var offset = Vector3.RIGHT.rotated(Vector3.UP,TAU*j/sides+row*0.17+rng.randf_range(-0.08,0.08))*radius
			if kind==51: offset.z *= 0.63
			if kind==52: offset *= 0.79
			ring.append(offset+Vector3.UP*((0.115 if kind==52 else 0.077)*(row-2)+rng.randf_range(-0.029,0.029)+offset.x*0.12))
		for j in sides:
			var k = (j+1)%sides
			if row==0:
				for v in [ring[j],ring[k],Vector3.DOWN*(0.28 if kind==52 else 0.196)]: surface.add_vertex(v)
			else:
				for v in [prior[j],ring[j],ring[k],prior[j],ring[k],prior[k]]: surface.add_vertex(v)
			if row==4:
				for v in [ring[k],ring[j],Vector3.UP*(0.28 if kind==52 else 0.19)]: surface.add_vertex(v)
		prior = ring
	surface.generate_normals()
	nuggets[kind] = surface.commit()
	return nuggets[kind]

func diamond():
	if crystals.has(53): return crystals[53]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 4:
		var a = Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)*0.243
		var b = Vector3.RIGHT.rotated(Vector3.UP,(i+1)*PI/2)*0.243
		for point in [b,a,Vector3.UP*0.255,a,b,Vector3.DOWN*0.255]:
			st.add_vertex(point)
	st.generate_normals()
	crystals[53] = st.commit()
	return crystals[53]

var crystals = {}

func crystal(kind):
	if crystals.has(kind): return crystals[kind]
	# Compact jade, barrel-shaped sapphire and elongated quartz families.
	var sides = 8 if kind==4 else 6
	var profile = [0.79,1.0,0.97,0.31]
	var crown = 0.52
	var apex = 0.92
	match kind:
		4:
			profile = [0.69,1.0,0.91,0.53]
			crown = 0.30
			apex = 0.73
		13:
			profile = [0.58,0.92,1.0,0.68]
			crown = 0.23
			apex = 0.83
		5,34:
			profile = [0.75,0.91,1.0,0.21]
			crown = 0.61
		37,44:
			profile = [0.86,1.0,0.82,0.45]
			crown = 0.39
	var width = 0.24 if kind in [4,13] else 0.155
	var height = 0.23 if kind in [4,13] else 0.36
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var prior = []
	for row in 4:
		var ring = []
		for j in sides:
			var angle = TAU*j/sides+0.06*sin(kind+j*4.7)
			var radius = width*profile[row]*(1+0.10*sin(kind+angle*2))
			var y = [-0.75,-0.51,crown,apex][row]
			var point = Vector3.RIGHT.rotated(Vector3.UP,angle)*radius
			point.y = height*(y+0.11*sin(angle+kind)*radius/width+0.055*cos(kind*0.67+j*2.4))
			point.x += width*y*(0.19+0.13*cos(kind))
			point.z *= 0.86+0.17*sin(kind*2.2)
			if kind in [37,44]: point.z *= 0.62
			ring.append(point)
		for j in sides:
			var k = (j+1)%sides
			if row==0:
				for v in [ring[j],ring[k],Vector3.DOWN*height]: surface.add_vertex(v)
			else:
				for v in [prior[j],ring[j],ring[k],prior[j],ring[k],prior[k]]: surface.add_vertex(v)
			if row==3:
				for v in [ring[k],ring[j],Vector3(width*0.25,height,0)]: surface.add_vertex(v)
		prior = ring
	surface.generate_normals()
	crystals[kind] = surface.commit()
	return crystals[kind]

# Decorative copies have independently animated materials. Only real loot
# shares these finishes, including when a dropped item is restored.
var finishes = {}

func set_purity(mat,kind,q,source=null):
	if not Assay.FEED.has(kind): return
	var portion = Assay.sample(world_seed,kind,q,source)
	mat.set_shader_parameter("purity",float(portion.y)/portion.x)

var host_material

func add_host(obj,kind,gem):
	if not host_material:
		host_material = StandardMaterial3D.new()
		host_material.albedo_texture = preload("res://nature/rock_face.res")
		host_material.albedo_color = Color("aaaeb1")
		host_material.uv1_triplanar = true
		host_material.uv1_scale = Vector3.ONE*1.23
		var packed = preload("res://nature/rock_face_surface.res")
		host_material.normal_enabled = true
		host_material.normal_texture = packed
		host_material.normal_scale = 0.78
		host_material.roughness_texture = packed
		host_material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_ALPHA
		host_material.ao_enabled = true
		host_material.ao_texture = packed
		host_material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		host_material.roughness = 0.94
	var host = MeshInstance3D.new()
	host.mesh = nugget(100+kind)
	host.material_override = host_material
	host.position = Vector3(0.045*sin(kind),-0.15 if gem else -0.086,-0.042)
	host.scale = Vector3(1.06+0.14*cos(kind),0.66,0.91)
	# Keep the host at the root of the long prisms and behind the metal face.
	if gem and kind not in [4,13,53]:
		host.position = Vector3(0.015*sin(kind),-0.212,-0.021)
		host.scale *= Vector3(0.79,0.75,0.78)
	elif not gem:
		host.position += Vector3(0,-0.034,-0.035)
		host.scale *= Vector3(0.87,0.79,0.81)
	host.rotation = Vector3(0.23*sin(kind),kind*1.27,0.29*cos(kind))
	host.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.add_child(host)

func loot_model(kind):
	var obj = model(kind)
	var gem = kind in [2,4,5,13,32,34,35,37,38,41,44,46,53]
	if not gem and kind not in [0,1,3,8,9,10,11,33,36,43,45,50,51,52]: return obj
	if not finishes.has(kind):
		var finish = ShaderMaterial.new()
		finish.shader = preload("res://mineral.gdshader")
		finish.set_shader_parameter("tint",Color(COLORS[kind]))
		finish.set_shader_parameter("crystal",gem)
		finish.set_shader_parameter("rough_ore",nuggets.has(kind))
		finish.set_shader_parameter("ore_id",kind)
		finish.set_shader_parameter("coin",kind==1)
		finish.set_shader_parameter("copper",kind==0)
		finish.set_shader_parameter("geology",preload("res://geology.res"))
		set_purity(finish,kind,0)
		finishes[kind] = finish
	obj.material_override = finishes[kind]
	for child in obj.get_children():
		if gem: child.material_override = finishes[kind]
		else:
			child.material_override.metallic = 0.48
			child.material_override.roughness = 0.34
	if Assay.FEED.has(kind): add_host(obj,kind,gem)
	return obj

# The diagonal shared by both triangles is on the smoothed terrain surface.
func exposed_position(cell,rock):
	var middle = (Vector3(cell)+Vector3(rock))*0.5
	if terrain:
		var quad = terrain.boundaries.get(terrain.section(cell.y),{}).get(cell+rock)
		if quad:
			var start = 1 if terrain.alternate(quad) else 0
			middle = (terrain.points[quad[start]]+terrain.points[quad[start+2]])*0.5
	return middle-Vector3(cell-rock)*0.045

static var ingot_mesh: ArrayMesh

static func ingot():
	if ingot_mesh: return ingot_mesh
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rim = [Vector3(-0.215,0,-0.105),Vector3(-0.175,0,-0.145),Vector3(0.175,0,-0.145),Vector3(0.215,0,-0.105),
		Vector3(0.215,0,0.105),Vector3(0.175,0,0.145),Vector3(-0.175,0,0.145),Vector3(-0.215,0,0.105)]
	for j in 8:
		var a = rim[j]
		var b = rim[(j+1)%8]
		var top = Vector3.UP*0.093
		var lo = Vector3.DOWN*0.093
		var u = a*0.78+top
		var v = b*0.78+top
		for p in [top,u,v,lo,b+lo,a+lo,u,a+lo,b+lo,u,b+lo,v]:
			st.add_vertex(p)
	st.generate_normals()
	ingot_mesh = st.commit()
	return ingot_mesh
