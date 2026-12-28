extends MultiMeshInstance3D

var ground
var density = 1.0
var office_built = false
var roots = []
var terrain_cells = []

func build(terrain,weather):
	ground = terrain
	var rng = RandomNumberGenerator.new()
	rng.seed = 17046
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://grass.gdshader")
	weather.grass = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = tuft(rng,mat)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var patches = FastNoiseLite.new()
	patches.frequency = 0.58
	for i in 5700:
		var x = rng.randf_range(-13.3,13.3)
		var z = rng.randf_range(-5.43,7.1)
		var edge = absf(x+0.32*sin(z*0.74))
		if edge<1.03 or (z>5.9 and absf(x)<3.7): continue
		var patch_density = patches.get_noise_2d(x,z)
		var outer = absf(x)>6.55
		if not outer and patch_density<rng.randf_range(-0.52,0.27): continue
		var size = rng.randf_range(0.65,1.46)*(1.0+0.6*patch_density)
		size *= 1.17 if outer else 0.26+0.47*smoothstep(1.1,5.9,edge)
		var pose = Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),Vector3(x,0.485,z))
		roots.append(pose)
		terrain_cells.append(Vector3i(roundi(x),0,roundi(z)))
	multimesh.instance_count = roots.size()
	ground.surface_changed.connect(refresh)
	refresh()

# Exclude the sloping lip as well as the open cell, including on save load.
func refresh():
	var count = 0
	var cleared = {}
	for x in range(-6,7):
		for z in range(-6,7):
			if ground.solid(Vector3i(x,0,z)): continue
			for i in range(x-1,x+2):
				for j in range(z-1,z+2):
					cleared[Vector3i(i,0,j)] = true
	for i in roots.size():
		if cleared.has(terrain_cells[i]): continue
		if office_built and roots[i].origin.x>7.7 and absf(roots[i].origin.z-4.6)<1.85: continue
		multimesh.set_instance_transform(count,roots[i])
		count += 1
	multimesh.visible_instance_count = roundi(count*density)

func tuft(rng,mat):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for j in 13:
		var out = Vector3.RIGHT.rotated(Vector3.UP,2.4*j)
		var span = out.cross(Vector3.UP)*rng.randf_range(0.008,0.019)
		var foot = out*rng.randf_range(0.012,0.12)
		var height = rng.randf_range(0.15,0.39)
		var lean = out*rng.randf_range(0.045,0.22)
		var mid = foot+Vector3.UP*height*0.62+lean*0.24
		var tip = foot+Vector3.UP*height+lean
		st.set_normal((Vector3.UP+out*0.45).normalized())
		st.set_color(Color(rng.randf(),0,0))
		for v in [foot-span,foot+span,mid+span*0.68,mid+span*0.68,mid-span*0.68,foot-span,mid-span*0.68,mid+span*0.68,tip]:
			st.set_uv(Vector2(0,v.y/height))
			st.add_vertex(v)
	st.index()
	return st.commit()
