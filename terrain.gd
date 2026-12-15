extends StaticBody3D

# Surface nets on a small integer grid. Store only excavated samples.
const AXES = [Vector3i.RIGHT, Vector3i.UP, Vector3i.BACK]
var holes := {}
var surface := MeshInstance3D.new()
var collider := CollisionShape3D.new()

func _ready():
	add_child(surface)
	add_child(collider)
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.material_override = mat
	rebuild()

func solid(p: Vector3i) -> bool:
	return p.y <= 0 and not holes.has(p)

func excavate(hit: Vector3, radius: float) -> Array[Vector3i]:
	var center = Vector3i(hit.round())
	var removed: Array[Vector3i] = []
	for x in range(-2, 3):
		for y in range(-2, 3):
			for z in range(-2, 3):
				var p = center + Vector3i(x,y,z)
				if abs(p.x)>6 or abs(p.z)>6 or p.y < -18 or not solid(p):
					continue
				if Vector3(p).distance_to(hit) <= radius:
					holes[p] = true
					removed.append(p)
	if not removed.is_empty():
		rebuild()
	return removed

func rebuild():
	# Only edges adjacent to air can contribute faces.
	var air = holes.keys()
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
				faces.append(quad)
				for c in quad:
					var sum: Vector4 = cells.get(c,Vector4.ZERO)
					var mid = (Vector3(a)+Vector3(b))*0.5
					cells[c] = sum + Vector4(mid.x,mid.y,mid.z,1)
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
			st.set_color(color.lightened(abs(hash(a))%10*0.009))
			st.set_normal(n)
			for p in [a,b,c]: st.add_vertex(p)
	surface.mesh = st.commit()
	var shape = surface.mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
