extends Node3D

# The decorative belt begins beyond the playable shafts and village entrances.
const ROCKS = preload("res://nature/rock_moss_set_01.res")
const FERNS = preload("res://nature/fern_02.res")
var rng = RandomNumberGenerator.new()
var trees = []
var town

func build(village):
	town = village
	rng.seed = 32179
	for i in 3: trees.append(spruce(i))
	for side in [-1,1]:
		for j in range(-5,6):
			var edge = j*3.15
			for strip in 2:
				var p = Vector3(side*rng.randf_range(15.2,17.7),0.28,edge+rng.randf_range(-0.7,0.7))
				if strip==1: p = Vector3(p.z,p.y,p.x)
				plant(trees[rng.randi_range(0,2)],p,rng.randf_range(0.69,1.28),true)
				var outer = Vector3(p.x,0,p.z).normalized()
				plant(trees[posmod(j,3)],p+outer*6.2+Vector3.UP*0.2,rng.randf_range(1.12,1.86))
				plant(ROCKS.get_item_mesh(rng.randi_range(0,5)),p+outer*4.0,rng.randf_range(2.2,3.9))
				if strip==0:
					var rock = Vector3(side*rng.randf_range(12.9,14.4),0.44,edge)
					plant(ROCKS.get_item_mesh(rng.randi_range(0,5)),rock,rng.randf_range(0.56,1.12))
					for n in 5:
						var fern = rock+Vector3(-side*rng.randf_range(0.6,2.5),0.055,rng.randf_range(-1.6,1.6))
						plant(FERNS.get_item_mesh(n%4),fern,rng.randf_range(1.3,2.4))
		for i in 20:
			var fern = Vector3(side*rng.randf_range(7.4,8.1),0.5,rng.randf_range(-6.0,6.5))
			plant(FERNS.get_item_mesh(i%4),fern,rng.randf_range(0.52,1.1))

func plant(mesh,pos,s,moving=false):
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation.y = rng.randf_range(-PI,PI)
	node.scale = Vector3.ONE*s
	node.visibility_range_end = 43 if s>1.1 or moving else 27
	if pos.length()>19 or mesh.get_aabb().size.y<0.6:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if moving: town.weather.foliage.append(node)
	add_child(node)

func tri(st,a,b,c,hue,side=0):
	st.set_color(hue)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(a)
	st.set_uv(Vector2(-1,0.56) if side<0 else Vector2(0,1))
	st.add_vertex(b)
	st.set_uv(Vector2(1,0.56) if side>0 else Vector2(0,1))
	st.add_vertex(c)

# Each tree is a single mesh. Offset tiers and split each drooping bough
# into overlapping sprays so the edge stays irregular when backlit.
func spruce(index):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in 9:
		var a = Vector3.RIGHT.rotated(Vector3.UP,TAU*j/9)*0.23
		var b = a.rotated(Vector3.UP,TAU/9)
		var bark = Color("543c29").darkened(rng.randf()*0.27).srgb_to_linear()
		tri(st,a,Vector3.UP*10.8,b,bark)
	var hue = Color(["365739","254637","426136"][index])
	for tier in 17:
		var t = tier/17.0
		var h = 1.58+t*9.55
		var span = (2.27+0.18*index)*pow(1.0-t,0.79)
		for k in 8:
			var radial = Vector3.RIGHT.rotated(Vector3.UP,tier*1.36+(k+rng.randf()*0.45)*TAU/8)
			var lateral = radial.cross(Vector3.UP)
			var base = Vector3.UP*(h+rng.randf_range(-0.23,0.23))
			var axis = radial*span*rng.randf_range(0.67,1.18)+Vector3.UP*(t*0.98-0.59)
			var green = hue.darkened(rng.randf_range(0.0,0.32)).srgb_to_linear()
			for j in 5:
				var f = j*0.16
				var start = base+axis*f
				var tip = start+axis*0.46+Vector3.UP*(0.12+0.12*t)
				for side in [-1,1]:
					var edge = start+axis*0.26+lateral*side*span*(0.27-f*0.21)*rng.randf_range(0.73,1.25)-Vector3.UP*rng.randf_range(0.09,0.39)*(1.0-t)
					var color = green*(0.56+f+rng.randf()*0.45)
					if side<0: tri(st,start,edge,tip,color,side)
					else: tri(st,start,tip,edge,color,side)
	st.generate_normals()
	var mesh = st.commit()
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://spruce.gdshader")
	mat.set_shader_parameter("detail_map",preload("res://geology.res"))
	mesh.surface_set_material(0,mat)
	return mesh
