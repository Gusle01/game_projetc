extends Node3D

const Loc = preload("res://locales.gd")

const Offer = preload("res://shop_offer.gd")
const _NAMES = ["자동 채굴기","광물 정제소","집 확장 · 다락 창고"]
static var NAMES:
	get: return Loc.group("town.NAMES", _NAMES)

const COST = [1200,800,1800]
const _DETAILS = ["기본 45초마다 구리 1개   ·   별도 보관","기본 25초에 광물 3개 정제   ·   판매가 상승","구리 보관 6 → 15개   ·   완제품 3 → 8개"]
static var DETAILS:
	get: return Loc.group("town.DETAILS", _DETAILS)

const MINE_SECONDS = 45.0
const REFINE_SECONDS = 25.0
const ORES = [0,2,9]
const _GOODS = ["구리 주괴","수정 렌즈","강철 주괴"]
static var GOODS:
	get: return Loc.group("town.GOODS", _GOODS)

const PRICE = [300,510,720]
const _STAGES = ["개척지","광산 마을","공업 마을","황금 광산 도시"]
static var STAGES:
	get: return Loc.group("town.STAGES", _STAGES)

const MILESTONES = [0,2,5,8]
var game
var art = preload("res://town_art.gd").new()
var built = [false,false,false]
var copper = 0
var mined = 0.0
var recipe = -1
var refined = 0.0
var stock = [0,0,0]
var automatic = false
var tab = 0
var feedback = ""

func setup(owner):
	game = owner
	add_child(art)
	art.setup(self)

func nearby():
	for i in 2:
		if built[i] and game.player.position.distance_to(art.FRONT[i])<2.3: return true
	return false

func points():
	return built.count(true)+game.lodge.expanded.size()

func level():
	var result = 0
	for i in MILESTONES.size():
		if points()>=MILESTONES[i]: result = i
	return result

func speed_factor():
	return 1.0+0.1*(level()+int(game.social.crafted[2]))

func capacity():
	return 15 if built[2] else 6

func slots():
	return 8 if built[2] else 3

func units():
	return stock[0]+stock[1]+stock[2]

func revenue():
	var total = 0
	for i in stock.size(): total += stock[i]*PRICE[i]
	return total

func available(i):
	var kind = ORES[i]
	return game.bag.count(kind)-game.reserved(kind)+(copper if i==0 else 0)

func start_auto():
	if automatic and recipe<0 and units()<slots() and copper>=3:
		copper -= 3
		recipe = 0

# Store fractional progress so a village upgrade also speeds up the current cycle.
func tick(dt):
	if not built[0] and not built[1]: return
	var work = dt*speed_factor()
	if built[0] and copper<capacity():
		mined += work/MINE_SECONDS
		if mined>=1.0:
			mined -= 1.0
			copper += 1
			game.office.report.auto += 1
	if recipe>=0:
		refined += work/REFINE_SECONDS
		if refined>=1.0:
			stock[recipe] += 1
			refined = 0.0
			recipe = -1
			if units()==slots(): game.message(Loc.t("정제 창고가 가득 찼어요   ·   지상에서 P로 판매"))
	start_auto()
	art.animate(dt)

func finish(text):
	feedback = text
	game.sound.play("sale")
	game.SaveData.write(game)
	if game.menu.visible and game.menu.shop==game.menu.TOWN: game.menu.refresh()

func build(i):
	if not game.workshop.surface() or built[i] or not game.pay(COST[i]): return
	built[i] = true
	art.construct(i)
	art.decorate()
	finish(NAMES[i]+Loc.t(" 완공   ·   집에서 새 시설을 확인하세요"))

func refine(i):
	if not game.workshop.surface() or not built[1] or recipe>=0 or units()>=slots() or available(i)<3: return
	var machine = mini(3,copper) if i==0 else 0
	copper -= machine
	for n in 3-machine: game.quality.take(game.bag,ORES[i])
	recipe = i
	finish(GOODS[i]+Loc.t(" 정제 시작   ·   창을 닫으면 작업이 진행됩니다"))

func toggle():
	if not game.workshop.surface() or not built[0] or not built[1]: return
	automatic = not automatic
	start_auto()
	finish(Loc.t("채굴기 구리 3개마다 자동 정제합니다") if automatic else Loc.t("자동 정제 해제   ·   진행 중인 작업은 마칩니다"))

func sell(raw):
	if not game.workshop.surface(): return
	var amount = game.quality.market(0,copper*game.VALUES[0]) if raw else revenue()
	if amount<=0: return
	if raw: copper = 0
	else: stock.fill(0)
	game.cash += amount
	start_auto()
	finish(Loc.t("판매 완료   +")+game.hud.money(amount))

func state():
	return {"built":built,"copper":copper,"mined":mined,"recipe":recipe,"refined":refined,"stock":stock,"auto":automatic}

func restore(data):
	if not data is Dictionary: return
	for i in 3:
		if data.get("built") is Array and data.built.size()>i: built[i] = data.built[i]==true
	if built[0]:
		copper = clampi(data.get("copper",0),0,capacity())
		mined = clampf(data.get("mined",0.0),0.0,0.999999)
	if built[1]:
		if data.get("stock") is Array:
			for i in mini(data.stock.size(),3): stock[i] = clampi(data.stock[i],0,slots()-units())
		recipe = data.get("recipe",-1)
		if recipe not in [0,1,2] or units()>=slots(): recipe = -1
		if recipe>=0: refined = clampf(data.get("refined",0.0),0.0,0.999999)
		automatic = built[0] and data.get("auto",false)

func open():
	switch(1 if built[0] or built[1] else 0)

func switch(index):
	tab = index
	feedback = ""
	game.menu.show_page(game.menu.TOWN)

func panel(m):
	var rank = level()
	var surface = game.workshop.surface()
	m.title.text = STAGES[rank]+"    ·    Lv. %d" % (rank+1)
	var goal = Loc.t("최고 단계") if rank==3 else Loc.t("다음 단계까지 시설·상점 %d곳") % (MILESTONES[rank+1]-points())
	m.balance.text = Loc.t("%s     ·     생산 속도 +%d%%     ·     %s") % [goal,roundi((speed_factor()-1.0)*100),game.hud.money(game.cash)]
	var nav = HBoxContainer.new()
	m.options.add_child(nav)
	for i in 2:
		var b = m.choice([Loc.t("시설 건설   %d / 3") % built.count(true),Loc.t("생산과 판매   %d / %d") % [units(),slots()]][i],switch.bind(i),nav)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i==tab:
			b.add_theme_stylebox_override("normal",m.style("936031"))
			b.add_theme_color_override("font_color",Color("fff0bd"))
	m.choice(Loc.t("광산 사무실"),game.office.open,nav).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.info.text = feedback if feedback else (Loc.t("집과 상점을 확장하면 채굴과 정제가 빨라집니다") if tab==0 else Loc.t("플레이 중에만 가동   ·   채굴기 → 가방 순서로 사용   ·   보관분 제외"))
	if not surface: m.info.text = Loc.t("지하에서는 현황만 볼 수 있어요   ·   지상에서 관리하세요")
	if tab==0:
		for i in 3:
			var blocked = Loc.t("완공") if built[i] else ("" if surface else Loc.t("지상 전용"))
			Offer.new().attach(m.choice("",build.bind(i)),game,NAMES[i],DETAILS[i],0 if built[i] else COST[i],-1,false,blocked)
		return
	var speed = speed_factor()
	var mining = Loc.t("보관함 가득 참") if copper==capacity() else Loc.t("다음 구리까지 %d초") % ceili((1-mined)*MINE_SECONDS/speed)
	var furnace = Loc.t("완제품 가득 참") if units()==slots() else Loc.t("정제 대기 중")
	if recipe>=0: furnace = Loc.t("%s   ·   %d초 남음") % [GOODS[recipe],ceili((1-refined)*REFINE_SECONDS/speed)]
	for raw in [true,false]:
		var i = 0 if raw else 1
		var amount = game.quality.market(0,copper*game.VALUES[0]) if raw else revenue()
		var b = m.choice("",sell.bind(raw))
		var label = Loc.t("채굴기 구리   %d / %d") % [copper,capacity()] if raw else Loc.t("완제품   %d / %d") % [units(),slots()]
		var detail = mining if raw else furnace
		Offer.new().summary(b,game,label,detail if built[i] else NAMES[i]+Loc.t(" 건설 필요"),game.hud.money(amount),Loc.t("모두 판매") if amount else Loc.t("판매 대기"))
		b.disabled = not surface or amount==0
	if built[1]:
		var row = HBoxContainer.new()
		m.options.add_child(row)
		for i in 3:
			var b = m.choice(Loc.t("%s  %d / 3\n정제 후 %s") % [game.LOOT[ORES[i]],available(i),game.hud.money(PRICE[i])],refine.bind(i),row)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not surface or recipe>=0 or units()>=slots() or available(i)<3
			b.tooltip_text = Loc.t("%s  ·  보유 %d개  ·  %d초  ·  채굴기 우선, 부족분은 가방에서 사용") % [GOODS[i],stock[i],ceili(REFINE_SECONDS/speed)]
	if built[0] and built[1]:
		m.choice(Loc.t("자동 정제   %s     ·     채굴기 구리만 사용") % (Loc.t("켜짐") if automatic else Loc.t("꺼짐")),toggle).disabled = not surface
	if not built[0] and not built[1]: m.choice(Loc.t("첫 시설 건설하기"),switch.bind(0))
