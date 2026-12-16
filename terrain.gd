extends StaticBody3D

# Surface nets on a small integer grid. Store only excavated samples.
const AXES = [Vector3i.RIGHT, Vector3i.UP, Vector3i.BACK]
var holes := {}
const LIMIT = 200
const HEIGHT = 8
var sections = {}
var buckets = {}
var protected_cells = {}
var mat = ShaderMaterial.new()
const TRIS = [[0,1,2],[0,2,3]]
const SIGNS = [-1,1]

func _ready():
	mat.shader = preload("res://ground.gdshader")

func solid(p: Vector3i) -> bool:
	return p.y <= 0 and not holes.has(p)

func excavate(hit: Vector3, radius: float) -> Array[Vector3i]:
	var center = Vector3i(hit.round())
	var removed: Array[Vector3i] = []
	var span = floori(radius+0.5)
	for x in range(-span,span+1):
		for y in range(-span,span+1):
			for z in range(-span,span+1):
				var p = center + Vector3i(x,y,z)
				if abs(p.x)>6 or abs(p.z)>6 or p.y < -LIMIT or protected_cells.has(p) or not solid(p):
					continue
				if Vector3(p).distance_to(hit) <= radius:
					holes[p] = true
					index_air(p)
					removed.append(p)
	var dirty = {}
	for p in removed:
		for y in range(p.y-2,p.y+3):
			dirty[section(y)] = true
	for index in dirty: rebuild_section(index)
	return removed

func section(y):
	return maxi(0,floori(-y / float(HEIGHT)))

func index_air(p):
	var index = section(p.y)
	if not buckets.has(index): buckets[index] = []
	buckets[index].append(p)

func rebuild():
	buckets = {0:[]}
	for p in holes: index_air(p)
	for index in buckets: rebuild_section(index)

func rebuild_section(index):
	# Faces belong to the air sample. Include neighboring edges for shared vertices.
	var air = []
	for neighbor in range(index-1,index+2):
		for p in buckets.get(neighbor,[]):
			if -p.y >= index*HEIGHT-2 and -p.y <= index*HEIGHT+HEIGHT+1:
				air.append(p)
	if index == 0:
		for x in range(-8,9):
			for z in range(-8,9):
				air.append(Vector3i(x,1,z))
	var cells = {}
	var faces = []
	for a in air:
		for i in 3:
			for sign_dir in SIGNS:
				var b = a + AXES[i]*sign_dir
				if not solid(b): continue
				var base = a if sign_dir == 1 else b
				var u = AXES[(i+1)%3]
				var v = AXES[(i+2)%3]
				var quad = [base,base-u,base-u-v,base-v]
				if sign_dir < 0: quad.reverse()
				if section(a.y) == index: faces.append(quad)
				var mid = (Vector3(a)+Vector3(b))*0.5
				var contribution = Vector4(mid.x,mid.y,mid.z,1)
				for c in quad:
					var sum: Vector4 = cells.get(c,Vector4.ZERO)
					cells[c] = sum + contribution
	if not sections.has(index):
		if faces.is_empty(): return
		var mesh = MeshInstance3D.new()
		mesh.material_override = mat
		var collision = CollisionShape3D.new()
		add_child(mesh)
		add_child(collision)
		sections[index] = [mesh,collision]
	var surface = sections[index][0]
	var collider = sections[index][1]
	if faces.is_empty():
		surface.mesh = null
		collider.shape = null
		return
	var points = {}
	for c in cells:
		var s: Vector4 = cells[c]
		points[c] = Vector3(s.x,s.y,s.z)/s.w
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	var count = faces.size()*6
	vertices.resize(count)
	normals.resize(count)
	colors.resize(count)
	var idx = 0
	for face in faces:
		for tri in TRIS:
			var a: Vector3 = points[face[tri[0]]]
			var b: Vector3 = points[face[tri[1]]]
			var c: Vector3 = points[face[tri[2]]]
			var n = (c-a).cross(b-a).normalized()
			var color = Color("a66843") if a.y > -5 else Color("695772")
			if a.y > 0.4 and n.y > 0.85: color = Color("87bc57")
			if a.y < -11: color = Color("34516a")
			if a.y < -19: color = Color("20364c")
			if a.y < -33: color = Color("352743")
			if a.y < -48: color = Color("634738")
			if a.y < -99: color = Color("205347")
			if a.y < -149: color = Color("84523e")
			color = color.lightened(abs(hash(a))%10*0.009)
			vertices[idx] = a
			vertices[idx+1] = b
			vertices[idx+2] = c
			for j in 3:
				colors[idx+j] = color
				normals[idx+j] = n
			idx += 3
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.mesh = mesh
	var shape = ConcavePolygonShape3D.new()
	shape.set_faces(vertices)
	shape.backface_collision = true
	collider.shape = shape
