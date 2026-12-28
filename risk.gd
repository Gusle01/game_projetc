extends Node3D

const Loc = preload("res://locales.gd")

const DEPTHS = [64,111,170,236,260,355,389,457]
const _NAMES = ["붕괴 갱도","포자 온실","거대 화석","공명 동굴","지열 분지","침수 동굴","분화구","고대 봉인"]
static var NAMES:
	get: return Loc.group("risk.NAMES", _NAMES)

const GEMS = [11,19,24,35,38,42,44,46]
const PRIZE = [500,850,1200,1600,2000,2600,3200,4200]
const _EQUIP = ["안전모","방독면","충격 흡수 부츠","공명 탐지기","내열복","산소통"]
static var EQUIP:
	get: return Loc.group("risk.EQUIP", _EQUIP)

const _EFFECT = ["낙석 피해 75% 감소","독성 포자 피해 80% 감소","위험 구역 착지 충격과 화석 채굴 지연 방지","수정 연쇄 범위 확대 · 공명 피해 80% 감소","지열 및 분화구 피해 80% 감소","침수 동굴의 산소 12초 → 48초"]
static var EFFECT:
	get: return Loc.group("risk.EFFECT", _EFFECT)

const COST = [250,450,700,1100,1500,2100]
const MATERIAL = [{0:3,2:1},{8:2,10:1},{9:2,16:1},{2:3,23:1},{33:2,34:1},{36:2,37:1}]
const GUARD = [0,1,2,3,4,5,4,-1]
const _CONDITIONS = ["낙석","독성 포자","경암","공명 진동","고열","산소","분출","봉인"]
static var CONDITIONS:
	get: return Loc.group("risk.CONDITIONS", _CONDITIONS)

const Offer = preload("res://shop_offer.gd")
var game
var rooms = {}
var seams = {}
var gear = {}
var paid = {}
var active = -1
var elapsed = 0.0
var target = Vector3.ZERO
var step = 0
var art = preload("res://risk_art.gd").new()
var map_open = false

func _ready():
	game = get_parent()
	process_mode = Node.PROCESS_MODE_PAUSABLE

func state():
	return {"rooms":rooms,"gear":gear,"paid":paid,"active":active,"elapsed":elapsed,"target":target,"step":step}

func layout(data):
	gear = data.get("gear",{})
	paid = data.get("paid",{})
	active = data.get("active",-1)
	elapsed = data.get("elapsed",0.0)
	target = data.get("target",Vector3.ZERO)
	step = data.get("step",0)
	if data.has("rooms"):
		rooms = data.rooms
	else:
		var rng = RandomNumberGenerator.new()
		rng.seed = game.deposits.world_seed ^ 0x2601
		for i in DEPTHS.size():
			var candidates = []
			if not game.layout.data.is_empty():
				candidates = game.layout.candidates(game.layout.HAZARDS[i])
			else:
				for x in [-4,4]:
					for z in [-3,0,3]:
						candidates.append(Vector3i(x,1-DEPTHS[i],z))
			while not candidates.is_empty():
				var p = candidates.pop_at(rng.randi_range(0,candidates.size()-1))
				if game.trail.clear(p) and clear_border(p):
					rooms[i] = p
					break
	for i in rooms:
		var p = rooms[i]
		for x in range(-2,3):
			for z in range(-2,3):
				for y in range(-1,4):
					var cell = p+Vector3i(x,y,z)
					game.deposits.ores.erase(cell)
					if y<0: game.terrain.protected_cells[cell] = true
					else: game.terrain.holes[cell] = true
			var vein = p+Vector3i(x,1+absi(x)%2,-3)
			seams[vein] = i
			game.deposits.ores[vein] = GEMS[i]

# Preserve exposed walls and the floor of previously excavated rooms on migration.
func clear_border(p):
	for x in range(-3,4):
		for z in range(-4,4):
			for y in range(-2,5):
				var cell = p+Vector3i(x,y,z)
				if game.terrain.holes.has(cell) or game.terrain.protected_cells.has(cell): return false
	return true

func build():
	add_child(art)
	art.setup(self)

func zone():
	for i in rooms:
		var d = game.player.position-Vector3(rooms[i])
		if d.y>=-0.7 and d.y<3.5 and absf(d.x)<2.5 and absf(d.z)<2.5: return i
	return -1

func reset():
	active = -1
	elapsed = 0.0
	step = 0
	art.hide()

func oxygen():
	return 48 if gear.has(5) else 12

func exposed():
	return Vector2(target.x,target.z).distance_to(Vector2(game.player.position.x,game.player.position.z))<1.15

func tick(dt,falling):
	var i = zone()
	if i<0:
		if active>=0: reset()
		art.preview(self)
		return false
	if active!=i:
		reset()
		active = i
		target = game.player.position
	var before = elapsed
	elapsed += dt
	var damage = 0.0
	var duration = maxf(0,elapsed-maxf(2,before))
	match i:
		0,6:
			if floori(before/3)<floori(elapsed/3):
				if exposed(): damage = 16 if i==0 else 32
				game.sound.play("gravel")
				if i==0: game.blasting.collapse([target+Vector3.UP*2.4])
				else: art.erupt(target,rooms[i].y)
				target = game.player.position
		1,3,4: damage = duration*{1:5,3:4,4:7}[i]
		5: damage = maxf(0,elapsed-maxf(oxygen(),before))*10
	if gear.has(GUARD[i]): damage *= 0.25 if i==0 else 0.2
	if i==1 and game.building.services.ventilated: damage *= 0.5
	if i==0 and game.building.nearby(6,4): damage *= 0.5
	if falling< -11 and game.player.is_on_floor() and not gear.has(2):
		damage += 10
		game.message(Loc.t("착지 충격   ·   체력 −10"))
	game.stamina = maxf(0,game.stamina-damage)
	art.update_room(self)
	if game.stamina>0: return false
	game.travel.rescue()
	return true

func chain(removed,fallen,power):
	for cell in removed:
		if seams.get(cell)!=3: continue
		for other in seams:
			if seams[other]==3 and absi(other.x-cell.x)<=(4 if gear.has(3) else 1):
				removed.append_array(game.terrain.excavate(Vector3(other),0.55,fallen,power))
		return

func prompt():
	if active<0 or paid.has(active): return ""
	if active==7:
		var d = game.player.position-Vector3(rooms[7])
		if absf(d.x-art.pads[step].position.x)>0.64 or absf(d.z)>0.65 or d.y>0.3: return ""
		if step<2: return Loc.t("봉인 해제   ·   %d / 3") % (step+1)
	elif elapsed<5: return ""
	return Loc.t("조사 보상 받기   ·   ")+game.hud.money(PRIZE[active])

func claim():
	if active!=zone() or prompt().is_empty(): return
	if active==7 and step<2:
		step += 1
		game.sound.play("find")
		return
	paid[active] = true
	game.cash += PRIZE[active]
	game.trail.begin()
	var run = game.trail.current
	run.survey = run.get("survey",0)+PRIZE[active]
	game.message(NAMES[active]+Loc.t(" 조사 완료   ·   +")+game.hud.money(PRIZE[active]))
	game.sound.play("sale")
	game.SaveData.write(game)

func hint():
	if active>=0:
		if paid.has(active): return Loc.t("조사 완료   ·   광맥을 캐고 F로 줍기")
		if active==7: return Loc.t("광맥을 바라보고 ")+[Loc.t("왼쪽"),Loc.t("오른쪽"),Loc.t("가운데")][step]+Loc.t(" 발판에 서세요")
		return Loc.t("5초 동안 조사한 뒤 E로 보상 받기")
	if not game.guide.enabled: return ""
	for i in rooms:
		var d = game.player.to_local(Vector3(rooms[i]))
		if absf(d.y)>4 or paid.has(i): continue
		var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(d.x,-d.z)/(PI/4)),8)]
		return Loc.t("%s   %s   %.1fm   ·   %s 주의   [I] 탐험 장비") % [arrow,NAMES[i],d.length(),CONDITIONS[i]]
	return ""

func status():
	var i = active
	var text = CONDITIONS[i]
	match i:
		0,6: text += Loc.t(" %.1f초  ·  ") % (3-fmod(elapsed,3))+(Loc.t("이동하세요") if exposed() else Loc.t("안전 거리"))
		2: text = Loc.t("단단한 암석") if not gear.has(2) else Loc.t("충격 흡수 중")
		5: text = Loc.t("산소 %.1f초") % maxf(0,oxygen()-elapsed) if elapsed<oxygen() else Loc.t("산소 고갈!")
		7: text = Loc.t("봉인 해제 완료") if paid.has(i) else Loc.t("봉인 %d / 3") % step
		_: text += "  ·  "+(EQUIP[GUARD[i]] if gear.has(GUARD[i]) else Loc.t("체력 감소"))
	if i!=7 and not paid.has(i): text += Loc.t("    조사 %d%%") % mini(100,int(elapsed*20))
	return NAMES[i]+"    |    "+text

func craft(i):
	if gear.has(i) or not game.workshop.surface() or not game.social.enough(MATERIAL[i]): return
	if not game.pay(COST[i]): return
	game.social.spend(MATERIAL[i])
	gear[i] = true
	game.workshop.finish(EQUIP[i]+Loc.t(" 제작 완료"))
	game.menu.refresh()
	game.menu.info.text = EQUIP[i]+Loc.t(" 제작 완료   ·   자동으로 장착했어요")

func switch_tab(value):
	map_open = value
	game.menu.refresh()

func panel(m):
	m.title.text = Loc.t("지하 탐험 수첩")
	m.balance.text = Loc.t("장비 %d / 6     ·     조사 %d / %d     ·     ") % [gear.size(),paid.size(),rooms.size()]+game.hud.money(game.cash)
	m.options.add_theme_constant_override("separation",5)
	var tabs = HBoxContainer.new()
	m.options.add_child(tabs)
	for j in 2:
		var tab = m.choice([Loc.t("탐험 장비"),Loc.t("위험 지도")][j],switch_tab.bind(j==1),tabs)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.select_tab(tab,map_open==(j==1))
	if map_open:
		m.info.text = Loc.t("구역 안에서 5초 조사 후 E   ·   고대 봉인은 발판 3곳에서 E   ·   구조비 20% · 최소 50원")
		for i in NAMES.size():
			var label = "%dm" % (1-rooms[i].y) if rooms.has(i) else "—"
			var tip = EQUIP[GUARD[i]] if i!=7 else Loc.t("발판")
			var reward = Loc.t("조사 완료") if paid.has(i) else game.hud.money(PRIZE[i])
			if not rooms.has(i): reward = Loc.t("공간 부족")
			var row = PanelContainer.new()
			m.options.add_child(row)
			row.add_theme_stylebox_override("panel",m.style("214754" if i%2==0 else "193a49"))
			row.custom_minimum_size.y = 47
			var line = HBoxContainer.new()
			row.add_child(line)
			var fields = [label,NAMES[i],game.LOOT[GEMS[i]],tip,reward]
			for k in fields.size():
				var field = Label.new()
				line.add_child(field)
				field.text = fields[k]
				field.custom_minimum_size.x = [78,146,144,159,124][k]
				field.add_theme_font_size_override("font_size",18)
				var color = ["c5d9e3",art.COLORS[i],"fff2da","a3d6e2","84efbf" if paid.has(i) else "ffdc8b"][k]
				field.add_theme_color_override("font_color",Color(color))
				if k==4: field.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		return
	m.info.text = Loc.t("지상에서 선택해 제작   ·   자동 장착   ·   보관 및 목표 재료 제외")
	for i in EQUIP.size():
		var b = m.choice("",craft.bind(i))
		var parts = []
		for kind in MATERIAL[i]:
			parts.append("%s %d/%d" % [game.LOOT[kind],game.social.free_count(kind),MATERIAL[i][kind]])
		var available = game.social.enough(MATERIAL[i]) and game.cash>=COST[i]
		var note = Loc.t("제작하기") if available else Loc.t("재료 또는 비용 부족")
		if not game.workshop.surface(): note = Loc.t("지상에서 제작")
		var owned = gear.has(i)
		var label = EQUIP[i]+("    ·    "+"   ".join(parts) if not owned else "")
		Offer.new().summary(b,game,label,EFFECT[i],Loc.t("장착 중") if owned else game.hud.money(COST[i]),Loc.t("영구 효과") if owned else note)
		b.disabled = owned or not available or not game.workshop.surface()
		b.custom_minimum_size.y = 64
