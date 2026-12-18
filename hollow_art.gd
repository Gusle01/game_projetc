extends Node3D

var game
var streams = []
var fissure = Node3D.new()

func block(pos,size,color,glow=false):
	var b = game.box(self,pos,size,color)
	if glow:
		b.material_override.emission_enabled = true
		b.material_override.emission = Color(color)*0.7
	return b

func spire(pos,height,radius,color,hanging=false,glow=false):
	var cone = CylinderMesh.new()
	cone.radial_segments = 5
	cone.rings = 0
	cone.top_radius = radius if hanging else 0.01
	cone.bottom_radius = 0.01 if hanging else radius
	cone.height = height
	var b = block(pos,Vector3.ONE,color,glow)
	b.mesh = cone
	return b

func stream(x,hot):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://underground_pool.gdshader")
	mat.set_shader_parameter("hot",hot)
	mat.set_shader_parameter("quiet",game.tool.reduced)
	var pool = MeshInstance3D.new()
	pool.mesh = PlaneMesh.new()
	pool.mesh.size = Vector2(1.24,3.2)
	pool.material_override = mat
	add_child(pool)
	pool.position = Vector3(x,0.045,0)
	var fall = MeshInstance3D.new()
	fall.mesh = QuadMesh.new()
	fall.mesh.size = Vector2(0.86,3.2)
	var flow = ShaderMaterial.new()
	flow.shader = preload("res://cascade.gdshader")
	flow.set_shader_parameter("hot",hot)
	flow.set_shader_parameter("quiet",game.tool.reduced)
	streams.append_array([mat,flow])
	fall.material_override = flow
	add_child(fall)
	fall.position = Vector3(x,1.6,-1.44)
	block(Vector3(x,3.19,-1.55),Vector3(1.1,0.32,0.6),"402f39" if hot else "295268")
	for j in 7:
		block(Vector3(x+0.13*(j-3),0.07+0.04*(j%3),-1.31+0.12*(j%2)),Vector3(0.19,0.16,0.25),"ffe494" if hot else "adfaff",true).rotation.z = j*0.41

func build(owner_game,i,height,hue):
	game = owner_game
	add_child(fissure)
	for j in 8:
		var line = game.box(fissure,Vector3(-1.4+0.4*j,1.42,-2.43),Vector3(0.47,0.04,0.06),hue)
		line.rotation.z = 0.48 if j%2 else -0.48
		line.material_override.emission_enabled = true
		line.material_override.emission = Color(hue)*0.65
	var light = OmniLight3D.new()
	light.light_color = Color(hue)
	light.light_energy = 2.2
	light.omni_range = 5.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 10
	light.distance_fade_length = 4
	add_child(light)
	light.position = Vector3(0,2.18,0)
	for side in [-1,1]:
		var x = side*1.74
		match i:
			0:
				for j in 5:
					var h = 0.7+0.31*((j*3+side+1)%5)
					spire(Vector3(x+0.14*sin(j),height-1-h*0.5,j*0.5-1),h,0.29,"a5ccc4",true)
					spire(Vector3(x,h*0.32,j*0.5-1),h*0.68,0.25,"6ea19c")
			1,5:
				stream(x,i==5)
				for j in 5:
					spire(Vector3(x+side*0.54,0.28,j*0.56-1),0.7+0.22*(j%3),0.35,"473949" if i==5 else "2c6578")
			2:
				block(Vector3(side*0.49,0.11,0),Vector3(0.08,0.1,4.8),"88979c")
				for z in [-1,1]:
					block(Vector3(x,1.55,z),Vector3(0.26,3.1,0.28),"85523b")
					block(Vector3(side*1.37,2.63,z),Vector3(0.18,1.1,0.26),"bb7950").rotation.z = -side*0.79
					block(Vector3(x,1.9,z+0.17),Vector3(0.27,0.32,0.18),hue,true)
			3,6:
				for j in 5:
					var h = 1.1+0.52*((j*3)%5)
					var color = (["8759eb","5aa4ff","de88ff"] if i==3 else ["ffa728","ffd65d","ffe99d"])[j%3]
					var b = spire(Vector3(x,h*0.43,j*0.54-1),h,0.31,color,false,true)
					b.rotation.z = side*(0.28-0.13*j)
			4:
				for j in 6:
					block(Vector3(x,j*0.47+0.23,-1.22),Vector3(0.62,0.45,0.66),"637a78" if j%2 else "486463").rotation.y = 0.1*j*side
					block(Vector3(x,j*0.47+0.24,-0.84),Vector3(0.13,0.13,0.06),hue,true).rotation.z = PI/4
				block(Vector3(x,2.88,-1.22),Vector3(0.85,0.19,0.83),"83938c")
	if i==2:
		for z in [-1,1]: block(Vector3(0,3,z),Vector3(4.1,0.25,0.3),"905438")
		for j in 9: block(Vector3(0,0.04,j*0.5-2),Vector3(1.56,0.09,0.19),"55352b")
	if i==4:
		block(Vector3(0,3.1,-1.22),Vector3(3.85,0.36,0.66),"57706a")
		block(Vector3(0,2.94,-0.87),Vector3(0.4,0.4,0.12),hue,true).rotation.z = PI/4
