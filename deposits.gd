extends Node3D

const COLORS = preload("res://catalog.gd").COLORS
var ores := {}
var visible_ores := {}
var bands := {}
var collected := {}
var world_seed: int

func generate(seed_value: int):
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

func reveal(removed,flash=false):
	for cell in removed:
		for offset in [Vector3i.ZERO,Vector3i.DOWN,Vector3i.UP,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
			var p = cell + offset
			if not ores.has(p) or collected.has(p): continue
			if not visible_ores.has(p):
				var obj = model(ores[p])
				add_child(obj)
				visible_ores[p] = obj
				var band = floori(p.y/8.0)
				if not bands.has(band): bands[band] = {}
				bands[band][p] = true
				obj.position = Vector3(p) - Vector3(offset)*0.37
				if flash: sparkle(obj.position - Vector3(offset)*0.17)
			if offset == Vector3i.ZERO:
				visible_ores[p].position = Vector3(p)

func gather(feet: Vector3, holes: Dictionary, bag: Array, capacity: int, reach=1.65):
	var found = []
	if bag.size()>=capacity: return found
	var candidates = []
	for band in range(floori((feet.y+0.6-reach)/8),floori((feet.y+0.6+reach)/8)+1):
		candidates.append_array(bands.get(band,{}).keys())
	for p in candidates:
		if bag.size() >= capacity: break
		if not holes.has(p) or Vector3(p).distance_to(feet+Vector3.UP*0.6)>reach: continue
		bag.append(ores[p])
		found.append(ores[p])
		collected[p] = true
		visible_ores[p].queue_free()
		visible_ores.erase(p)
		bands[floori(p.y/8.0)].erase(p)
	return found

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
		3:
			gem.radial_segments = 4
			gem.height = 0.23
			gem.top_radius = 0.18
			obj.scale.z = 1.65
	if kind>=8:
		gem.radial_segments = 4+kind%5
		gem.height = 0.22+0.08*(kind%4)
		gem.top_radius = 0.21 if kind%2==0 else 0.035
		if kind==29:
			gem.radial_segments = 4
			gem.top_radius = 0.23
			gem.height = 0.35
	obj.mesh = gem
	match kind:
		8,9,10,11,14,16,24,25:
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
		2,4,5,13,32:
			obj.mesh = crystal(kind)
			if kind in [2,5]:
				for side in [-1,1]:
					var shard = detail(obj,obj.mesh,Vector3(side*0.16,-0.095,0.04),Color(COLORS[kind]).lightened(0.23))
					shard.scale = Vector3.ONE*(0.52 if side<0 else 0.71)
					shard.rotation.z = -side*0.49
		0,8,9,10,11:
			for j in 4:
				var fleck = BoxMesh.new()
				fleck.size = Vector3(0.11,0.1,0.12)
				var pos = Vector3(0.17,0.075,0).rotated(Vector3.UP,j*PI/2)
				detail(obj,fleck,pos,Color(COLORS[kind]).lightened(0.29)).rotation = Vector3(j,0.45,j*0.3)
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
	return obj

func sparkle(pos):
	var star = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(0.44,0.58)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://sparkle.gdshader")
	quad.material = mat
	star.mesh = quad
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(star)
	star.position = pos
	var tween = star.create_tween()
	tween.tween_property(star,"position:y",pos.y+0.32,0.48)
	tween.parallel().tween_property(quad,"size",Vector2.ZERO,0.38).set_delay(0.1)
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

const LUMINOUS = [2,4,5,13,15,19,25,32]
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
	var band = floori(eye.y/8)
	var nearest = []
	for b in range(band-1,band+2):
		for p in bands.get(b,{}):
			if ores[p] not in LUMINOUS: continue
			var d = eye.distance_squared_to(visible_ores[p].position)
			if d>25: continue
			if nearest.is_empty() or d<nearest[0][0]:
				nearest.push_front([d,p])
			elif nearest.size()<2 or d<nearest[1][0]:
				nearest.insert(1,[d,p])
			if nearest.size()>2: nearest.pop_back()
	for i in 2:
		if i>=nearest.size():
			if i<pool.size(): pool[i].hide()
			continue
		if i>=pool.size():
			var lamp = OmniLight3D.new()
			add_child(lamp)
			lamp.omni_range = 1.65
			lamp.light_energy = 0.85
			pool.append(lamp)
		var p = nearest[i][1]
		var pos = visible_ores[p].position
		pool[i].position = pos+(pos-Vector3(p))*0.82
		pool[i].light_color = Color(COLORS[ores[p]])
		pool[i].show()

func crystal(kind):
	var sides = 4 if kind==13 else (5 if kind==5 else 6)
	var width = 0.24 if kind in [4,13] else 0.155
	var height = 0.23 if kind in [4,13] else 0.36
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for j in sides:
		var a = Vector3.RIGHT.rotated(Vector3.UP,TAU*j/sides)*width
		var b = a.rotated(Vector3.UP,TAU/sides)
		var u = Vector3.UP*height
		var h = u*(0.18 if kind==13 else 0.48)
		var l = -u*0.57
		for point in [u,b+h,a+h,a+h,b+h,b+l,b+l,a+l,a+h,a+l,b+l,-u]:
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()
