extends Node3D

const Loc = preload("res://locales.gd")

const TONES = ["signal0","signal1","signal2"]
const HUES = ["6cefff","d596ff","ffcf6e"]
var game
var solved = {}
var sequence = []
var step = 0
var pressure = 3
var rotor = Node3D.new()
var resonators = []
var phase = 0.0
var replay_id = 0

func build(id,base):
	if id==5:
		var rng = RandomNumberGenerator.new()
		rng.seed = game.deposits.world_seed ^ 0xA31
		var first = rng.randi_range(0,2)
		for i in [0,1,2,1]: sequence.append((first+i)%3)
		cavern(base)
	else:
		station(base)

func beam(pos,dims,col,intensity=0.0):
	var b = game.box(self,pos,dims,col)
	if intensity>0:
		b.material_override.emission_enabled = true
		b.material_override.emission = Color(col)*intensity
	return b

func ring(parent,pos,radius,width,col):
	var mesh = TorusMesh.new()
	mesh.inner_radius = radius-width
	mesh.outer_radius = radius
	mesh.rings = 36
	mesh.ring_segments = 8
	var obj = game.deposits.detail(parent,mesh,pos,col)
	obj.rotation.x = PI/2
	return obj

func cavern(base):
	var floor_y = base.y
	game.expedition.light_at(base+Vector3(0,2,1),"68cfff",1.15)
	for side in [-1,1]:
		var hue = HUES[0 if side<0 else 1]
		game.expedition.light_at(Vector3(3*side,floor_y+1.65,0)+game.expedition.offset(5),hue,1.35)
		for j in range(-2,4):
			for k in 3:
				var obj = game.deposits.model(34 if side<0 else 35)
				add_child(obj)
				var h = 1.1+1.3*abs(sin(j*4.75+k))
				obj.position = Vector3(side*(3.5+k*0.34),floor_y+h*0.38,j*1.12+k*0.17)+game.expedition.offset(5)
				obj.scale = Vector3(1.45,h*1.45,1.45)
				obj.rotation = Vector3(0.1,j,side*(k-1)*0.32)
	for i in 3:
		var p = base+Vector3((i-1)*1.21,2.22+0.47*(1-abs(i-1)),-0.65)
		var rim = ring(self,p,0.63,0.065,"eec778")
		rim.material_override.emission_enabled = true
		rim.material_override.emission = Color(HUES[i])*0.45
		var shard = game.deposits.model(35)
		add_child(shard)
		shard.position = p
		shard.rotation = Vector3.ZERO
		shard.scale = Vector3.ONE*1.18
		shard.material_override.albedo_color = Color(HUES[i])
		resonators.append(shard)

func station(base):
	game.expedition.light_at(base+Vector3(0,2.4,1.2),"ffbf65",1.5)
	add_child(rotor)
	rotor.position = base+Vector3(0,2.36,-0.89)
	ring(self,rotor.position,1.58,0.21,"704545")
	ring(self,rotor.position+Vector3.BACK*0.1,1.42,0.065,"ffbc47")
	for i in 12:
		var a = TAU*i/12
		var spoke = game.box(rotor,Vector3.UP.rotated(Vector3.BACK,a)*0.86,Vector3(0.34,0.9,0.16),"c67d44" if i%2 else "754351")
		spoke.rotation.z = a+0.27
	beam(rotor.position,Vector3(0.72,0.72,0.44),"ff9828",1.25).rotate_z(PI/4)
	for side in [-1,1]:
		var foot = Vector3(side*3.35,base.y,0)+game.expedition.offset(6)
		game.expedition.light_at(foot+Vector3.UP*1.3,"ff5735",1.3)
		for z in [-2.2,0.0,2.2]:
			var p = foot+Vector3.BACK*z
			beam(p+Vector3.UP*2.12,Vector3(0.58,4.28,0.58),"894545")
			for h in [0.3,1.2,3.2,3.7]:
				beam(p+Vector3.UP*h,Vector3(0.74,0.24,0.74),"4a3c49")
			beam(p+Vector3(-side*0.31,2.2,0),Vector3(0.065,1.4,0.14),"ffae34",1.4)
		for j in range(-3,5):
			var p = Vector3(side*1.78,base.y+0.045,j)+game.expedition.offset(6)
			beam(p,Vector3(0.28,0.09,0.95),"483745")
			beam(p+Vector3.UP*0.055,Vector3(0.23,0.025,0.44),"ff922c",0.65)

func _process(dt):
	if game.menu.visible or game.tool.reduced or game.player.position.y > -210: return
	phase += dt
	if abs(game.player.position.y-game.expedition.FLOORS[5])<10:
		for i in resonators.size():
			var s = resonators[i]
			s.rotation.y += dt*0.86
			s.position.y = game.expedition.FLOORS[5]+1.72+0.47*(1-abs(i-1))+sin(phase*1.6+i)*0.11
			s.material_override.emission = Color(HUES[i])*(0.7+0.25*sin(phase*3+i))
	if abs(game.player.position.y-game.expedition.FLOORS[6])<10:
		rotor.rotation.z += dt*(1.4 if solved.has(6) else 0.12)

func prompt(i):
	if solved.has(i): return Loc.t("보물상자 열기")
	return Loc.t("수정 공명 맞추기") if i==5 else Loc.t("발전소 압력 조절")

func goal(i):
	if solved.has(i): return Loc.t("잠금 해제   ·   E로 상자를 여세요")
	return Loc.t("금빛 상자에 다가가 E   ·   ")+prompt(i)

func panel(m):
	var i = game.expedition.nearby()
	if i not in [5,6]: return
	replay_id += 1
	if i==5:
		m.title.text = Loc.t("별의 메아리")
		m.balance.text = Loc.t("빛나는 순서를 기억하고 수정을 눌러 보세요")
		var strip = HBoxContainer.new()
		strip.alignment = BoxContainer.ALIGNMENT_CENTER
		strip.add_theme_constant_override("separation",14)
		m.options.add_child(strip)
		for j in 3:
			var b = m.choice([Loc.t("1   낮은 음"),Loc.t("2   가운데 음"),Loc.t("3   높은 음")][j],note.bind(j),strip)
			b.custom_minimum_size = Vector2(157,78)
			b.add_theme_color_override("font_color",Color(HUES[j]))
		m.choice(Loc.t("[R]   다시 보고 듣기"),replay)
		if step==0: replay()
		else: show_steps()
	else:
		m.title.text = Loc.t("지열 발전소 재가동")
		m.balance.text = Loc.t("두 밸브로 압력을 13에 맞추세요   ·   범위 0–20")
		var gauge = preload("res://pressure.gd").new()
		gauge.custom_minimum_size = Vector2(520,120)
		gauge.value = pressure
		m.options.add_child(gauge)
		m.info.text = Loc.t("현재 압력   %d     /     목표   13") % pressure
		var valves = HBoxContainer.new()
		m.options.add_child(valves)
		for amount in [7,-4]:
			var b = m.choice(Loc.t("[1]   증기 공급   +7") if amount>0 else Loc.t("[2]   증기 배출   −4"),adjust.bind(amount),valves)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = pressure+amount not in range(21)
		m.choice(Loc.t("[R]   초기 압력으로 되돌리기"),adjust.bind(0))

func shortcut(key):
	var room = game.expedition.nearby()
	if room not in [5,6]: return
	if key==KEY_R:
		if room==5: replay()
		else: adjust(0)
		return
	var index = key-KEY_1
	var strip = game.menu.options.get_child(0 if room==5 else 1)
	if index<0 or index>=strip.get_child_count(): return
	var button = strip.get_child(index)
	if not button.disabled: button.pressed.emit()

func replay():
	var m = game.menu
	step = 0
	replay_id += 1
	var id = replay_id
	var buttons = m.options.get_child(0).get_children()
	for b in buttons: b.disabled = true
	m.info.text = Loc.t("공명 신호를 준비하고 있어요")
	await get_tree().create_timer(0.35).timeout
	for n in sequence:
		if not playing(id): return
		var b = buttons[n]
		b.add_theme_stylebox_override("disabled",m.style(HUES[n]))
		b.add_theme_color_override("font_disabled_color",Color("112e37"))
		m.info.text = Loc.t("공명 신호    %d") % (n+1)
		game.sound.play(TONES[n])
		await get_tree().create_timer(0.6).timeout
		if not playing(id): return
		b.remove_theme_stylebox_override("disabled")
		b.remove_theme_color_override("font_disabled_color")
		await get_tree().create_timer(0.16).timeout
	if not playing(id): return
	for b in buttons: b.disabled = false
	show_steps()

func playing(id):
	return replay_id==id and game.menu.visible and game.menu.shop==game.menu.DEEP

func show_steps():
	var parts = []
	for j in sequence.size(): parts.append(str(sequence[j]+1) if j<step else "○")
	game.menu.info.text = Loc.t("입력 순서      ")+"     ".join(parts)

func note(n):
	if game.expedition.nearby()!=5 or solved.has(5): return
	game.sound.play(TONES[n])
	if n!=sequence[step]:
		step = 0
		game.menu.info.text = Loc.t("다른 음이에요. 첫 번째 음부터 다시 눌러 보세요.")
		return
	step += 1
	if step==sequence.size(): finish(5)
	else: show_steps()

func adjust(amount):
	if game.expedition.nearby()!=6 or solved.has(6): return
	if amount not in [0,7,-4] or pressure+amount not in range(21): return
	pressure = 3 if amount==0 else pressure+amount
	game.sound.play("steel" if amount>0 else "thud")
	if pressure==13: finish(6)
	else: game.menu.refresh()

func finish(i):
	solved[i] = true
	game.menu.dismiss()
	game.sound.play("sale")
	game.message(Loc.t("잠금 해제!   E로 보물상자를 여세요"))
	game.SaveData.write(game)
