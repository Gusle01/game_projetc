extends Node3D

# The decorative belt begins beyond the playable shafts and village entrances.
const ROCKS = preload("res://nature/rock_moss_set_01.res")
const FERNS = preload("res://nature/fern_02.res")
const BARK = preload("res://nature/pine_bark.res")
const OUTCROP = preload("res://nature/outcrop.res")
var rng = RandomNumberGenerator.new()
var trees = []
var undergrowth = {}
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

	ridge()
	garden()
	var horizon = preload("res://highlands.gd").new()
	add_child(horizon)
	horizon.build()

# Keep the authored silhouettes outside the playable square. Place clusters
# with a separate seed so the existing fern and tree layout stays stable.
func ridge():
	var stone = ShaderMaterial.new()
	stone.shader = preload("res://outcrop.gdshader")
	stone.set_shader_parameter("cliff",preload("res://nature/rock_face.res"))
	stone.set_shader_parameter("surface",preload("res://nature/rock_face_surface.res"))
	stone.set_shader_parameter("noise_map",preload("res://geology.res"))
	rng.seed = 39948
	for i in 4:
		var axis = PI*0.5*i
		for j in 6:
			var pos = Vector3(j*6.2-15.5+rng.randf_range(-1.5,1.5),0.19,-rng.randf_range(18.4,19.7)).rotated(Vector3.UP,axis)
			var kind = (i+j)%2
			var block = plant(OUTCROP.get_item_mesh(kind),pos,rng.randf_range(0.59,1.0))
			block.material_override = stone
			var peak = plant(OUTCROP.get_item_mesh(2+kind),pos*1.43,rng.randf_range(1.28,2.18))
			peak.material_override = stone
			peak.rotation.x = rng.randf_range(-0.32,0.32)
			peak.scale.y *= 0.88
			peak.scale.x *= 1.25
			peak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var pebble = plant(OUTCROP.get_item_mesh(4),pos*Vector3(0.84,0,0.84)+Vector3.UP*0.43,rng.randf_range(0.32,0.78))
			pebble.material_override = stone

func plant(mesh,pos,s,moving=false):
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation.y = rng.randf_range(-PI,PI)
	node.scale = Vector3.ONE*s
	node.visibility_range_end = 43 if s>1.1 or moving else 27
	if pos.length()>19 or mesh.get_aabb().size.y<0.6:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not moving and mesh not in trees and pos.length()<19:
		undergrowth[node] = node.visibility_range_end
	if moving: town.weather.foliage.append(node)
	add_child(node)
	return node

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
	# Split the cylindrical UV seam and flare the roots into the soil.
	var rings = [0.0,0.35,1.2,4.5,8.0,10.8]
	var radii = [0.49,0.35,0.25,0.18,0.095,0.014]
	var offsets = []
	for j in 9: offsets.append(rng.randf())
	for row in rings.size():
		for j in 10:
			var unit = Vector3.RIGHT.rotated(Vector3.UP,TAU*j/9.0)
			var radius = radii[row]*(1.0+offsets[j%9]*(0.39 if row<2 else 0.09))
			st.set_normal(unit)
			st.set_color(Color(0.87,0.66,0.46,1.0)*(0.46 if row==0 else 0.91))
			st.set_uv(Vector2(j/9.0,-rings[row]*0.31))
			st.add_vertex(unit*radius+Vector3.UP*rings[row])
			if j>0 and row>0:
				var k = row*10+j
				for v in [k-11,k-1,k-10,k-10,k-1,k]: st.add_index(v)
	st.generate_tangents()
	st.set_material(BARK)
	var mesh = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var hue = Color(["365739","254637","426136"][index])
	for tier in 17:
		var t = tier/17.0
		var h = 2.46+t*8.67+0.31*index*(1.0-t)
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
	st.commit(mesh)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://spruce.gdshader")
	town.weather.canopies.append(mat)
	mat.set_shader_parameter("detail_map",preload("res://geology.res"))
	mesh.surface_set_material(1,mat)
	return mesh

# Shared mesh per planter. Thin double-sided petals and leaves keep the
# original planting footprint without adding a physics body or per-flower node.
func bloom(st,base,axis,width,color):
	var cross_axis = axis.cross(Vector3.UP).normalized()*width
	var mid = base+axis*0.6
	var tip = base+axis+Vector3.UP*0.014
	st.set_color(color.srgb_to_linear())
	for v in [base,mid+cross_axis,tip,tip,mid-cross_axis,base]:
		st.add_vertex(v)

func flowerbed():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 29:
		var p = Vector3(rng.randf_range(-0.44,0.44),0,rng.randf_range(-0.73,0.73))
		var top = p+Vector3(rng.randf_range(-0.07,0.07),rng.randf_range(0.19,0.48),rng.randf_range(-0.07,0.07))
		st.set_color(Color("557432").srgb_to_linear())
		for a in [Vector3.RIGHT,Vector3.BACK]:
			var e = a*0.006
			for v in [p-e,p+e,top+e,top+e,top-e,p-e]: st.add_vertex(v)
		for j in 6:
			var leaf = Vector3(0.16,0.13,0).rotated(Vector3.UP,j*2.4+i)
			bloom(st,p.lerp(top,j*0.11),leaf,0.035,Color("517538").lightened(0.02*j))
		var tint = Color(["fadb8b","da6b47","ffb324","fff6dc"][i%4])
		for j in 9:
			var dir = Vector3(0.087,0.02,0).rotated(Vector3.UP,j*TAU/9+i)
			bloom(st,top,dir,0.023,tint)
			bloom(st,top+Vector3.UP*0.016,dir*0.29,0.01,Color("a34a18"))
	st.generate_normals()
	var paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.84
	st.set_material(paint)
	return st.commit()

func garden():
	var g = town.game
	var bed = flowerbed()
	var post = CylinderMesh.new()
	post.radial_segments = 9
	post.rings = 0
	post.height = 0.86
	post.top_radius = 0.082
	post.bottom_radius = 0.112
	post.material = BARK.duplicate()
	post.material.vertex_color_use_as_albedo = false
	post.material.albedo_color = Color("ba9775")
	for side in [-1,1]:
		for z in range(-6,7,2):
			var peg = MeshInstance3D.new()
			peg.mesh = post
			peg.position = Vector3(side*6.95,0.87,z)
			peg.rotation.y = z
			add_child(peg)
			if z<6:
				g.box(self,Vector3(side*6.95,0.96,z+1),Vector3(0.12,0.14,2),"d49a55").material_override = g.WOOD
		for z in [-2,3,7]:
			var p = Vector3(side*8.5,0.5,z)
			g.box(self,p+Vector3.UP*0.2,Vector3(1.15,0.45,1.8),"ae664b").material_override = g.WOOD
			g.box(self,p+Vector3.UP*0.425,Vector3(1.04,0.018,1.68),"392516")
			var flowers = MeshInstance3D.new()
			flowers.mesh = bed
			flowers.position = p+Vector3.UP*0.43
			flowers.rotation.y = PI if z*side>0 else 0.0
			flowers.visibility_range_end = 24
			add_child(flowers)

func set_detail(quality):
	for node in undergrowth:
		node.visibility_range_end = minf(undergrowth[node],[10.0,16.0,43.0][quality])
