extends RefCounted

# Quaternius Standard kit. The original module fronts face local +Z.
const KIT = preload("res://settlement/merchant_row.res")
const TRIM = ["1c625d","354961","9b3923","4b3f73","885124"]
const WALL = ["d5c299","9ca7b2","ffd397","bacbd9","dcac77"]
var town
var variants = {}
var glass_material
var blossoms
var lots = [Node3D.new(),Node3D.new()]
var attic_window = Node3D.new()

func piece(parent,key,pos,scale=Vector3.ONE,yaw=0.0,tint="ffffff"):
	var mesh = KIT.get_item_mesh(KIT.find_item_by_name(key))
	var obj = MeshInstance3D.new()
	obj.name = key
	obj.mesh = mesh
	obj.transform = Transform3D(Basis(Vector3.UP,yaw),pos).scaled_local(scale)
	for i in mesh.get_surface_count():
		var source = mesh.surface_get_material(i)
		var glass = source.resource_name=="MI_WindowGlass"
		if source.resource_name=="MI_Vine":
			if not variants.has(source):
				var vine = source.duplicate()
				vine.albedo_color = Color("629442")
				variants[source] = vine
			obj.set_surface_override_material(i,variants[source])
			continue
		if not glass and (tint=="ffffff" or source.resource_name not in ["MI_Plaster","MI_WoodTrim_Wear","MI_RoundTiles","MI_UnevenBrick"]): continue
		var id = [source,"glass" if glass else tint]
		if not variants.has(id):
			var mat = source.duplicate()
			if glass:
				glass_material = mat
			else:
				mat.albedo_color = Color(tint)
			variants[id] = mat
		obj.set_surface_override_material(i,variants[id])
	parent.add_child(obj)
	return obj

func beam(parent,pos,size):
	var obj = town.game.box(parent,pos,size,"ffffff")
	obj.material_override = town.game.WOOD
	return obj

func flowers(parent,pos,size,yaw=0.0):
	var display = MeshInstance3D.new()
	display.mesh = blossoms
	display.transform = Transform3D(Basis(Vector3.UP,yaw),pos).scaled_local(size)
	display.visibility_range_end = 21.0
	parent.add_child(display)

func lodge():
	var home = Node3D.new()
	town.add_child(home)
	home.name = "MinersLodge"
	home.position = Vector3(0,0.5,11)
	home.rotation.y = PI
	for lot in lots: home.add_child(lot)
	home.add_child(attic_window)
	# Ground floor fits the existing 7 x 5 m collision volume.
	for side in [-1,1]:
		var front = 0 if side==1 else PI
		for j in 4:
			piece(home,"Wall_UnevenBrick_Straight",Vector3((j-1.5)*1.75,0,side*2.535),Vector3(0.875,1,0.65),front,"e2d5bd")
		piece(home,"Roof_Front_Brick6",Vector3(0,2.98,side*2.59),Vector3(1.12,0.72,0.7),front,"edd5a4")
		var upper = attic_window if side==1 else home
		piece(upper,"Window_Thin_Round1",Vector3(0,2.74,side*2.89),Vector3(1.09,0.91,0.68),front)
		piece(upper,"WindowShutters_Thin_Round_Open",Vector3(0,2.74,side*2.89),Vector3(1.1,0.91,0.68),front,"7daaa2")
		for j in [-1,0,1]:
			var center = Vector3(side*3.53,0,j*1.67)
			var yaw = side*PI/2
			piece(home,"Wall_UnevenBrick_Straight",center,Vector3(0.84,1,0.62),yaw,"e2d5bd")
			if j!=0:
				var win = center+Vector3(side*0.09,0,0)
				piece(home,"Window_Thin_Round1",win,Vector3(1.1,1,0.7),yaw)
				piece(home,"WindowShutters_Thin_Round_Open",win,Vector3(1,1,0.65),yaw,"72a697")
		for z in [-2.5,2.5]:
			piece(home,"Corner_Exterior_Brick",Vector3(side*3.49,0,z),Vector3(0.86,1,0.86),atan2(side,z/2.5)-PI/4)
		var base = Vector3(side*2.15,-0.02,2.65)
		piece(home,"Window_Wide_Round1",base,Vector3(1.01,0.98,0.75))
		piece(home,"WindowShutters_Wide_Round_Open",base,Vector3(1.04,0.98,0.77),0,"62968b")
		beam(home,Vector3(side*2.15,0.93,2.77),Vector3(1.72,0.13,0.39))
		piece(home,"Prop_Vine1" if side==1 else "Prop_Vine2",Vector3(side*3.27,2.92,2.91),Vector3(0.67,0.8,0.54))
		beam(home,Vector3(side*1.09,1.28,2.89),Vector3(0.15,2.56,0.19))
		beam(home,Vector3(side*0.91,2.13,2.94),Vector3(0.13,0.62,0.16)).rotation.z = side*0.78
		piece(home,"Roof_Dormer_RoundTile",Vector3(side*1.26,3.99,0.54),Vector3(0.87,0.66,0.87),0 if side==1 else PI,"b5ac9b")
		town.fixture(town.SCONCE,Vector3(side*1.09,2.13,7.88),Vector3.ONE,PI)
		town.lantern(Vector3(side*1.42,2.56,7.44))
	piece(home,"Roof_RoundTiles_6x8",Vector3(0,3.13,0),Vector3(1.055,0.69,0.685),0,"b0a196")
	piece(home,"Prop_Chimney2",Vector3(-1.62,4.17,-1.31),Vector3(0.81,0.87,0.81))
	piece(home,"DoorFrame_Round_Brick",Vector3(0,0,2.61),Vector3(1.27,0.95,1))
	town.fixture(town.ENTRY,Vector3(-0.037,0.5,8.28),Vector3(0.83,0.81,0.92),PI)
	beam(home,Vector3(0,2.58,3.31),Vector3(2.68,0.51,0.19))
	var porch = beam(home,Vector3(0,2.92,3.06),Vector3(2.94,0.16,1.27))
	porch.material_override = town.game.SLATE
	porch.rotation.x = 0.23
	for j in 2:
		piece(home,"Floor_Brick",Vector3(0,0.018,3.12+j*1.17),Vector3(1.18,1,0.59))
		for side in [-1,1]:
			beam(home,Vector3(side*1.17,0.048,3.12+j*1.17),Vector3(0.09,0.08,1.17))
	for side in [-1,1]:
		var bed = Vector3(side*2.18,0.69,2.93)
		beam(home,bed,Vector3(1.6,0.32,0.4))
		for x in [-0.57,0.57]:
			town.game.box(home,bed+Vector3(x,0,0),Vector3(0.065,0.35,0.42),"292d2c")
		flowers(home,bed+Vector3.UP*0.16,Vector3(0.33,0.76,0.95),PI/2)
	var bounce = OmniLight3D.new()
	home.add_child(bounce)
	bounce.position = Vector3(0,2.5,4.66)
	bounce.light_color = Color("ffe9c8")
	bounce.omni_range = 6.8
	town.fill_lights.append(bounce)
	piece(lots[1],"Prop_Wagon",Vector3(5.26,0,0.85),Vector3.ONE*0.76,-0.41)
	for i in 3:
		piece(lots[0],"Prop_Crate",Vector3(-4.44-(i%2)*0.78,0.74*int(i/2.0),2.06),Vector3.ONE*0.7,i*0.13)

func loft(i):
	var p = town.game.shops[i]
	var hall = Node3D.new()
	hall.name = "ShopLoft%d" % i
	town.add_child(hall)
	hall.position = p+Vector3(0,3.25,0.2)
	beam(hall,Vector3(0,0.62,0),Vector3(3.76,1.36,3.48))
	for side in [-1,1]:
		piece(hall,"Wall_Plaster_Straight",Vector3(0,0,side*1.83),Vector3(1.92,0.43,0.38),0 if side==1 else PI,WALL[i])
		piece(hall,"Wall_Plaster_WoodGrid",Vector3(side*1.92,0,0),Vector3(1.83,0.43,0.36),side*PI/2,WALL[i])
		var base = Vector3(side*0.88,-0.39,1.91)
		piece(hall,"Window_Wide_Flat1",base,Vector3(0.74,0.63,0.53))
		piece(hall,"WindowShutters_Wide_Flat_Open",base,Vector3(0.66,0.63,0.54),0,TRIM[i])
		piece(hall,"Balcony_Cross_Straight",Vector3(side*0.92,0.0,1.82),Vector3(0.92,0.46,0.51))
	beam(hall,Vector3(0,0.025,2.05),Vector3(3.83,0.12,0.72))

func facade(i,p):
	var shop = Node3D.new()
	town.add_child(shop)
	shop.position = p
	for side in [-1,1]:
		piece(shop,"Wall_UnevenBrick_Straight",Vector3(side*1.83,0,-0.3),Vector3(1.02,0.94,0.38),side*PI/2,WALL[i])
		piece(shop,"Wall_Plaster_WoodGrid",Vector3(side*0.91,0,-1.36),Vector3(0.91,0.96,0.55),PI,WALL[i])
		beam(shop,Vector3(side*1.61,0.4,1.865),Vector3(0.15,0.79,0.16))
		beam(shop,Vector3(side*1.65,2.22,1.93),Vector3(0.09,0.69,0.11)).rotation.x = 0.75
		if i in [0,2,3] and side==1:
			piece(shop,"Prop_Vine2",Vector3(side*1.66,2.34,2.05),Vector3(0.51,0.5,0.5))
	for j in [-1,0,1]:
		piece(shop,"Wall_UnevenBrick_Straight",Vector3(j*1.04,0,1.81),Vector3(0.52,0.25,0.38),0,WALL[i])
	beam(shop,Vector3(0,0.09,1.845),Vector3(3.21,0.14,0.12))
	beam(shop,Vector3(0,0.775,1.86),Vector3(3.36,0.104,0.16))
	for j in [-1,1]:
		beam(shop,Vector3(j*0.53,0.44,1.84),Vector3(0.068,0.62,0.08))
	var board = town.game.box(shop,Vector3(0,2.96,2.07),Vector3(2.59,0.53,0.09),TRIM[i])
	board.material_override.roughness = 0.74
	for y in [2.702,3.218]:
		town.game.box(shop,Vector3(0,y,2.13),Vector3(2.68,0.035,0.04),"dea959")
	for side in [-1,1]:
		town.game.box(shop,Vector3(side*1.19,2.96,2.13),Vector3(0.088,0.088,0.045),"ffdb82").rotation.z = PI/4
	# Repeated static timbers share the original textured wood material.
	var beams = []
	for item in shop.get_children():
		if item is MeshInstance3D and item.mesh is BoxMesh and item.material_override==town.game.WOOD:
			beams.append(item)
	if beams.size()>1:
		var group = MultiMeshInstance3D.new()
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = BoxMesh.new()
		batch.instance_count = beams.size()
		for j in beams.size():
			var beam_node = beams[j]
			batch.set_instance_transform(j,beam_node.transform.scaled_local(beam_node.mesh.size))
			beam_node.free()
		group.material_override = town.game.WOOD
		group.multimesh = batch
		shop.add_child(group)
	awning(shop,i)
	if i in [0,4]:
		piece(shop,"Prop_Crate",Vector3(-2.36 if i==0 else 2.36,0.03,1.91),Vector3.ONE*0.72,0.26)

# Continuous canvas with a rounded hanging hem. One surface per shop.
func awning(parent,i):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var hue = Color(TRIM[i]).lightened(0.09)
	for stripe in 13:
		var color = hue if stripe%2==0 else Color("e7ca98")
		if i in [1,4] and stripe%2: color = hue.lightened(0.11)
		st.set_color(color.srgb_to_linear())
		for j in 5:
			var x = -1.88+(stripe+j*0.2)*3.76/13
			var dx = 3.76/65
			var a = Vector3(x,2.67,1.87)
			var b = Vector3(x,2.42,2.48)
			var c = Vector3(x,2.32-0.072*sin(PI*j/5),2.5)
			var d = Vector3(x+dx,2.32-0.072*sin(PI*(j+1)/5),2.5)
			var step = Vector3.RIGHT*dx
			for v in [a,a+step,b,b,a+step,b+step,b,b+step,c,c,b+step,d]:
				st.add_vertex(v)
	st.generate_normals()
	var cloth = StandardMaterial3D.new()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.94
	st.set_material(cloth)
	var obj = MeshInstance3D.new()
	obj.mesh = st.commit()
	parent.add_child(obj)

func attic(base):
	attic_window.hide()
	base.position = Vector3(0,3.65,8.08)
	base.rotation.y = PI
	beam(base,Vector3(0,0,0.08),Vector3(3.66,0.19,1.37))
	for side in [-1,1]:
		piece(base,"Window_Wide_Flat1",Vector3(side*0.67,-0.66,0.15),Vector3(0.76,0.92,0.68))
		piece(base,"Balcony_Cross_Straight",Vector3(side*0.86,0.05,0.11),Vector3(0.86,0.63,0.55))
		piece(base,"Balcony_Cross_Straight",Vector3(side*1.18,0.05,0.24),Vector3(0.43,0.63,0.55),side*PI/2)
		beam(base,Vector3(side*1.41,0.86,0.3),Vector3(0.12,1.71,0.13))
		beam(base,Vector3(side*0.86,1.8,0.08),Vector3(1.92,0.16,1.37)).rotation.z = -side*0.39

func works(base,i):
	lots[i].hide()
	for side in [-1,1]:
		piece(base,"Wall_UnevenBrick_Straight",Vector3(0,0,side*1.41),Vector3(1.69,0.65,0.55),0 if side==1 else PI)
		piece(base,"Wall_UnevenBrick_Straight",Vector3(side*1.7,0,0),Vector3(1.44,0.65,0.54),side*PI/2)
		beam(base,Vector3(side*1.56,1.02,-1.48),Vector3(0.21,2.04,0.16))
		beam(base,Vector3(0,2.76,side*0.8),Vector3(3.88,0.13,1.8)).rotation.x = side*0.23
	beam(base,Vector3(0,0.18,-1.46),Vector3(3.48,0.35,0.24))
	beam(base,Vector3(0,2.03,-1.52),Vector3(3.78,0.08,0.12))
	if i==1:
		for j in 2:
			piece(base,"Prop_Chimney" if j==0 else "Prop_Chimney2",Vector3(-0.61+j*1.22,2.5,0),Vector3(0.97,0.58+0.26*j,1))
