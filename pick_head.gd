extends RefCounted

# Forged head, from the broad chisel end to the point. Each section gives
# distance along the head, centre height, half-height and half-width.
const PROFILE = [
	[-0.284,0.408,0.004,0.055],[-0.274,0.416,0.008,0.053],[-0.246,0.435,0.014,0.044],
	[-0.192,0.464,0.021,0.031],[-0.132,0.487,0.026,0.024],[-0.064,0.504,0.043,0.035],
	[-0.052,0.505,0.052,0.047],[-0.039,0.506,0.055,0.052],
	[0.0,0.506,0.056,0.054],[0.039,0.506,0.055,0.052],[0.051,0.505,0.052,0.047],
	[0.062,0.503,0.044,0.033],[0.142,0.479,0.026,0.023],
	[0.198,0.45,0.019,0.017],[0.25,0.415,0.012,0.011],[0.325,0.347,0.001,0.001]
]
static var cached: ArrayMesh

static func build():
	if cached: return cached
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const SIDES = 16
	var previous = []
	for section in PROFILE:
		var ring = []
		for j in SIDES:
			var angle = TAU*(j+0.5)/SIDES
			# Broad flats with rounded corners at the eye, narrowing to a diamond point.
			var exponent = lerpf(0.51,1.32,smoothstep(0.06,0.32,section[0]))
			var y = signf(cos(angle))*pow(abs(cos(angle)),exponent)
			var z = signf(sin(angle))*pow(abs(sin(angle)),exponent)
			ring.append(Vector3(section[0],section[1]+y*section[2],z*section[3]))
		for j in SIDES:
			var k = (j+1)%SIDES
			if previous.is_empty():
				face(st,Vector3(section[0],section[1],0),ring[j],ring[k])
			else:
				face(st,previous[j],ring[j],ring[k])
				face(st,previous[j],ring[k],previous[k])
		previous = ring
	var tip = Vector3(PROFILE[-1][0],PROFILE[-1][1],0)
	for j in SIDES:
		face(st,tip,previous[(j+1)%SIDES],previous[j])
	st.generate_normals()
	st.generate_tangents()
	cached = st.commit()
	return cached

static func face(st,a,b,c):
	for v in [a,b,c]:
		st.set_uv(Vector2(0.5+v.x*1.41,0.55+(v.y-0.45)*1.85+v.z*1.2))
		st.add_vertex(v)
