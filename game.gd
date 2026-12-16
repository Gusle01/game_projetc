extends Node3D

const SPAWN = Vector3(0,0.55,4)
const SHOPS = ["매입소", "철물점", "빵집", "연구소", "승강기"]
const COLORS = ["e78735","347482","cc5255","7563aa","39445a"]
const Catalog = preload("res://catalog.gd")
const LOOT = Catalog.NAMES
const VALUES = Catalog.VALUES
var lodge = preload("res://homestead.gd").new()
var guide = preload("res://guide.gd").new()
var progress = preload("res://progression.gd").new()
var terrain = preload("res://terrain.gd").new()
var player = CharacterBody3D.new()
var camera = Camera3D.new()
var lamp = OmniLight3D.new()
var tool = preload("res://equipment.gd").new()
var village = preload("res://village.gd").new()
var day_time = 0.4
const DAY_SECONDS = 720.0
var shops = []
var hud = preload("res://hud.gd").new()
var hint = Label.new()
var notice = Label.new()
var bag = []
var cash = 0
var stamina = 100.0
var maximum = 100
var bread = 0
const TOOLS = ["나무 삽","강철 삽","전동 드릴","태양 드릴"]
const RADII = [1.17,1.35,1.65,1.94]
const DELAYS = [0.49,0.36,0.24,0.18]
const COSTS = [5,3,5,4]
var drill = false
var steel = false
var equipped = 0
var solved = false
var rewarded = false
var sensitivity = 1.0
var resumed = false
var started = false
var dot = Label.new()
var lift = false
var checkpoint = null
var deepest = null
var express = false
var relic = false
var cooldown = 0.0
var timer = 0.0
var recall = 0.0
const SaveData = preload("res://save_data.gd")
var save_path = "user://yard_v8.save"
var discovered = {}
var expedition = preload("res://expedition.gd").new()
var deposits = preload("res://deposits.gd").new()
var menu = preload("res://menu.gd").new()
var sound = preload("res://sound.gd").new()
var capacity = 10
var autosave = 0.0
var swing = 0.0
var release_to_dig = false
var lighting_timer = 0.0
var pickup_timer = 0.0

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
	sky.ground_horizon_color = Color("a8dced")
	sky.ground_bottom_color = Color("83ab90")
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
				village.pine(self,p,j)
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
		box(self,p+Vector3(0,0.85,1.5),Vector3(3.2,0.2,0.6),"995435",true)
		box(self,p+Vector3.UP*2.95,Vector3(3.95,0.45,3.7),COLORS[i])
		for side in [-1,1]:
			box(self,p+Vector3(side*1.65,1.35,1.32),Vector3(0.21,2.7,0.22),COLORS[i])
			box(self,p+Vector3(0,3.45,side*0.93),Vector3(4.0,0.22,2.15),COLORS[i]).rotate_x(side*0.42)
			box(self,p+Vector3(side*1.29,1.93,1.48),Vector3(0.18,0.32,0.2),"ffcf69")
		box(self,p+Vector3(1.18,3.85,-0.34),Vector3(0.5,1.1,0.6),"8a5741")
		for j in range(-4,5):
			box(self,p+Vector3(j*0.41,2.45,1.6),Vector3(0.41,0.25,1),COLORS[i] if j%2==0 else "fff2c4").rotate_x(0.21)
		var signboard = Label3D.new()
		signboard.text = SHOPS[i]
		signboard.font_size = 75
		signboard.pixel_size = 0.0055
		signboard.outline_size = 18
		add_child(signboard)
		signboard.position = p+Vector3(0,2.98,2.12)
		keeper(p+Vector3(0,0,1.54),i)
	for i in range(-6,7,2):
		for side in [-1,1]:
			box(self,Vector3(side*6.95,0.8,i),Vector3(0.2,0.8,0.2),"b47343")
	for side in [-1,1]:
		for z in [-2,3,7]:
			var p = Vector3(side*8.5,0.5,z)
			box(self,p+Vector3.UP*0.2,Vector3(1.15,0.45,1.8),"ae664b")
			for j in 6:
				var stem = p+Vector3((j%2)*0.5-0.25,0.62,(floor(j/2.0)-1)*0.52)
				box(self,stem,Vector3(0.09,0.4,0.09),"3d7946")
				box(self,stem+Vector3.UP*0.24,Vector3(0.28,0.28,0.28),"ffba36" if j%2 else "ed6471").rotate_y(j)
		for z in range(-6,6,2):
			box(self,Vector3(side*6.95,0.96,z+1),Vector3(0.12,0.14,2),"d49a55")
	box(self,Vector3(0,2,11),Vector3(7,3,5),"ffd69d",true)
	add_child(village)
	village.build(env.environment,sun)
	box(self,Vector3(0,1.7,8.47),Vector3(1.5,2.4,0.1),"704e43")

func keeper(p,i):
	var skin = ["f3bc8a","c98562","f9c386","e2ac7e","ae704b"][i]
	box(self,p+Vector3.UP*1.16,Vector3(0.62,0.55,0.36),COLORS[i])
	box(self,p+Vector3.UP*1.65,Vector3(0.54,0.5,0.44),skin)
	box(self,p+Vector3.UP*1.96,Vector3(0.63,0.17,0.54),COLORS[i])
	box(self,p+Vector3(0,1.88,0.17),Vector3(0.73,0.05,0.57),"ffda89")
	for side in [-1,1]:
		box(self,p+Vector3(0.12*side,1.68,0.23),Vector3(0.052,0.074,0.02),"2a2230")
		box(self,p+Vector3(0.4*side,1.08,0.12),Vector3(0.2,0.2,0.25),skin)
	box(self,p+Vector3(0,1.54,0.23),Vector3(0.13,0.03,0.02),"8c493b")
	if i==3:
		for side in [-1,1]:
			box(self,p+Vector3(0.12*side,1.68,0.25),Vector3(0.2,0.15,0.02),"486080")

func label(node, pos, size):
	add_child(node)
	node.position = pos
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_constant_override("outline_size",7)
	node.add_theme_color_override("font_outline_color",Color("182636"))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready():
	get_tree().auto_accept_quit = false
	add_child(terrain)
	add_child(deposits)
	add_child(expedition)
	add_child(sound)
	add_child(menu)
	add_child(guide)
	add_child(lodge)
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
	equip(0)
	add_child(hud)
	label(hint,Vector2(0,654),18)
	label(notice,Vector2(0,137),23)
	for l in [hint,notice]:
		l.size.x = 1280
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.modulate = Color("ffdf88")
	label(dot,Vector2(631,343),22)
	dot.text = "+"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	message("첫 목표   ·   발굴한 물건으로 내 장비 마련하기")

	resumed = SaveData.restore(self)
	if not resumed:
		deposits.generate(randi())
	progress.setup(self)
	expedition.generate()
	guide.setup()
	lodge.setup(self)
	tool.visible = not lodge.inside
	village.update(day_time)
	started = get_tree().current_scene != self
	if not started: menu.show_page(-3)

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if started: SaveData.write(self)
		get_tree().paused = true
		if not sound.muted: sound.toggle()
		# Let the audio thread release active playbacks before tearing down the scene.
		await get_tree().create_timer(0.18).timeout
		get_tree().quit()

func eat():
	if bread > 0 and stamina < maximum:
		bread -= 1
		stamina = min(maximum,stamina+60)
		message("빵을 먹었습니다")
		SaveData.write(self)
	else: message("빵이 없거나 이미 체력이 가득 찼어요")

func message(s):
	notice.text = s
	timer = 3.5

func _input(event):
	if menu.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_ESCAPE,KEY_TAB,KEY_J,KEY_Q]:
				menu.dismiss()
			elif event.keycode in [KEY_E,KEY_ENTER]:
				menu.confirm()
			else: return
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		menu.show_page(-4)
		return
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseMotion:
		player.rotate_y(-event.relative.x*0.0025*sensitivity)
		camera.rotation.x = clamp(camera.rotation.x-event.relative.y*0.0025*sensitivity,-1.56,1.45)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				if lodge.inside: menu.show_page(-9)
				elif player.position.distance_to(lodge.DOOR)<2.4: lodge.enter()
				elif guide.nearby()>=0: menu.show_page(-8)
				elif expedition.nearby()>=0: expedition.unlock()
				elif expedition.at_clock(): menu.show_page(-6)
				elif nearby()>=0: menu.show_page(nearby())
			KEY_G:
				if lodge.inside:
					lodge.page = (lodge.page+1)%maxi(1,ceili(discovered.size()/6.0))
					lodge.refresh_gallery()
			KEY_T: lodge.scan()
			KEY_V:
				if lodge.expanded.has(4) and not lodge.inside and player.position.y>=0:
					express_lift()
			KEY_R:
				if lodge.inside: lodge.leave()
			KEY_H: guide.toggle()
			KEY_Q: menu.show_page(-5)
			KEY_1,KEY_2,KEY_3,KEY_4: equip(event.keycode-KEY_1)
			KEY_J: menu.show_page(-2)
			KEY_TAB: menu.show_page(-1)
			KEY_F: eat()
			KEY_M: message("소리 켜짐" if sound.toggle() else "소리 꺼짐")
			KEY_F5:
				if not save_path.is_empty():
					message("탐험 저장 완료")
					SaveData.write(self)

func nearby():
	var result = -1
	var distance = 3.4
	for i in shops.size():
		var d = player.position.distance_to(shops[i])
		if d < distance:
			distance = d
			result = i
	return result

func offer(i):
	match i:
		0: return "전부 판매  +%d원" % total()
		1:
			if not drill: return "전동 드릴  500원"
			return "모든 장비 구입 완료" if capacity>=20 else "배낭 확장  +10칸   400원"
		2: return "빵 2개  50원" if lodge.expanded.has(2) else "빵 구매  50원  ·  체력 +60"
		3: return "최대 체력 +30  250원" if lodge.expanded.has(3) else "최대 체력 +20  250원"
		4: return "최근 귀환 지점으로 이동" if lift else "승강기 개통  300원"
	return ""

func total():
	var sum = 0
	for index in bag: sum += VALUES[index]
	return sum+floori(sum/10.0) if lodge.expanded.has(0) else sum

func pay(price):
	if cash < price:
		message("%d원이 더 필요해요" % (price-cash))
		return false
	cash -= price
	return true

func equip(index):
	if not [true,steel,drill,rewarded][index]:
		message("아직 잠긴 장비입니다 · 철물점 또는 Q 의뢰 확인")
		return
	equipped = index
	tool.equip(index)

func buy_steel():
	if not steel and pay(220):
		steel = true
		equip(1)
		sound.play("sale")
		message("강철 삽 장착 · 체력 소모가 3으로 줄었어요")
		SaveData.write(self)

func claim():
	if not solved or rewarded: return
	rewarded = true
	equip(3)
	sound.play("sale")
	message("의뢰 완료 · 태양 드릴을 받았습니다")
	SaveData.write(self)

func trade(i):
	var before = cash
	match i:
		0:
			message("판매 완료   +%d원" % total())
			if not bag.is_empty(): guide.sold = true
			cash += total()
			bag.clear()
		1:
			if drill and capacity<20 and pay(400):
				capacity += 10
				message("가방을 %d칸으로 늘렸어요" % capacity)
			elif not drill and pay(500):
				drill = true
				equip(2)
				message("전동 드릴 장착!  더 넓고 빠르게 채굴합니다")
		2:
			if pay(50):
				bread += 2 if lodge.expanded.has(2) else 1
				message("빵을 샀어요   ·   F로 먹기")
		3:
			if pay(250):
				var amount = 30 if lodge.expanded.has(3) else 20
				maximum += amount
				stamina += amount
				message("최대 체력 +%d" % amount)
		4:
			if not lift:
				if pay(300):
					lift = true
					message("승강기 개통!   E로 다시 탑승")
			elif checkpoint != null:
				player.position = checkpoint
				player.velocity = Vector3.ZERO
			else: message("지하에서 R로 귀환하면 위치가 기록됩니다")

	if cash != before: sound.play("sale")
	SaveData.write(self)

func express_lift():
	if not express:
		if pay(600):
			express = true
			message("급행 개통 · 가장 깊은 귀환 지점을 기억합니다")
			sound.play("sale")
	elif deepest != null:
		player.position = deepest
		player.velocity = Vector3.ZERO
	else:
		message("지하에서 먼저 귀환해 주세요")
	SaveData.write(self)

func debris(hit):
	var particles = CPUParticles3D.new()
	var chip = BoxMesh.new()
	chip.size = Vector3(0.085,0.07,0.1)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("ac6841") if hit.y>-5 else Color("81718e")
	if hit.y < -19: mat.albedo_color = Color("459aaf") if hit.y>-33 else Color("a062c1")
	chip.material = mat
	particles.mesh = chip
	particles.one_shot = true
	particles.amount = 26 if equipped>=2 else 15
	particles.lifetime = 0.43
	particles.explosiveness = 1
	particles.direction = Vector3.UP
	particles.spread = 70
	particles.initial_velocity_min = 1.5
	particles.initial_velocity_max = 3.7
	particles.angular_velocity_max = 340
	particles.finished.connect(particles.queue_free)
	add_child(particles)
	particles.position = hit+Vector3.UP*0.3
	particles.restart()

func pickup():
	var found = deposits.gather(player.position,terrain.holes,bag,capacity,1.65+progress.levels[5]*0.35+(1.0 if lodge.following else 0.0)+(0.7 if lodge.made.has(2) else 0.0))
	if found.is_empty(): return
	for kind in found: discovered[kind] = true
	sound.play("find")
	if timer>0 and (notice.text.begins_with("타임캡슐") or notice.text.begins_with("탐험 사건") or notice.text.begins_with("비밀 상자")): return
	var best = found[0]
	for kind in found:
		if VALUES[kind]>VALUES[best]: best = kind
	message("[%s] %s 획득   ·   가방 %d / %d" % [Catalog.LABELS[Catalog.TIERS[best]],LOOT[best],bag.size(),capacity])

func dig(hit):
	var removed = terrain.excavate(hit,RADII[equipped]+0.15*progress.levels[2])
	if removed.is_empty():
		message("200m 도달!  R로 귀환하세요" if hit.y<=-200 else "채굴 구역 끝입니다")
		return
	cooldown = progress.delay(-hit.y)*(0.9 if lodge.expanded.has(1) else 1.0)*(2 if stamina<=0 else 1)
	stamina = max(0,stamina-COSTS[equipped])
	swing = 0.24
	sound.impact(equipped,hit.y)
	guide.strike()
	debris(hit)
	deposits.reveal(removed,true)
	if bag.size()>=capacity and not (timer>0 and (notice.text.begins_with("타임캡슐") or notice.text.begins_with("탐험 사건") or notice.text.begins_with("비밀 상자"))):
		message("가방이 가득 찼어요   ·   남은 광물은 다시 주울 수 있어요")
	if hit.y <= -8 and not relic:
		relic = true
		cash += 300
		message("타임캡슐 발견!   ‘26m 아래 초록빛을 찾아.’   ·   300원 획득")

	lodge.uncover(removed)

func home():
	if player.position.y < -0.5:
		checkpoint = player.position
		if deepest == null or checkpoint.y < deepest.y: deepest = checkpoint
	player.position = Vector3(-8,0.56,-7.5)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0
	camera.rotation.x = -0.12
	stamina = maximum
	recall = 0
	message("무료 회복 완료   ·   E로 매입소에서 판매하세요")

	SaveData.write(self)

func _physics_process(dt):
	if menu.visible: return
	autosave += dt
	if autosave >= 10:
		autosave = 0
		SaveData.write(self)
	lodge.step(dt)
	pickup_timer -= dt
	if pickup_timer<=0 and not lodge.inside:
		pickup_timer = 0.12
		pickup()
	lamp.light_energy = 0.36 if expedition.room()>=0 else clamp(-player.position.y*0.35,0,0.86)
	timer -= dt
	if timer <= 0: notice.text = ""
	cooldown = max(0,cooldown-dt)
	swing = max(0,swing-dt)
	tool.animate(dt,swing,Vector2(player.velocity.x,player.velocity.z).length())
	day_time = fposmod(day_time+dt/DAY_SECONDS,1.0)
	lighting_timer -= dt
	if lighting_timer<=0 or abs(village.daylight-smoothstep(-0.17,0.32,sin(TAU*(day_time-0.25))))>0.1:
		village.update(day_time)
		lighting_timer = 0.1
	sound.ambience(dt,0.5-player.position.y,village.daylight)
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		hint.text = "클릭하여 계속하기"
		return
	var dir = Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var vel = player.basis*dir.normalized()*5*(1+progress.levels[4]*0.08)
	player.velocity.x = vel.x
	player.velocity.z = vel.z
	if player.is_on_floor() and Input.is_key_pressed(KEY_SPACE): player.velocity.y = 6.5
	player.velocity.y -= 18*dt
	player.move_and_slide()
	if lodge.inside:
		hint.text = "E  집 관리와 제작     G  전시 교체     R  마당으로"
		hud.queue_redraw()
		return
	player.position.x = clamp(player.position.x,-14,14)
	player.position.z = clamp(player.position.z,-14,14)
	if player.position.y < -terrain.LIMIT-6:
		player.position = SPAWN
		home()
	expedition.enter(expedition.room())
	progress.cross(0.5-player.position.y)
	recall = recall+dt if Input.is_key_pressed(KEY_R) else 0.0
	if recall >= 2: home()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): release_to_dig = false
	if cooldown<=0 and not release_to_dig and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var origin = camera.global_position
		var query = PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*4,1,[player.get_rid()])
		var hit = get_world_3d().direct_space_state.intersect_ray(query)
		if hit and hit.collider == terrain:
			dig(hit.position-hit.normal*0.35)
	elif cooldown<=0: stamina = min(maximum,stamina+dt*1.5)
	var i = nearby()
	hud.queue_redraw()
	hint.text = "WASD 이동   좌클릭 채굴   1–4 장비   Tab 가방   J 도감   R 귀환   Q 의뢰   F 빵   H 안내   Esc 설정"
	if player.position.y>=0 and lodge.made.is_empty(): hint.text = "WASD 이동   좌클릭 채굴   상점 맞은편 집에서 E   Tab 가방   R 귀환   Q 의뢰   Esc 설정"
	if lodge.made.has(0) or lodge.made.has(1): hint.text = "좌클릭 채굴    T 탐지기    Tab 가방    J 도감    R 귀환    Q 의뢰    F 빵    Esc 설정"
	if player.position.distance_to(lodge.DOOR)<2.4: hint.text = "[E] 내 집  ·  박물관과 제작대"
	if i>=0: hint.text = "[E]  "+SHOPS[i]+"   ·   "+offer(i)
	var room = expedition.room()
	if room>=0: hint.text = expedition.NAMES[room] + ("   ·   상자 개봉 완료   /   J 도감" if expedition.opened.has(room) else "   ·   금빛 상자를 찾으세요")
	if expedition.at_clock(): hint.text = "[E]  멈춘 시계 조사하기"
	if expedition.nearby()>=0: hint.text = "[E]  보물상자 열기"
	if guide.nearby()>=0: hint.text = "[E]  "+guide.NAMES[guide.nearby()]+"와 대화하기"
	if release_to_dig: hint.text = "동굴 발견   ·   채굴을 계속하려면 왼쪽 버튼을 놓고 다시 누르세요"
	if recall>0: hint.text = "귀환 중   %d%%" % (recall*50)
