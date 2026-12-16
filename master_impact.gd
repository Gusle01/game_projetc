extends MeshInstance3D

# Short fragments of a wave tangent to the struck face. The center stays clear.
static var shapes = {}
var life = 0.0
var direction = 1.0

static func wave(kind):
	if shapes.has(kind): return shapes[kind]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count = [6,4,3,10][kind]
	for i in count:
		for j in 12:
			for vertex in [0,1,2,2,1,3]:
				var t = (j+vertex%2)/12.0
				var a = TAU*(i+t*0.79)/count
				var width = (0.025+0.06*sin(PI*t)) if vertex<2 else 0.0
				var radius = 1.0-width
				if kind==0: radius *= 0.9+0.1*sin(t*PI)
				if kind==1: radius *= 1.0/(1+0.22*sin(t*PI))
				if kind==2: radius *= 0.66+0.34*t
				if kind==3: radius *= 0.78+0.22*sin(t*PI)
				st.add_vertex(Vector3(cos(a),0,sin(a))*radius)
	var built = st.commit()
	shapes[kind] = built
	return built

func start(hit,normal,kind,tint):
	mesh = wave(kind)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	position = hit+normal*0.38
	basis = Basis(Quaternion(Vector3.UP,normal.normalized()))
	direction = 4.0 if kind==2 else (-1.0 if kind==1 else 1.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint).lightened(0.22)
	material_override = mat
	_process(0)

func _process(dt):
	life = minf(1,life+dt/0.27)
	rotate_object_local(Vector3.UP,direction*dt)
	scale = Vector3.ONE*(0.24+0.87*(1-pow(1-life,2)))
	material_override.albedo_color.a = 0.76*(1-life*life)
	if life>=1: queue_free()
