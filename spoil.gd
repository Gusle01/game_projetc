extends RefCounted

# The shovel, hopper and piles share the same packed gravel surface maps.
# Red encodes brightness and blue distinguishes individual stones.
static var finish
static var lumps = []
static var beds = {}

static func material():
	if not finish:
		finish = ShaderMaterial.new()
		finish.shader = preload("res://spoil.gdshader")
		finish.set_shader_parameter("sand",preload("res://nature/gravelly_sand.res"))
		finish.set_shader_parameter("relief",preload("res://nature/gravelly_sand_surface.res"))
		finish.set_shader_parameter("rock",preload("res://nature/rock_face.res"))
		finish.set_shader_parameter("grain",preload("res://geology.res"))
	return finish

static func dress(model,wet,stone,frequency):
	model.material_override = material()
	model.set_instance_shader_parameter("moisture",wet)
	model.set_instance_shader_parameter("stones",stone)
	model.set_instance_shader_parameter("density",frequency)

static var gravel
static func pebble():
	if gravel: return gravel
	var source = SphereMesh.new()
	source.radial_segments = 7
	source.rings = 3
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for v in source.get_faces():
		var edge = 0.95+0.16*sin(v.x*16+v.y*8+v.z*13)
		st.add_vertex(v*Vector3(0.138,0.092,0.12)*edge)
	st.generate_normals()
	gravel = st.commit()
	return gravel

static func clod(index):
	if lumps.is_empty():
		for j in 4:
			var rng = RandomNumberGenerator.new()
			rng.seed = 411+j
			var st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var source = SphereMesh.new()
			source.radial_segments = 13
			source.rings = 7
			var shape = {}
			for v in source.get_faces():
				var key = v.snapped(Vector3.ONE*0.0001)
				if not shape.has(key):
					shape[key] = v*Vector3(0.132,0.125,0.117)*rng.randf_range(0.81,1.14)
				st.set_color(Color(0.87+0.12*v.y,0,0))
				st.add_vertex(shape[key])
			st.index()
			st.generate_normals()
			lumps.append(st.commit())
	return lumps[index%4]

# A rounded rectangular bed fills the hopper from its floor, with the crown
# and individual fragments in the same draw. Height is normalized to the rim.
static func bed(mix):
	if beds.has(mix): return beds[mix]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1612+mix
	for row in 17:
		for col in 15:
			var u = (col-7)/7.0
			var v = (row-8)/8.0
			var border = absf(u)==1 or absf(v)==1
			var h = 0.0 if border else crown(u,v)+rng.randf_range(-0.048,0.048)
			st.set_color(Color(0.92 if not border else 0.52,0,0))
			st.add_vertex(Vector3(u,h,v))
			if row and col:
				var i = row*15+col
				for id in [i-16,i-15,i,i-16,i,i-1]: st.add_index(id)
	st.generate_normals()
	var surface = st.commit()
	var top = surface.surface_get_arrays(0)
	top[Mesh.ARRAY_TANGENT] = null
	var points = top[Mesh.ARRAY_VERTEX]
	var axes = top[Mesh.ARRAY_NORMAL]
	var colors = top[Mesh.ARRAY_COLOR]
	var indices = top[Mesh.ARRAY_INDEX]
	var chunk = pebble().surface_get_arrays(0)
	for i in 43:
		var u = rng.randf_range(-0.76,0.76)
		var v = rng.randf_range(-0.78,0.78)
		var stone = i%4<mix
		var center = Vector3(u,crown(u,v)+(0.005 if stone else -0.014),v)
		var tint = Color(rng.randf_range(0.64,1.0),0,float(stone))
		var basis = Basis.from_euler(Vector3(rng.randf(),i*1.2,0.35))
		var size = rng.randf_range(1.74,2.86) if stone else rng.randf_range(0.64,1.35)
		for k in chunk[Mesh.ARRAY_VERTEX].size():
			indices.append(points.size())
			points.append(center+basis*chunk[Mesh.ARRAY_VERTEX][k]*size)
			axes.append(basis*chunk[Mesh.ARRAY_NORMAL][k])
			colors.append(tint)
	top[Mesh.ARRAY_VERTEX] = points
	top[Mesh.ARRAY_NORMAL] = axes
	top[Mesh.ARRAY_COLOR] = colors
	top[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,top)
	beds[mix] = mesh
	return mesh

static func crown(u,v):
	return 0.78+0.49*maxf(0.0,1.0-u*u-v*v)+0.048*sin(u*7+v*3)
