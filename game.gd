extends Node3D

const SPAWN = Vector3(0,0.55,4)
const SHOPS = ["매입소", "철물점", "빵집", "연구소", "승강기"]
const COLORS = ["e78735","347482","cc5255","7563aa","39445a"]
const LOOT = ["구리", "옛 동전", "수정", "금괴"]
const VALUES = [35, 65, 110, 300]
var terrain = preload("res://terrain.gd").new()
var player = CharacterBody3D.new()
var camera = Camera3D.new()
var lamp = OmniLight3D.new()
var tool = Node3D.new()
var shops = []
var hud = Label.new()
var hint = Label.new()
var notice = Label.new()
var bag = []
var cash = 0
var stamina = 100.0
var maximum = 100
var bread = 0
var drill = false
var lift = false
var checkpoint = null
var relic = false
var cooldown = 0.0
var timer = 0.0
var recall = 0.0
var rng = RandomNumberGenerator.new()

func box(parent, pos, size, tint, fixed=false):
	var mesh = BoxMesh.new()
	mesh.size = size
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	if parent == tool: obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = pos
	if fixed:
		var body = StaticBody3D.new()
		obj.add_child(body)
		var shape = CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		body.add_child(shape)
	return obj

func yard():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("3788ce")
	sky.sky_horizon_color = Color("9ae0fa")
	env.environment.sky.sky_material = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff4df")
	env.environment.ambient_light_energy = 0.32
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-32,0)
	sun.shadow_enabled = true
	sun.light_energy = 0.56
	add_child(sun)
	for side in [-1,1]:
		box(self,Vector3(side*13,0,0),Vector3(10,1,36),"80b451",true)
		box(self,Vector3(0,0,side*13),Vector3(16,1,10),"80b451",true)
		for j in range(-3,4):
			for p in [Vector3(side*16,0,j*5),Vector3(j*5,0,side*16)]:
				box(self,p+Vector3.UP,Vector3(0.6,3,0.6),"724635")
				for k in 3:
					var w = 3.8-k
					box(self,p+Vector3.UP*(2.8+k*1.25),Vector3(w,1.8,w),"327660" if k==0 else "53a265").rotate_y(j*0.74)
	for j in range(-9,10):
		box(self,Vector3(j,0.505,-7.64),Vector3(0.97,0.025,1.5),"d8b684" if j%2 else "cfaa78")
	for j in 90:
		var pos = Vector3((7.2+fmod(j*1.71,5.0))*(-1 if j%2 else 1),0.59,fmod(j*3.14,13.0)-6)
		for k in [-1,0,1]:
			box(self,pos+Vector3(k*0.1,0,0),Vector3(0.07,0.26,0.07),"4e913e").rotate_z(-0.42*k)
	for i in SHOPS.size():
		var p = Vector3((i-2)*4,0.5,-10)
		shops.append(p)
		box(self,p+Vector3.UP*1.4,Vector3(3.6,2.8,2.6),"f6dfae",true)
		box(self,p+Vector3(0,1.54,1.31),Vector3(2.9,1.5,0.1),"324057")
		box(self,p+Vector3(0,0.85,1.5),Vector3(3.2,0.2,0.6),"995435")
		box(self,p+Vector3.UP*2.95,Vector3(3.95,0.45,3.7),COLORS[i])
		for j in range(-4,5):
			box(self,p+Vector3(j*0.41,2.45,1.6),Vector3(0.41,0.25,1),COLORS[i] if j%2==0 else "fff2c4").rotate_x(0.21)
		var signboard = Label3D.new()
		signboard.text = SHOPS[i]
		signboard.font_size = 80
		signboard.pixel_size = 0.0055
		signboard.outline_size = 18
		add_child(signboard)
		signboard.position = p+Vector3(0,1.6,1.4)
	for i in range(-6,7,2):
		for side in [-1,1]:
			box(self,Vector3(side*6.95,0.8,i),Vector3(0.2,0.8,0.2),"b47343")
	box(self,Vector3(0,2,11),Vector3(7,3,5),"ffd69d",true)
	box(self,Vector3(0,4,11),Vector3(8,1,6),"b94a39")
	box(self,Vector3(0,1.7,8.47),Vector3(1.5,2.4,0.1),"704e43")

func label(node, pos, size):
	add_child(node)
	node.position = pos
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_constant_override("outline_size",7)
	node.add_theme_color_override("font_outline_color",Color("182636"))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready():
	add_child(terrain)
	yard()
	add_child(player)
	var col = CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = 0.32
	col.shape.height = 1.72
	col.position.y = 0.86
	player.add_child(col)
	player.floor_max_angle = 1.05
	player.floor_snap_length = 0.3
	player.position = SPAWN
	player.add_child(camera)
	camera.position.y = 1.52
	camera.rotation.x = -0.25
	camera.near = 0.04
	camera.add_child(lamp)
	lamp.omni_range = 6
	lamp.light_energy = 0.0
	camera.add_child(tool)
	tool.position = Vector3(0.47,-0.48,-0.68)
	tool.rotation.z = 0.28
	box(tool,Vector3.ZERO,Vector3(0.055,0.71,0.055),"b76c39")
	box(tool,Vector3(0,0.36,0),Vector3(0.23,0.24,0.055),"849ca8")
	box(tool,Vector3(0,0.49,0),Vector3(0.18,0.05,0.055),"dce9ed")
	label(hud,Vector2(28,24),22)
	label(hint,Vector2(0,605),21)
	label(notice,Vector2(0,105),25)
	for l in [hint,notice]:
		l.size.x = 1280
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.modulate = Color("ffdf88")
	var dot = Label.new()
	label(dot,Vector2(631,343),22)
	dot.text = "+"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	message("뒷마당에서 발밑을 파 보세요   ·   첫 목표  500원 모아 드릴 구매")

func message(s):
	notice.text = s
	timer = 3.5

func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseMotion:
		player.rotate_y(-event.relative.x*0.0025)
		camera.rotation.x = clamp(camera.rotation.x-event.relative.y*0.0025,-1.56,1.45)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E: trade(nearby())
			KEY_F:
				if bread > 0 and stamina < maximum:
					bread -= 1
					stamina = min(maximum,stamina+60)
				else: message("빵이 없거나 이미 체력이 가득 찼어요")

func nearby():
	for i in shops.size():
		if player.position.distance_to(shops[i]) < 3.4: return i
	return -1

func offer(i):
	match i:
		0: return "전부 판매  +%d원" % total()
		1: return "드릴 장착 완료" if drill else "전동 드릴  500원"
		2: return "빵 구매  50원  ·  체력 +60"
		3: return "최대 체력 +20  250원"
		4: return "최근 귀환 지점으로 이동" if lift else "승강기 개통  300원"
	return ""

func total():
	var sum = 0
	for index in bag: sum += VALUES[index]
	return sum

func pay(price):
	if cash < price:
		message("%d원이 더 필요해요" % (price-cash))
		return false
	cash -= price
	return true

func trade(i):
	match i:
		0:
			message("판매 완료   +%d원" % total())
			cash += total()
			bag.clear()
		1:
			if not drill and pay(500):
				drill = true
				for child in tool.get_children(): child.queue_free()
				box(tool,Vector3.ZERO,Vector3(0.25,0.28,0.48),"eca92d")
				box(tool,Vector3(0,0,-0.35),Vector3(0.15,0.15,0.3),"384858")
				message("전동 드릴 장착!  더 넓고 빠르게 채굴합니다")
		2:
			if pay(50):
				bread += 1
				message("빵을 샀어요   ·   F로 먹기")
		3:
			if pay(250):
				maximum += 20
				stamina += 20
				message("최대 체력 +20")
		4:
			if not lift:
				if pay(300):
					lift = true
					message("승강기 개통!   E로 다시 탑승")
			elif checkpoint != null:
				player.position = checkpoint
				player.velocity = Vector3.ZERO
			else: message("지하에서 R로 귀환하면 위치가 기록됩니다")

func dig(hit):
	var removed = terrain.excavate(hit,1.65 if drill else 1.17)
	if removed.is_empty():
		message("채굴 구역 끝입니다")
		return
	cooldown = (0.24 if drill else 0.49)*(2 if stamina<=0 else 1)
	stamina = max(0,stamina-5)
	var roll = rng.randf()
	var item = 3 if roll < 0.04 else (2 if roll < 0.25 else (1 if roll < 0.55 else 0))
	if bag.size()<10:
		bag.append(item)
		message("%s 발견   +%d원 상당" % [LOOT[item],VALUES[item]])
	else: message("가방이 가득 찼어요   ·   R로 귀환 후 매입소에서 판매")
	if hit.y <= -8 and not relic:
		relic = true
		cash += 300
		message("타임캡슐 발견!   ‘아래에서 기다릴게.’   ·   300원 획득")

func home():
	if player.position.y < -0.5: checkpoint = player.position
	player.position = Vector3(-8,0.56,-7.5)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0
	camera.rotation.x = -0.12
	stamina = maximum
	recall = 0
	message("무료 회복 완료   ·   E로 매입소에서 판매하세요")

func _physics_process(dt):
	lamp.light_energy = clamp(-player.position.y*0.35,0,0.86)
	timer -= dt
	if timer <= 0: notice.text = ""
	cooldown = max(0,cooldown-dt)
	tool.rotation.x = -0.65 - sin(min(1.0,cooldown/0.24)*PI)*0.85
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		hint.text = "클릭하여 계속하기"
		return
	var dir = Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var vel = player.basis*dir.normalized()*5
	player.velocity.x = vel.x
	player.velocity.z = vel.z
	if player.is_on_floor() and Input.is_key_pressed(KEY_SPACE): player.velocity.y = 6.5
	player.velocity.y -= 18*dt
	player.move_and_slide()
	player.position.x = clamp(player.position.x,-14,14)
	player.position.z = clamp(player.position.z,-14,14)
	if player.position.y < -24: home()
	recall = recall+dt if Input.is_key_pressed(KEY_R) else 0.0
	if recall >= 2: home()
	if cooldown<=0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var origin = camera.global_position
		var query = PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*4,1,[player.get_rid()])
		var hit = get_world_3d().direct_space_state.intersect_ray(query)
		if hit and hit.collider == terrain: dig(hit.position-hit.normal*0.35)
	elif cooldown<=0: stamina = min(maximum,stamina+dt*1.5)
	var i = nearby()
	hud.text = "깊이 %.1fm     가방 %d/10 (%d원)     소지금 %d원\n체력 %d/%d     빵 %d개     %s" % [max(0,0.5-player.position.y),bag.size(),total(),cash,stamina,maximum,bread,"전동 드릴" if drill else "삽"]
	hint.text = "WASD 이동    Space 점프    좌클릭 채굴    R 2초 귀환    F 빵 먹기    Esc 마우스 해제"
	if i>=0: hint.text = "[E]  "+SHOPS[i]+"   ·   "+offer(i)
	if recall>0: hint.text = "귀환 중   %d%%" % (recall*50)
