extends StaticBody3D

# Surface nets on a small integer grid. Store only excavated samples.
const AXES = [Vector3i.RIGHT, Vector3i.UP, Vector3i.BACK]
var holes := {}
const LIMIT = 500
const HEIGHT = 8
var sections = {}
# Edges are keyed by twice their midpoint, so each transition has one integer key.
var boundaries = {}
var sums = {}
var points = {}
var protected_cells = {}
var mat = ShaderMaterial.new()
const TRIS = [[0,1,2],[0,2,3]]
const SIGNS = [-1,1]

func _ready():
	mat.shader = preload("res://ground.gdshader")

func solid(p: Vector3i) -> bool:
	return p.y <= 0 and not holes.has(p)

# Two thin beds per 30m. Only newly unsupported material can come down.
enum { ROCK, SAND, GRAVEL }
static func bed(y:int) -> int:
	if y>=0: return ROCK
	match (-y)%30:
		4,5: return SAND
		10,11: return GRAVEL
	return ROCK

func excavate(hit: Vector3, radius: float, fallen=null) -> Array[Vector3i]:
	if boundaries.is_empty(): rebuild()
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
					removed.append(p)
	# Expand upward before remeshing. All released ores retain their original IDs.
	for i in removed.size():
		var above = removed[i]+Vector3i.UP
		while bed(above.y)!=ROCK and solid(above) and not protected_cells.has(above):
			holes[above] = true
			removed.append(above)
			if fallen!=null: fallen.append(above)
			above += Vector3i.UP
	var dirty = {}
	for p in removed:
		update_edges(p)
		for y in range(p.y-2,p.y+3):
			dirty[section(y)] = true
	for index in dirty: rebuild_section(index)
	return removed

func section(y):
	return maxi(0,floori(-y / float(HEIGHT)))

func rebuild():
	boundaries.clear()
	sums.clear()
	points.clear()
	for x in range(-8,9):
		for z in range(-8,9):
			update_edges(Vector3i(x,1,z))
	for p in holes: update_edges(p)
	var dirty = sections.duplicate()
	dirty.merge(boundaries)
	for index in dirty: rebuild_section(index)

# Only the six edges touching a newly empty sample can change. The four
# surrounding cells share a vertex average even across section boundaries.
func update_edges(a: Vector3i):
	var index = section(a.y)
	if not boundaries.has(index): boundaries[index] = {}
	for i in 3:
		for sign_dir in SIGNS:
			var b: Vector3i = a+AXES[i]*sign_dir
			var key = a+b
			if not solid(b):
				var other = boundaries.get(section(b.y))
				if other!=null and other.has(key):
					update_points(key,other[key],-1)
					other.erase(key)
				continue
			var base = a if sign_dir==1 else b
			var u: Vector3i = AXES[(i+1)%3]
			var v: Vector3i = AXES[(i+2)%3]
			var quad = [base,base-u,base-u-v,base-v]
			if sign_dir<0: quad.reverse()
			boundaries[index][key] = quad
			update_points(key,quad,1)

func update_points(key: Vector3i,quad,delta: int):
	var mid = Vector3(key)*0.5
	var contribution = Vector4(mid.x,mid.y,mid.z,1)*delta
	for cell in quad:
		var sum: Vector4 = sums.get(cell,Vector4.ZERO)+contribution
		if sum.w==0:
			sums.erase(cell)
			points.erase(cell)
		else:
			sums[cell] = sum
			points[cell] = Vector3(sum.x,sum.y,sum.z)/sum.w

func rebuild_section(index):
	var faces = boundaries.get(index,{}).values()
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
			var color: Color = strata(a.y,n.y)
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

func strata(y: float,ny: float) -> Color:
	var material = bed(roundi(y))
	if material==SAND: return Color("d2a258")
	if material==GRAVEL: return Color("827c79")
	if y>0.4 and ny>0.85: return Color(0x87bc57ff)
	if y > -5: return Color(0xa66843ff)
	if y >= -11: return Color(0x695772ff)
	if y >= -19: return Color(0x34516aff)
	if y >= -33: return Color(0x20364cff)
	if y >= -48: return Color(0x352743ff)
	if y >= -99: return Color(0x634738ff)
	if y >= -149: return Color(0x205347ff)
	if y >= -200: return Color(0x84523eff)
	if y >= -250: return Color(0x24425eff)
	if y >= -300: return Color(0x512e42ff)
	if y >= -369: return Color(0x155164ff)
	if y >= -439: return Color(0x482432ff)
	return Color(0x374543ff)
