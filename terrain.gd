extends StaticBody3D

# Surface nets on a small integer grid. Store only excavated samples.
const AXES = [Vector3i.RIGHT, Vector3i.UP, Vector3i.BACK]
var holes := {}
const LIMIT = 200
const HEIGHT = 8
var sections = {}
var protected_cells = {}
var mat = ShaderMaterial.new()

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
					removed.append(p)
	var dirty = {}
	for p in removed:
		for y in range(p.y-2,p.y+3):
			dirty[section(y)] = true
	for index in dirty: rebuild_section(index)
	return removed

func section(y):
	return maxi(0,floori(-y / float(HEIGHT)))

func rebuild():
	var active = {0:true}
	for p in holes: active[section(p.y)] = true
	for index in active: rebuild_section(index)

func rebuild_section(index):
	# Faces belong to the air sample. Include neighboring edges for shared vertices.
	var air = []
	for p in holes:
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
			for sign_dir in [-1,1]:
				var b = a + AXES[i]*sign_dir
				if not solid(b): continue
				var base = a if sign_dir == 1 else b
				var u = AXES[(i+1)%3]
				var v = AXES[(i+2)%3]
				var quad = [base,base-u,base-u-v,base-v]
				if sign_dir < 0: quad.reverse()
				if section(a.y) == index: faces.append(quad)
				for c in quad:
					var sum: Vector4 = cells.get(c,Vector4.ZERO)
					var mid = (Vector3(a)+Vector3(b))*0.5
					cells[c] = sum + Vector4(mid.x,mid.y,mid.z,1)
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
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in faces:
		for tri in [[0,1,2],[0,2,3]]:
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
			st.set_color(color.lightened(abs(hash(a))%10*0.009))
			st.set_normal(n)
			for p in [a,b,c]: st.add_vertex(p)
	surface.mesh = st.commit()
	var shape = surface.mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
