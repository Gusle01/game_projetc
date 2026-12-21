extends RefCounted

# Each row describes a horizontal cross section in chest-bone space.
const BIB = [
	[-0.18,0.17,0.158], [0.04,0.16,0.145], [0.16,0.145,0.165],
	[0.25,0.135,0.169], [0.383,0.111,0.135]
]
const STRAP = [
	[0.344,0.016,0.166], [0.385,0.016,0.144], [0.42,0.016,0.121],
	[0.47,0.016,0.083], [0.47,0.016,-0.009], [0.34,0.016,-0.099]
]

static func strip(st,rows,offset):
	var columns = 10
	for row in rows.size()-1:
		for col in columns:
			for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				var r = rows[row+corner.y]
				var u = float(col+corner.x)/columns
				var x = offset+(2*u-1)*r[1]
				st.set_uv(Vector2(u,r[0]))
				st.set_color(Color.WHITE if offset==0 else Color.BLACK)
				st.add_vertex(Vector3(x,r[0],r[2]-1.82*x*x))

static func attach(rig,tint):
	var mount = BoneAttachment3D.new()
	mount.name = "WorkApron"
	rig.add_child(mount)
	mount.bone_name = "Chest"
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	strip(st,BIB,0.0)
	for side in [-1,1]: strip(st,STRAP,side*0.088)
	st.index()
	st.generate_normals()
	var bib = MeshInstance3D.new()
	bib.mesh = st.commit()
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://apron.gdshader")
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("leather",preload("res://workshop/brown_leather.res").albedo_texture)
	bib.material_override = mat
	mount.add_child(bib)
