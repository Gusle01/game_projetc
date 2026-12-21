extends RefCounted

# Forged head, from the broad chisel end to the point. Each section gives
# distance along the head, centre height, half-height and half-width.
const PROFILE = [
	[-0.284,0.408,0.004,0.055],[-0.246,0.435,0.014,0.044],
	[-0.132,0.487,0.026,0.024],[-0.064,0.504,0.043,0.035],
	[-0.042,0.506,0.055,0.052],[0.042,0.506,0.055,0.052],
	[0.062,0.503,0.044,0.033],[0.142,0.479,0.026,0.023],
	[0.25,0.415,0.012,0.011],[0.325,0.347,0.001,0.001]
]
static var cached: ArrayMesh

static func build():
	if cached: return cached
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var previous = []
	for section in PROFILE:
		var ring = []
		for j in 8:
			var angle = TAU*(j+0.5)/8
			ring.append(Vector3(section[0],section[1]+cos(angle)*section[2],sin(angle)*section[3]))
		for j in 8:
			var k = (j+1)%8
			if previous.is_empty():
				face(st,Vector3(section[0],section[1],0),ring[j],ring[k])
			else:
				face(st,previous[j],ring[j],ring[k])
				face(st,previous[j],ring[k],previous[k])
		previous = ring
	st.generate_normals()
	st.generate_tangents()
	cached = st.commit()
	return cached

static func face(st,a,b,c):
	for v in [a,b,c]:
		st.set_uv(Vector2(0.5+v.x*1.41,0.55+(v.y-0.45)*1.85+v.z*1.2))
		st.add_vertex(v)
