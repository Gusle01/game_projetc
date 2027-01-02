extends Node3D

const Loc = preload("res://locales.gd")

const CABIN = 0
const VAULT = 1
const CART = 2
const DOOR = 3
const DIARY = 4
const SAFE = 5
const _NAMES = ["광부의 집","별빛 보물방","멈춰 선 광차"]
static var NAMES:
	get: return Loc.group("buried_sites.NAMES", _NAMES)

const _PROMPTS = ["","","광차 화물 조사하기","광부의 집 문 열기","광부의 일기 읽기","황동 금고 조사하기"]
static var PROMPTS:
	get: return Loc.group("buried_sites.PROMPTS", _PROMPTS)

const LOADS = [[10,10,11],[3,3,5],[9,9,12]]
const _DIGITS = ["등불","종","별"]
static var DIGITS:
	get: return Loc.group("buried_sites.DIGITS", _DIGITS)

var game
var sites = {}
var done = {}
var code = []
var wheels = [0,0,0]
var active = -1
var freight = []
var rooms = {}
var art = preload("res://site_art.gd").new()
var saved = false

func state():
	return {"sites":sites,"done":done,"code":code,"wheels":wheels}

func restore(data):
	saved = data.has("sites")
	if saved:
		sites = data.sites
		done = data.done
		code = data.code
		wheels = data.wheels

# Keep these pockets off the starter shaft. Store even an empty placement,
# so digging more terrain never moves a room or regenerates a reward.
func generate(owner):
	game = owner
	if not saved:
		var rng = RandomNumberGenerator.new()
		rng.seed = game.deposits.world_seed ^ 0x517E
		while code.size()<3:
			var digit = rng.randi_range(1,5)
			if digit not in code: code.append(digit)
		# A legacy save can contain hollow rooms before their terrain is rebuilt.
		var occupied = {}
		for room in game.hollows.rooms.values():
			var space = game.hollows.shape(room[0],room[1],room[2])
			occupied.merge(game.hollows.footprint(room[0],space))
		for i in 3:
			var candidates = []
			if not game.layout.data.is_empty():
				candidates = game.layout.candidates(game.layout.LANDMARKS[i])
			else:
				for depth in range([13,32,55][i],[17,36,61][i]):
					for side in [-1,1]:
						for z in [3,2,-2,-3]:
							candidates.append(Vector3i(side*4,1-depth,z))
			while not candidates.is_empty():
				var p = candidates.pop_at(rng.randi_range(0,candidates.size()-1))
				if intact(p,occupied):
					sites[i] = p
					break
		if not sites.has(CABIN) or not sites.has(VAULT):
			sites.erase(CABIN)
			sites.erase(VAULT)
	freight = LOADS[game.deposits.world_seed % LOADS.size()]
	art.game = game
	for i in sites:
		var p = sites[i]
		for dx in range(-2,3):
			for dz in range(-2,3):
				for dy in range(-1,4):
					var cell = p+Vector3i(dx,dy,dz)
					game.deposits.ores.erase(cell)
					if dy<0: game.terrain.protected_cells[cell] = true
					else: game.terrain.holes[cell] = true
		var room = Node3D.new()
		add_child(room)
		room.position = Vector3(p)+Vector3.DOWN*0.5
		room.rotation.y = -signi(p.x)*PI/2
		rooms[i] = room
		art.build(room,i,self)

func intact(p,occupied={}):
	for dx in range(-2,3):
		for dz in range(-2,3):
			for dy in range(-1,4):
				var cell = p+Vector3i(dx,dy,dz)
				if occupied.has(cell) or game.terrain.holes.has(cell) or game.lodge.buried.has(cell) or game.deposits.collected.has(cell): return false
	return true

func location(i):
	return Loc.t("%dm  ·  %s쪽") % [1-sites[i].y,Loc.t("동") if sites[i].x>0 else Loc.t("서")]

func objective():
	if not sites.has(CABIN): return ""
	if not done.has(DIARY): return location(CABIN)+Loc.t("   나무문 안쪽의 일기 찾기")
	if not done.has(SAFE): return location(CABIN)+Loc.t("   황동 금고 열기")
	if not done.has(VAULT): return location(VAULT)+Loc.t("   별빛 열쇠 사용하기")
	return Loc.t("별빛 보물방 탐험 완료   ·   가방 2칸 확장")

func indoors():
	for room in rooms.values():
		var p = room.to_local(game.player.position)
		if absf(p.x)<2.4 and absf(p.z)<2.4 and p.y>=-0.25 and p.y<2.3: return true
	return false

func nearby():
	for i in rooms:
		var p = rooms[i].to_local(game.player.position)
		if absf(p.x)>2.32 or p.y< -0.22 or p.y>1.6 or absf(p.z)>2.36: continue
		if i==CABIN:
			if not done.has(DOOR) and p.z>1.28 and absf(p.x)<1.15: return DOOR
			if p.z>0.5: continue
			if p.distance_to(Vector3(-1.18,0,-1.38))<1.9: return DIARY
			if p.distance_to(Vector3(1.22,0,-1.38))<1.9: return SAFE
		elif not done.has(i) and p.distance_to(Vector3(0,0,-0.72))<2.15:
			return i
	return -1

func prompt(id):
	if id==VAULT: return Loc.t("별빛 열쇠로 열기") if done.has(SAFE) else Loc.t("잠긴 보물함 조사하기")
	if id==SAFE and done.has(SAFE): return Loc.t("보물 지도 다시 보기")
	return PROMPTS[id]

func hint():
	if not game.guide.enabled: return ""
	for i in rooms:
		if done.has(i) or (i==CABIN and done.has(SAFE)): continue
		var local = rooms[i].to_local(game.player.position)
		if absf(local.y)>3.2: continue
		if absf(local.x)<2.36 and absf(local.z)<2.36 and local.y>=-0.2:
			if i==CABIN and not done.has(DOOR) and local.z>1.25: return Loc.t("등불 사이의 문에 다가가세요")
			if i==CABIN: return Loc.t("왼쪽 책상에 일기장   ·   오른쪽에 황동 금고")
			return NAMES[i]+Loc.t("   ·   안쪽으로 다가가세요")
		var target = rooms[i].to_global(Vector3(0,0,1.9))
		var diff = game.player.to_local(target)
		var angle = atan2(diff.x,-diff.z)
		var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(angle/(PI/4)),8)]
		var clue = [Loc.t("나무 냄새"),Loc.t("푸른 빛"),Loc.t("덜컹이는 소리")][i]
		if i==VAULT and done.has(SAFE): clue = Loc.t("별빛 보물방")
		return Loc.t("%s   %s   %.1fm    ·    입구 깊이 %dm") % [arrow,clue,diff.length(),1-sites[i].y]
	return ""

func interact():
	active = nearby()
	if active<0: return
	if active==DOOR:
		done[DOOR] = true
		art.open_door(game.tool.reduced)
		game.sound.play("find")
		game.SaveData.write(game)
		return
	if active==DIARY:
		done[DIARY] = true
		game.SaveData.write(game)
	game.menu.show_page(game.menu.SITE)

func clue():
	return Loc.t("등불 %d개를 켜고, 종을 %d번 울렸다.\n천장에 그려 둔 별 %d개만이 밤을 알려 준다.") % code

func panel(m):
	m.action.hide()
	m.title.add_theme_color_override("font_color",Color("ffcf76"))
	match active:
		DIARY:
			m.title.text = Loc.t("광부의 일기")
			m.balance.text = Loc.t("마지막 야간 근무   ·   ")+location(CABIN)
			m.info.text = "“"+clue()+Loc.t("\n금고는 늘 별, 등불, 종 순으로 잠근다.”\n\n오른쪽 금고를 조사하세요.   ·   Q에서 단서 확인")
		SAFE:
			m.title.text = Loc.t("황동 금고")
			if done.has(SAFE):
				m.balance.text = Loc.t("별빛 열쇠 획득   ·   가방 공간을 차지하지 않아요")
				m.info.text = Loc.t("접힌 지도에 별 하나가 그려져 있어요.\n")+objective()
			elif not done.has(DIARY):
				m.info.text = Loc.t("다이얼 아래에 작은 글씨가 새겨져 있어요.\n“잊어버리면 책상 위 일기를 볼 것.”")
			else:
				m.balance.text = clue()
				m.info.text = Loc.t("별  →  등불  →  종     ·     숫자를 눌러 돌리세요")
				var row = HBoxContainer.new()
				m.options.add_child(row)
				for i in 3:
					var b = m.choice("",turn.bind(i),row)
					b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					b.add_theme_font_size_override("font_size",26)
					b.text = dial_label(i)
				m.action.text = Loc.t("금고 열기    [E]")
				m.action.show()
		VAULT:
			m.title.text = Loc.t("별빛 보물방")
			m.balance.text = Loc.t("초대 광부의 탐험 가방")
			if done.has(SAFE):
				m.info.text = Loc.t("별빛 열쇠가 자물쇠에 꼭 맞아요.\n가방이 영구적으로 2칸 늘어납니다.")
				m.action.text = Loc.t("열쇠 사용하기    [E]")
				m.action.show()
			else: m.info.text = Loc.t("별 모양 열쇠가 필요해요.\n")+objective()
		CART:
			m.title.text = Loc.t("멈춰 선 광차")
			m.balance.text = Loc.t("폐광의 화물표   ·   한 번만 선택할 수 있어요")
			m.info.text = Loc.t("운송을 맡기거나 광물을 직접 꺼내세요.\n꺼낸 광물은 바닥에 떨어져요. F로 주워야 합니다.")
			m.choice(Loc.t("운송 맡기기    ·    즉시 480원"),claim.bind(false))
			m.choice(Loc.t("화물 꺼내기    ·    %s 2개 + %s 1개") % [game.LOOT[freight[0]],game.LOOT[freight[2]]],claim.bind(true))

func dial_label(i):
	return DIGITS[(i+2)%3]+"    "+str(wheels[i])

func turn(i):
	wheels[i] = (wheels[i]+1)%6
	game.menu.options.get_child(0).get_child(i).text = dial_label(i)

func claim(unload=false):
	if active!=nearby() or done.has(active): return
	match active:
		SAFE:
			if not done.has(DIARY): return
			if wheels!=[code[2],code[0],code[1]]:
				game.menu.info.text = Loc.t("잠겨 있어요.   ·   별, 등불, 종 순서로 다시 맞춰 보세요.")
				return
			done[SAFE] = true
			art.safe_lid.hide()
			game.menu.refresh()
		VAULT:
			if not done.has(SAFE): return
			game.capacity += 2
			done[VAULT] = true
			art.lid.hide()
			game.menu.dismiss()
			game.message(Loc.t("별빛 보물방   ·   가방 2칸 확장 완료"))
		CART:
			done[CART] = true
			art.load_mesh.hide()
			if unload:
				for i in 3:
					game.deposits.drop(freight[i],rooms[CART].to_global(Vector3((i-1)*0.58,1.1,0.45)))
			else: game.cash += 480
			game.menu.dismiss()
			game.message(Loc.t("화물 하역 완료   ·   F로 광물을 주우세요") if unload else Loc.t("화물 운송 완료   ·   480원 획득"))
		_: return
	game.sound.play("sale")
	game.SaveData.write(game)
