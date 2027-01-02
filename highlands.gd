extends MeshInstance3D

# The player can reach +/-14 on each axis. Start inside the fixed ground
# border, below its surface, then climb away from the square into two ridges.
const SECTORS = 288
const STEPS = 42
var noise = FastNoiseLite.new()

func height_at(p):
	var r = p.length()
	var bank = smoothstep(14.3,22.0,maxf(absf(p.x),absf(p.y)))
	var hills = noise.get_noise_2dv(p)
	var crags = 1.0-absf(noise.get_noise_2dv(p*1.65))
	var foothill = smoothstep(20.0,33.0,r)*(1.0-smoothstep(33.0,47.0,r))
	var peak = smoothstep(34.0,58.0,r)*(1.0-smoothstep(59.0,64.0,r))
	return 0.38+bank*(2.1+2.3*hills+crags)+foothill*(5.6+5.5*hills)+peak*(22.0+16.0*hills+6.5*crags)

func build():
	noise.seed = 8618
	noise.frequency = 0.029
	noise.fractal_octaves = 5
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in STEPS+1:
		for j in SECTORS:
			var dir = Vector2.RIGHT.rotated(TAU*j/SECTORS)
			var inner = 14.25/maxf(absf(dir.x),absf(dir.y))
			var p = dir*lerpf(inner,64.0,float(row)/STEPS)
			var y = height_at(p)
			st.set_color(Color(smoothstep(22,60,p.length()),smoothstep(15,36,y),0))
			st.add_vertex(Vector3(p.x,y,p.y))
			if row>0:
				var a = (row-1)*SECTORS+j
				var b = (row-1)*SECTORS+(j+1)%SECTORS
				for k in [a,a+SECTORS,b,b,a+SECTORS,b+SECTORS]: st.add_index(k)
	st.generate_normals()
	mesh = st.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://highlands.gdshader")
	mat.set_shader_parameter("rock",preload("res://nature/rock_face.res"))
	mat.set_shader_parameter("soil",preload("res://nature/forest_floor.res"))
	material_override = mat
	forest()

# One draw for the middle-distance treeline. Each tier shares its trunk axis.
func forest():
	var rng = RandomNumberGenerator.new()
	rng.seed = 7048
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for tier in 6:
		var h = tier*0.98
		var ring = []
		for j in 9:
			var limb = Vector3(1.73-0.19*tier,0,0).rotated(Vector3.UP,TAU*j/9)
			ring.append(limb*rng.randf_range(0.78,1.18)+Vector3.UP*(h+rng.randf()*0.53))
		for j in 9:
			st.set_color(Color("203d34").lightened(0.012*tier).srgb_to_linear())
			st.add_vertex(ring[j])
			st.add_vertex(ring[(j+1)%9])
			st.add_vertex(Vector3.UP*(h+3.35))
	st.generate_normals()
	var paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 1.0
	st.set_material(paint)
	var line = MultiMeshInstance3D.new()
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = st.commit()
	batch.instance_count = 390
	for i in batch.instance_count:
		var p = Vector2.RIGHT.rotated(i*2.4)*rng.randf_range(26.0,41.0)
		var size = rng.randf_range(0.54,1.17)
		var origin = Vector3(p.x,height_at(p)-1.3,p.y)
		batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,i).scaled(Vector3.ONE*size),origin))
	line.multimesh = batch
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
