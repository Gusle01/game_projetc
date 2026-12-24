extends RefCounted

const Loc = preload("res://locales.gd")

enum { LUCK, COPY, THRIFT, BURST, MAGNET, DRAIN }
const EVERY = 8
const _TITLES = ["새싹 삽","지맥 곡괭이","폭풍 드릴","일식 드릴"]
static var TITLES:
	get: return Loc.group("engraving.TITLES", _TITLES)

const _INNATE = ["채굴 체력 −1","채굴 반경 +0.15m","채굴 간격 −6%","줍기 거리 +0.4m"]
static var INNATE:
	get: return Loc.group("engraving.INNATE", _INNATE)

const _NAMES = ["행운","복제","절약","폭발","자력","흡수"]
static var NAMES:
	get: return Loc.group("engraving.NAMES", _NAMES)

const VALUES = [[5,9,14],[8,14,20],[20,32,45],[8,14,20],[0.5,1.0,1.5],[10,18,26]]
const PRICES = [0,200,450,800]
const SWAP = 150
var game
var tiers = [0,0,0,0]
var options = [-1,-1,-1,-1]
var stones = 0
var collected = 0
var rng = RandomNumberGenerator.new()
var banner = ""
var remaining = 0.0

func state():
	return {"tiers":tiers,"options":options,"stones":stones,"collected":collected}

func restore(data):
	for key in state():
		if data.has(key): set(key,data[key])

func announce(text):
	banner = game.keys.text(text)
	remaining = 1.6

func collect(key):
	# Only original terrain cells count. Re-drops and generated loot have integer keys.
	if not key is Vector3i: return
	collected += 1
	if collected==EVERY:
		collected = 0
		stones += 1
		announce(Loc.t("각인석 +1   ·   장비 각인 [K]"))

func title(i):
	return TITLES[i] if tiers[i]>0 else game.forge.label(i)

func active(i):
	return i==game.equipped and tiers[i]>0

func power(id):
	var i = game.equipped
	return VALUES[id][tiers[i]-1] if options[i]==id and tiers[i]>0 else 0

func proc(id):
	var chance = power(id)
	return chance>0 and rng.randi_range(0,99)<chance

func describe(id,tier):
	var v = VALUES[id][tier-1]
	match id:
		LUCK: return Loc.t("%d%% 확률로 희귀 광물 추가") % v
		COPY: return Loc.t("%d%% 확률로 광물 1개 복제") % v
		THRIFT: return Loc.t("%d%% 확률로 체력 소모 없음") % v
		BURST: return Loc.t("%d%% 확률로 반경 +0.8m") % v
		MAGNET: return Loc.t("줍기 거리 +%.1fm") % v
		_: return Loc.t("%d%% 확률로 체력 6 회복") % v

func next_tier(i,id):
	return tiers[i]+1 if options[i]==id or tiers[i]==0 else tiers[i]

func price(i,id):
	return SWAP if tiers[i]>0 and id!=options[i] else PRICES[mini(3,next_tier(i,id))]

func required(i,id):
	return 1 if id!=options[i] else next_tier(i,id)

func reason(i,id):
	if i<0 or i>=4 or id<0 or id>=NAMES.size(): return Loc.t("장비와 옵션을 선택하세요")
	if not game.forge.owned(i): return Loc.t("장비를 먼저 획득하세요")
	if next_tier(i,id)>3: return Loc.t("최고 등급 달성")
	if not game.workshop.surface(): return Loc.t("지상에서 각인할 수 있어요")
	if stones<required(i,id): return Loc.t("각인석 %d개 부족") % (required(i,id)-stones)
	if game.cash<price(i,id): return game.hud.money(price(i,id)-game.cash)+Loc.t(" 부족")
	return ""

func inscribe(i,id):
	if not reason(i,id).is_empty(): return false
	game.cash -= price(i,id)
	stones -= required(i,id)
	tiers[i] = next_tier(i,id)
	options[i] = id
	if i==game.equipped: game.equip(i)
	game.sound.play("forged")
	game.SaveData.write(game)
	return true

func rare_at(depth):
	if depth<49: return 2
	if depth<100: return 11
	if depth<150: return 17
	if depth<201: return 23
	if depth<251: return 34
	if depth<301: return 37
	if depth<370: return 42
	if depth<440: return 44
	return 46

func spend_stamina():
	if proc(THRIFT):
		announce(Loc.t("절약   ·   체력 소모 없음"))
	else:
		game.stamina = maxf(0,game.stamina-game.workshop.stamina_cost())

func after_dig(removed,ore,burst):
	if burst:
		announce(Loc.t("폭발   ·   채굴 반경 +0.8m"))
		if not game.tool.reduced and DisplayServer.get_name()!="headless":
			game.mining.spray(Vector3(removed[0]),Vector3.UP,2,Color("ffb04d"),13,4.6,true,true)
	elif proc(DRAIN):
		var before = game.stamina
		game.stamina = minf(game.maximum,before+6)
		announce(Loc.t("흡수   ·   체력 +%d") % roundi(game.stamina-before))
	elif ore>=0 and (proc(COPY) or proc(LUCK)):
		# Use the original piece's position, never a protected or unmined cell.
		for cell in removed:
			if game.deposits.ores.get(cell)!=ore or not game.deposits.loose.has(cell): continue
			var id = options[game.equipped]
			var extra = ore if id==COPY else rare_at(-cell.y)
			var body = game.deposits.drop(extra,Vector3(cell)+Vector3.UP*0.25)
			body.apply_central_impulse(Vector3(1.3,2,0.4))
			announce(Loc.t("%s   ·   %s +1   [F] 줍기") % [NAMES[id],game.LOOT[extra]])
			break
