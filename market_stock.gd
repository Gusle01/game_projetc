extends RefCounted

# Local shop coordinates. Group the entire display by shape, including small hardware.
enum { BOX, ROUND, TAPER, OVAL, BAR }
const BRASS = "d3a358"
const STEEL = "90989a"
const IRON = "343b3c"
const WOOD = "895131"
var groups = {}
var shapes = [BoxMesh.new(),CylinderMesh.new(),CylinderMesh.new(),SphereMesh.new(),null]

func piece(shape,p,size,color,axis=Basis.IDENTITY):
	if not groups.has(shape): groups[shape] = []
	var paint = Color(color).srgb_to_linear()
	# Alpha stores the surface finish. The shader renders everything opaque.
	paint.a = 1.0 if color in [BRASS,STEEL,IRON,"ba703e","596466"] else 0.0
	groups[shape].append([Transform3D(axis*Basis.from_scale(size),p),paint])

func disc(p,d,h,color,shape=ROUND):
	piece(shape,p,Vector3(d,h,d),color)

func rod(a,b,d,color):
	var axis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	piece(ROUND,(a+b)*0.5,Vector3(d,a.distance_to(b),d),color,axis)

func build(shop,id):
	for i in [ROUND,TAPER,OVAL]:
		shapes[i].radial_segments = 12
		shapes[i].rings = 5 if i==OVAL else 0
	shapes[TAPER].bottom_radius = 0.31
	if id==0: shapes[BAR] = shop.game.deposits.ingot()
	for side in [-1,1]:
		for level in 3:
			var y = [0.977,1.41,1.837][level]
			for j in 3:
				var p = Vector3(side*(0.69+j*0.29),y,1.03)
				var variant = (j+level+side+1)%3
				if level==2 and j==1: continue
				if (level+j+side+1)%5==1:
					books(p,variant+2)
				else:
					stock(id,p,variant)
		var counter = Vector3(side*0.99,0.956,1.61)
		piece(BOX,counter+Vector3.UP*0.014,Vector3(0.86,0.028,0.33),"573927")
		counter.y += 0.028
		if side<0:
			match id:
				0: balance(counter)
				1: toolbox(counter)
				2: rolling_pin(counter)
				3: books(counter,4)
				4: toolbox(counter)
		else:
			for j in 3: stock(id,counter+Vector3.RIGHT*(j-1)*0.28,j)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://stock.gdshader")
	mat.set_shader_parameter("grain",preload("res://geology.res"))
	for shape in groups:
		var entries = groups[shape]
		var batch = MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = shapes[shape]
		batch.instance_count = entries.size()
		for i in entries.size():
			batch.set_instance_transform(i,entries[i][0])
			batch.set_instance_color(i,entries[i][1])
		var display = MultiMeshInstance3D.new()
		display.name = "Stock%d"%shape
		display.multimesh = batch
		display.material_override = mat
		# The roof shades the stock. Keep these tiny parts out of the sun cascades.
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		display.visibility_range_end = 24
		shop.add_child(display)

func books(p,count):
	for i in count:
		var cover = ["663b32","304f4b","563930","343e50"][i]
		var axis = Basis(Vector3.UP,sin(i*5.0)*0.21)
		piece(BOX,p+Vector3.UP*0.036,Vector3(0.227,0.048,0.165),"dcc191",axis)
		for y in [0.006,0.066]:
			piece(BOX,p+Vector3.UP*y,Vector3(0.243,0.012,0.184),cover,axis)
		piece(BOX,p+axis*Vector3(-0.113,0.036,0),Vector3(0.018,0.068,0.18),cover,axis)
		p.y += 0.072

func stock(id,p,j):
	match id:
		0:
			for k in 1+j:
				piece(BAR,p+Vector3.UP*(0.037+0.074*k),Vector3(0.54,0.4,0.56),[BRASS,STEEL,"ba703e"][j],Basis(Vector3.UP,k*0.12))
		1:
			var h = 0.19+j*0.042
			disc(p+Vector3.UP*h*0.5,0.146,h,IRON)
			for y in [0.02,h-0.02]: disc(p+Vector3.UP*y,0.19,0.035,STEEL)
			for i in 4: disc(p+Vector3.UP*h*(0.26+i*0.15),0.162,0.012,BRASS if j==1 else "596466")
			disc(p+Vector3.UP*(h+0.02),0.08,0.04,IRON)
		2:
			piece(OVAL,p+Vector3.UP*0.078,Vector3(0.25,0.17,0.28),["ae602b","bf783a","944d23"][j])
			for i in [-1,0,1]:
				piece(OVAL,p+Vector3(i*0.054,0.16-abs(i)*0.01,0),Vector3(0.028,0.021,0.135),"e0ae6d",Basis(Vector3.UP,-0.32))
		3:
			var tint = ["39695a","8d4030","514869"][j]
			var h = 0.14+0.034*j
			disc(p+Vector3.UP*h*0.5,0.152,h,tint)
			disc(p+Vector3.UP*h*0.49,0.155,0.075,"ddc493")
			disc(p+Vector3.UP*h,0.153,0.117,tint,OVAL)
			disc(p+Vector3.UP*(h+0.061),0.064,0.092,tint)
			disc(p+Vector3.UP*(h+0.109),0.087,0.023,BRASS)
			disc(p+Vector3.UP*(h+0.133),0.056,0.027,WOOD)
		4:
			for y in [0.014,0.236]: disc(p+Vector3.UP*y,0.255,0.028,WOOD)
			for i in 10: disc(p+Vector3.UP*(0.038+i*0.0204),0.205 if i%2==0 else 0.19,0.0205,["b99462","af653d","838986"][j])
			disc(p+Vector3.UP*0.134,0.083,0.268,IRON)

func balance(p):
	disc(p+Vector3.UP*0.026,0.28,0.052,IRON)
	disc(p+Vector3.UP*0.064,0.183,0.028,BRASS)
	disc(p+Vector3.UP*0.32,0.038,0.50,BRASS)
	var pivot = p+Vector3.UP*0.52
	disc(pivot,0.091,0.091,BRASS,OVAL)
	for side in [-1,1]:
		var hook = pivot+Vector3(side*0.273,-0.026,0)
		rod(pivot,hook,0.023,BRASS)
		var pan = hook-Vector3.UP*0.299
		disc(pan,0.258,0.058,BRASS,TAPER)
		for i in 3:
			var rim = pan+Vector3(0,0.029,0.121).rotated(Vector3.UP,TAU*i/3)
			rod(hook,rim,0.005,"67553f")
		disc(pan+Vector3.UP*0.053,0.077,0.048,STEEL if side<0 else WOOD)

func toolbox(p):
	piece(BOX,p+Vector3.UP*0.092,Vector3(0.61,0.184,0.24),"773b28")
	for side in [-1,1]:
		var end = p+Vector3.RIGHT*side*0.277
		piece(BOX,end+Vector3.UP*0.18,Vector3(0.037,0.36,0.24),WOOD)
		for y in [0.04,0.14]:
			disc(end+Vector3(0,y,0.12),0.025,0.025,BRASS,OVAL)
	rod(p+Vector3(-0.31,0.324,0),p+Vector3(0.31,0.324,0),0.042,IRON)
	var head = p+Vector3(0.146,0.367,0.055)
	rod(p+Vector3(-0.14,0.13,0.055),head,0.043,"cb955b")
	piece(BOX,head,Vector3(0.083,0.226,0.087),STEEL,Basis(Vector3.BACK,0.7))

func rolling_pin(p):
	var center = p+Vector3.UP*0.068
	rod(center-Vector3.RIGHT*0.38,center+Vector3.RIGHT*0.38,0.052,WOOD)
	rod(center-Vector3.RIGHT*0.25,center+Vector3.RIGHT*0.25,0.136,"ce9256")
