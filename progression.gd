extends RefCounted

const Loc = preload("res://locales.gd")

const _LABELS = ["채굴력","채굴 속도","채굴 범위","행운","이동 속도","수집 거리"]
static var LABELS:
	get: return Loc.group("progression.LABELS", _LABELS)

const _EFFECTS = ["단단한 층의 지연 감소","작업 속도 +12%","반경 +0.15m","고급 감정 확률 +5%p","이동 +8%","줍기 거리 +0.35m"]
static var EFFECTS:
	get: return Loc.group("progression.EFFECTS", _EFFECTS)

const COST = [350,500,550,450,250,300]
const MAX_LEVEL = 4
const DEPTH_RELIEF = 0.25
const SPEED_GAIN = 0.12
const RADIUS_GAIN = 0.15
var levels = [0,0,0,0,0,0]
var appraisals = 0
var events = {}
var record = 0.0
var order = []
var game

func setup(owner):
	game = owner
	if not game.layout.data.is_empty(): DEPTHS = game.layout.data.events
	var rng = RandomNumberGenerator.new()
	rng.seed = game.deposits.world_seed ^ 627
	order = range(10)
	for i in range(9,0,-1):
		var j = rng.randi_range(0,i)
		var old = order[i]
		order[i] = order[j]
		order[j] = old

func upgrade(i):
	if i<3:
		game.forge.attempt(i+4)
		return
	if levels[i]>=MAX_LEVEL or not game.pay(game.social.price(3,COST[i]*(1+levels[i]))): return
	levels[i] += 1
	game.message(Loc.t("%s 강화 완료   ·   Lv.%d") % [LABELS[i],levels[i]])
	game.sound.play("sale")
	game.SaveData.write(game)

func delay(depth,tool_id=game.equipped):
	var hard = clampf((depth-48.0)/152,0,1)
	return game.DELAYS[tool_id]*(1+hard*(1-levels[0]*DEPTH_RELIEF))/(1+SPEED_GAIN*levels[1])

func appraise():
	var slot = game.bag.find(game.Catalog.SEALED)
	if slot<0 or not game.pay(80): return
	var rng = RandomNumberGenerator.new()
	rng.seed = game.deposits.world_seed ^ (appraisals+9201)
	var roll = rng.randf()
	var kind = 32 if roll < 0.05+0.02*levels[3] else (31 if roll < 0.35+0.05*levels[3] else 30)
	appraisals += 1
	game.bag[slot] = kind
	game.discover(kind,"sale")
	game.message(Loc.t("감정 완료   ·   %s %s   %d원") % [game.Catalog.LABELS[game.Catalog.TIERS[kind]],game.LOOT[kind],game.VALUES[kind]])
	game.SaveData.write(game)

var DEPTHS = [52,61,82,94,105,115,138,151,163,194]
const REPORTS = [
	"광부의 비상금 · 350원 발견","야간 작업 도시락 · 빵 3개",
	"지하 온천 · 체력 회복과 최대 체력 +5","여행 상인의 선물 · 가방 2칸 확장",
	"숨은 감정소 · 봉인된 유물 1개","정비 로봇 · 채굴 속도 강화",
	"지하 우체국 · 미수령 수당 500원","두더지의 비축 식량 · 빵 2개와 체력 회복",
	"반딧불이 길잡이 · 수집 거리 강화","잃어버린 부적 · 행운 강화"
]

func event_text(i):
	var report = events.get(i,"미발견")
	var extra = " · 보관칸 +1"
	if report.ends_with(extra): return Loc.t(report.trim_suffix(extra))+Loc.t(extra)
	return Loc.t(report)

func cross(depth):
	var previous = record
	record = maxf(record,minf(depth,game.terrain.LIMIT))
	if previous<game.terrain.LIMIT and record>=game.terrain.LIMIT:
		game.message(Loc.t("500m 도달!   J에서 탐험 배지를 확인하세요"))
		game.sound.play("sale")
		game.SaveData.write(game)
	elif previous<300 and record>=300:
		game.message(Loc.t("300m 돌파!   %dm에서 지하 호수를 찾아보세요") % game.expedition.depth(7))
	elif previous<200 and record>=200:
		game.message(Loc.t("200m 돌파!   %dm에서 울리는 수정의 소리") % game.expedition.depth(5))
		game.sound.play("sale")
		game.SaveData.write(game)
	for i in DEPTHS.size():
		if depth<DEPTHS[i]: break
		if events.has(i): continue
		var event = order[i]
		var report = REPORTS[event]
		match event:
			0: game.cash += 350
			1: game.bread += 3
			2:
				game.maximum += 5
				game.stamina = game.maximum
			3: game.capacity += 2
			4:
				if game.bag.size()==game.capacity:
					game.capacity += 1
					report += " · 보관칸 +1"
				game.bag.append(game.Catalog.SEALED)
				game.discovered[game.Catalog.SEALED] = true
			5,8,9:
				var stat = {5:1,8:5,9:3}[event]
				if levels[stat]<MAX_LEVEL:
					levels[stat] += 1
					if stat==1:
						game.forge.misses[5] = 0
						if game.forge.target==5 and levels[stat]==MAX_LEVEL: game.forge.target = -1
				else:
					game.cash += 750
					report = "이미 최대 단계 · 대신 750원 획득"
			6: game.cash += 500
			7:
				game.bread += 2
				game.stamina = game.maximum
		events[i] = report
		game.message(Loc.t("탐험 사건   ·   ")+event_text(i))
		game.sound.play("find")
		game.SaveData.write(game)
		break
