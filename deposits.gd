extends Node3D

const COLORS = ["e98956","ffbd52","68e2fa","ffdd52","63ffcc","df9bff","ffbf6c","ffe899"]
var ores := {}
var visible_ores := {}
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

func reveal(removed):
	for cell in removed:
		for offset in [Vector3i.ZERO,Vector3i.DOWN,Vector3i.UP,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
			var p = cell + offset
			if not ores.has(p) or collected.has(p): continue
			if not visible_ores.has(p):
				var obj = model(ores[p])
				add_child(obj)
				visible_ores[p] = obj
				obj.position = Vector3(p) - Vector3(offset)*0.37
			if offset == Vector3i.ZERO:
				visible_ores[p].position = Vector3(p)

func gather(feet: Vector3, holes: Dictionary, bag: Array, capacity: int):
	var found = []
	for p in visible_ores.keys():
		if bag.size() >= capacity: break
		if not holes.has(p) or Vector3(p).distance_to(feet+Vector3.UP*0.6)>1.65: continue
		bag.append(ores[p])
		found.append(ores[p])
		collected[p] = true
		visible_ores[p].queue_free()
		visible_ores.erase(p)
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
	obj.mesh = gem
	obj.rotation = Vector3(0.55,0.4,0.3)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(COLORS[kind])
	mat.emission_enabled = true
	mat.emission = mat.albedo_color*0.48
	mat.metallic = 0.25
	obj.material_override = mat
	return obj
