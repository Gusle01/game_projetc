extends SubViewportContainer

const Loc = preload("res://locales.gd")
var menu
var time = 0.0
var pivot = Node3D.new()
var glow = OmniLight3D.new()
var billet
var sparks = []
var strikes = 0
const BEATS = [0.78,1.38,1.98]

func block(parent,pos,dimensions,tint,metal=0.65):
	var obj = MeshInstance3D.new()
	obj.mesh = BoxMesh.new()
	obj.mesh.size = dimensions
	obj.position = pos
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.metallic = metal
	mat.roughness = 0.41
	obj.material_override = mat
	parent.add_child(obj)
	return obj

func setup(m):
	menu = m
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(0,298)
	stretch = true
	var world = SubViewport.new()
	world.own_world_3d = true
	world.msaa_3d = Viewport.MSAA_2X
	add_child(world)
	var camera = Camera3D.new()
	world.add_child(camera)
	camera.position = Vector3(1.4,1.8,5.6)
	camera.look_at(Vector3(0,0.42,0))
	camera.fov = 29
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("101e25")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("8198b1")
	var key = DirectionalLight3D.new()
	world.add_child(key)
	key.rotation_degrees = Vector3(-50,-35,0)
	key.light_energy = 1.7
	key.shadow_enabled = true
	world.add_child(glow)
	glow.position = Vector3(0,0.35,0.63)
	glow.light_color = Color("ff731f")
	glow.omni_range = 2.5
	var art = menu.game.refinery.art
	art.drum(world,Vector3(0,-0.83,0),0.81,0.50,1.12,"3a4348")
	art.drum(world,Vector3(0,-0.44,0),0.51,0.66,0.17,"49515a")
	var horn = art.drum(world,Vector3(-1.62,-0.19,0),0.21,0.025,0.91,"8b99a1")
	horn.rotation.z = PI/2-0.14
	horn.scale.z = 2.1
	art.part(menu.game,world,Vector3(1.32,-0.13,0),Vector3(0.35,0.22,0.79),"627784")
	for n in 4:
		var rivet = art.drum(world,Vector3(-0.97+0.65*n,-0.21,0.525),0.04,0.038,0.042,"b79a6e")
		rivet.rotation.x = PI/2
	art.part(menu.game,world,Vector3(0,-0.22,0),Vector3(2.35,0.34,1.05),"647785")
	block(world,Vector3(0,-0.04,0),Vector3(2.39,0.08,1.07),"99a9b1")
	billet = block(world,Vector3(0,0.08,0),Vector3(1.32,0.16,0.35),"703e24")
	billet.material_override.emission_enabled = true
	world.add_child(pivot)
	pivot.position = Vector3(1.65,0.49,0)
	var handle = art.drum(pivot,Vector3(-0.7,0,0),0.078,0.062,2.1,"855232")
	handle.rotation.z = PI/2
	for n in 13:
		var grip = art.drum(pivot,Vector3(0.28-0.052*n,0,0),0.093,0.09,0.049,"342620")
		grip.rotation.z = PI/2
	for x in [-1.38,-1.29,0.34]:
		var ring = art.drum(pivot,Vector3(x,0,0),0.097,0.097,0.06,"c89452")
		ring.rotation.z = PI/2
	art.part(menu.game,pivot,Vector3(-1.65,0,0),Vector3(0.46,0.58,0.46),"475666")
	for y in [-0.29,0.29]:
		block(pivot,Vector3(-1.65,y,0),Vector3(0.42,0.08,0.42),"bbc5cf")
	for n in 36:
		var spark = block(world,Vector3.ZERO,Vector3(0.025,0.056,0.025),"ffbe54",0)
		spark.material_override.emission_enabled = true
		spark.material_override.emission = Color("ff7814")*4
		spark.hide()
		sparks.append(spark)
	menu.choice(Loc.t("건너뛰기"),menu.refresh)
	menu.info.text = Loc.t("금속을 가열해 날을 벼리는 중입니다.")

func _process(delta):
	if not is_visible_in_tree(): return
	time += delta
	if time>=2.75:
		menu.refresh()
		return
	if strikes<3 and time>=BEATS[strikes]:
		strikes += 1
		menu.game.sound.play("steel")
	var elapsed = time-BEATS[maxi(0,strikes-1)]
	var lift = smoothstep(0.0,0.33,elapsed) if strikes else 1.0
	if strikes<3: lift *= smoothstep(0.0,0.19,BEATS[strikes]-time)
	pivot.rotation.z = -0.81*lift
	var heat = smoothstep(0.0,0.67,time)*(1.0-smoothstep(1.98,2.75,time))
	billet.material_override.emission = Color(1,0.04+heat*0.15,0.008)*heat*1.85
	glow.light_energy = 5*heat
	billet.scale = Vector3(1+0.12*strikes,1-0.1*strikes,1)
	pivot.position.y = 0.33+0.16*billet.scale.y
	billet.position.y = 0.08*billet.scale.y
	for n in sparks.size():
		var spark = sparks[n]
		spark.visible = elapsed>=0 and elapsed<0.49
		if spark.visible:
			var angle = n*2.4+strikes
			var velocity = Vector3(cos(angle)*5,1.3+n%7*0.64,sin(angle)*2)
			spark.position = Vector3(0,0.16,0.23)+velocity*elapsed+Vector3.DOWN*10*elapsed*elapsed
			spark.rotation.z = -atan2(velocity.x,velocity.y-20*elapsed)
			spark.scale = Vector3.ONE*(1-elapsed*2)
