extends RefCounted

const Loc = preload("res://locales.gd")

const CHANCES = [90,75,60,45,35]
const _SOURCES = ["시작 장비","철물점  ·  220원","철물점  ·  500원","Q  ·  멈춘 시계 의뢰 보상"]
static var SOURCES:
	get: return Loc.group("forge.SOURCES", _SOURCES)

const MATERIALS = [
	[0,1,2,4,5], [0,2,9,10,11], [2,9,16,34,41], [5,16,34,43,45],
	[0,9,33,41], [1,10,36,43], [2,14,37,45]
]
const CHARM = 7
var game
var service = preload("res://tool_service.gd").new()
var pick = preload("res://pick_craft.gd").new()
var ranks = [0,0,0,0]
var misses = [0,0,0,0,0,0,0]
var charm = false
var target = -1
var result = ""
var rng = RandomNumberGenerator.new()

func state():
	return {"service":service.state(),"pick":pick.state(),"ranks":ranks,"misses":misses,"charm":charm,"target":target}

func restore(data):
	for i in 4: ranks[i] = int(game.workshop.upgrades[i]!=0)
	service.restore(data.get("service",{}))
	pick.restore(data.get("pick",{}))
	for key in ["ranks","misses","charm","target"]:
		if data.has(key): set(key,data[key])

func label(i):
	if i==1: return pick.title()
	if i==CHARM: return Loc.t("행운의 브로치")
	return game.TOOLS[i] if i<4 else game.progress.LABELS[i-4]

func owned(i):
	return i>=4 or [true,game.steel,game.drill,game.rewarded][i]

func level(i):
	if i==CHARM: return int(charm)
	return ranks[i] if i<4 else game.progress.levels[i-4]

func limit(i):
	if i==CHARM: return 1
	return 5 if i<4 else game.progress.MAX_LEVEL

func cost(i):
	if i==CHARM: return 1200
	var base = game.workshop.BASE[i] if i<4 else game.progress.COST[i-4]
	return base*(level(i)+1)

func recipe(i):
	if level(i)>=limit(i): return {}
	if i==CHARM: return {5:2,3:1}
	var kind = MATERIALS[i][level(i)]
	return {kind:2 if level(i)>=2 else 1}

func required(kind):
	if target<0: return 0
	return recipe(target).get(kind,0)

func available(kind):
	if game.held.has(kind): return 0
	return maxi(0,game.bag.count(kind)-game.lodge.required(kind)-game.orders.required(kind))

# Pull only the missing part of this recipe, after craft and order reservations.
func from_storage(i):
	var items = []
	var needs = recipe(i)
	for kind in needs:
		if game.held.has(kind): continue
		var reserved = game.lodge.required(kind)+game.orders.required(kind)
		var deficit = maxi(0,needs[kind]+reserved-game.bag.count(kind))
		for n in mini(game.workshop.cargo.count(kind),deficit): items.append(kind)
	return items

func withdraw(i):
	if not game.workshop.surface(): return
	var items = from_storage(i)
	if items.is_empty() or items.size()+game.bag.size()>game.capacity: return
	for k in items:
		game.quality.receive(game.workshop.cargo,game.workshop.cargo.find(k))
		game.bag.append(k)
	result = Loc.t("지상 창고에서 재료 %d개를 가져왔어요.") % items.size()
	game.sound.play("find")
	game.SaveData.write(game)

func reason(i):
	if not owned(i): return Loc.t("장비를 먼저 획득하세요")
	if level(i)>=limit(i): return Loc.t("완료")
	if not game.workshop.surface(): return Loc.t("지상에서 이용할 수 있어요")
	for k in recipe(i):
		if game.held.has(k): return Loc.t("Tab에서 ")+game.LOOT[k]+Loc.t(" 보관 해제")
		if available(k)<recipe(i)[k]: return Loc.t("재료 부족   ·   보관·제작·납품분 제외")
	if game.cash<cost(i): return Loc.t("%d원 부족") % (cost(i)-game.cash)
	return ""

func source(i):
	if i in [1,2]:
		return Loc.t("철물점  ·  ")+game.hud.money(game.social.price(1,game.PRICES.steel if i==1 else game.PRICES.drill))
	return SOURCES[i]

func bonus():
	return int(game.social.crafted[1])*5+int(charm)*10+int(game.discovered.has(47))*5+int(game.discovered.has(49))*5

func odds(i):
	if i==CHARM: return [100,0,0]
	if level(i)>=limit(i): return [0,100,0]
	var up = mini(100,CHANCES[level(i)]+bonus()+misses[i]*10)
	var down = mini(5,100-up) if level(i)==4 and not game.discovered.has(48) else 0
	return [up,100-up-down,down]

static func outcome(chances,roll):
	if roll<chances[0]: return 1
	return -1 if roll>=100-chances[2] else 0

func track(i):
	target = -1 if target==i or level(i)>=limit(i) else i
	game.SaveData.write(game)

func goal():
	if target<0 or level(target)>=limit(target): return ""
	var parts = []
	var needs = recipe(target)
	for k in needs: parts.append("%s %d/%d" % [game.LOOT[k],available(k),needs[k]])
	return Loc.t("%s   ·   %s   ·   %d원   [K]") % [label(target),"  ".join(parts),cost(target)]

func attempt(i):
	if not reason(i).is_empty(): return false
	var price = cost(i)
	var needs = recipe(i)
	var change = outcome(odds(i),rng.randi_range(0,99))
	game.cash -= price
	for k in needs:
		for n in needs[k]: game.quality.take(game.bag,k)
	if i==CHARM:
		charm = true
		result = Loc.t("브로치 제작 완료   ·   성공률 +10%p")
	else:
		if i<4:
			ranks[i] += change
			if ranks[i]>0: game.workshop.upgrades[i] |= 1
			if i==game.equipped and change!=0: game.equip(i)
		else: game.progress.levels[i-4] += change
		misses[i] = 0 if change>0 else misses[i]+1
		result = Loc.t("%s   ·   %s +%d   /   −%d원") % [[Loc.t("한 단계 하락"),Loc.t("단계 유지"),Loc.t("강화 성공")][change+1],label(i),level(i),price]
	if target==i and level(i)>=limit(i): target = -1
	game.sound.play(["lower","steady","forged"][change+1])
	game.SaveData.write(game)
	return true
