extends RefCounted

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
const Offer = preload("res://shop_offer.gd")
const FRONT = Vector3(9.6,0.5,4.6)
const COST = 1500
const EXPANSION = [2400,4800]
const PACK = 1440.0
const COMPANIES = ["산맥 전선","유리빛 광학","북부 제련소"]
var g
var level = 0
var fuel = 2880.0
var active = {}
var fulfilled = []
var history = []
var report = {}
var tab = 0
var offset = 0
var ready = false

func state():
	return {"level":level,"fuel":fuel,"active":active,"fulfilled":fulfilled,"history":history,"report":report}

func restore(data):
	level = clampi(data.get("level",0),0,3)
	fuel = clampf(data.get("fuel",2880.0),0,capacity())
	active = data.get("active",{})
	fulfilled = data.get("fulfilled",[])
	history = data.get("history",[])
	report = data.get("report",{})

func setup(game):
	g = game
	if report.is_empty(): reset_report()
	if level>0: construct()
	prices()
	ready = true

func reset_report():
	report = {"day":g.social.day,"mined":0,"auto":0,"income":0,"expense":0,"fuel":0,"upkeep":0,"contracts":0}

func record(delta):
	if not ready: return
	if delta>0: report.income += delta
	else: report.expense -= delta

func next_day():
	history.push_front(report)
	history.resize(mini(7,history.size()))
	reset_report()
	fulfilled.clear()
	prices()

func prices():
	g.quality.rates.clear()
	if level==0: return
	for kind in Assay.FEED:
		g.quality.rates[kind] = rate(g.deposits.world_seed,g.social.day,kind)

static func rate(world,day,kind):
	return 92+posmod(hash([world,day,kind]),17)

func capacity():
	return (2+maxi(0,level-1))*PACK

func output():
	return 4+maxi(0,level-1)

func consume(dt,load_kw):
	if fuel<=0 or load_kw<=0: return
	fuel = maxf(0,fuel-dt*load_kw)
	if fuel<=0:
		g.building.services.rebuild()
		g.message(Loc.t("발전기 연료 소진 · 발전기에서 보급하세요"))

func finish():
	g.sound.play("sale")
	g.SaveData.write(g)
	if g.menu.visible: g.menu.refresh()

func refill():
	var b = g.building
	var at_unit = g.menu.shop==g.menu.FACILITY and b.placed.has(b.selected) and b.placed[b.selected].kind==8
	if not at_unit and not g.workshop.surface(): return
	if capacity()-fuel<PACK or not g.pay(120): return
	fuel += PACK
	report.fuel += 100
	report.upkeep += 20
	b.services.rebuild()
	finish()

func nearby():
	return level>0 and not g.lodge.inside and g.player.position.distance_to(FRONT)<2.35

func construct():
	var yard = Node3D.new()
	g.town.add_child(yard)
	yard.position = FRONT+Vector3.RIGHT*1.98
	yard.rotation.y = PI/2
	var local = yard.to_local(g.player.position)
	if absf(local.x)<2.25 and absf(local.z)<2.05 and absf(local.y)<3:
		g.player.position = FRONT+Vector3.LEFT*0.65
	var kit = g.village.kit
	g.village.field.office_built = true
	g.village.field.refresh()
	for stem in g.village.weather.flowers:
		if stem.position.x>7.7 and absf(stem.position.z-FRONT.z)<1.85: stem.hide()
	for i in 8:
		kit.beam(yard,Vector3(0,0.019,-1.79-i*0.29),Vector3(3.64 if i<3 else 1.65,0.047,0.282))
	g.box(yard,Vector3(0,1.15,0),Vector3(3.65,2.3,2.82),"33505a",true)
	for side in [-1,1]:
		kit.piece(yard,"Wall_UnevenBrick_Straight",Vector3(0,0,side*1.42),Vector3(1.85,0.78,0.55),0 if side==1 else PI)
		kit.piece(yard,"Wall_UnevenBrick_Straight",Vector3(side*1.83,0,0),Vector3(1.45,0.78,0.55),side*PI/2)
		kit.beam(yard,Vector3(side*1.75,1.22,-1.52),Vector3(0.19,2.44,0.2))
		kit.beam(yard,Vector3(0,2.98,side*0.84),Vector3(4.3,0.18,1.98)).rotation.x = side*0.32
		var glass = g.box(yard,Vector3(side*1.15,1.35,-1.54),Vector3(0.82,1.08,0.08),"ffca7b")
		glass.material_override.emission_enabled = true
		glass.material_override.emission = Color("f4aa56")*0.58
		kit.beam(yard,Vector3(side*1.15,0.75,-1.65),Vector3(1.0,0.08,0.29))
		for j in [-1,0,1]:
			kit.beam(yard,Vector3(side*1.15+0.43*j,1.35,-1.63),Vector3(0.062,1.18,0.09))
			kit.beam(yard,Vector3(side*1.15,1.35+0.55*j,-1.63),Vector3(0.91,0.065,0.09))
	kit.piece(yard,"Prop_Chimney2",Vector3(1.24,2.68,0.27),Vector3(0.68,0.52,0.68))
	kit.beam(yard,Vector3(0,1.05,-1.58),Vector3(1.03,2.1,0.14))
	g.box(yard,Vector3(0.34,1.05,-1.69),Vector3(0.09,0.23,0.11),"ffc658")
	g.box(yard,Vector3(0,2.42,0),Vector3(3.9,0.48,3.1),"152f39")
	g.box(yard,Vector3(0,2.42,-1.63),Vector3(3.6,0.52,0.18),"17646a")
	g.lodge.placard(yard,"광산 사무실",Vector3(0,2.42,-1.74),0.0051,PI)
	for i in range(1,level): extension(i)

func extension(i):
	var kit = g.village.kit
	var spot = FRONT+Vector3(2.2,0,2.5 if i==1 else -2.5)
	kit.piece(g.town,"Prop_Crate",spot,Vector3.ONE*0.85)
	kit.piece(g.town,"Prop_Crate",spot+Vector3.RIGHT*1.05,Vector3.ONE*0.69,0.28)

func invest():
	if not g.workshop.surface() or level>=3: return
	if not g.pay(COST if level==0 else EXPANSION[level-1]): return
	level += 1
	if level==1:
		construct()
		prices()
	else: extension(level-1)
	g.building.services.rebuild()
	finish()

func required(kind):
	return active.count_needed if active.get("kind",-1)==kind else 0

func available(kind):
	if g.held.has(kind): return 0
	return maxi(0,g.bag.count(kind)-g.lodge.required(kind)-g.orders.required(kind)-g.forge.required(kind))

func offer(i):
	var kind = [0,2,9 if g.progress.record>=49 else 0][i]
	if i==1 and g.progress.record>=22 and g.social.day%2==0: kind = 4
	var count = [3,2,4][i]
	var premium = [30,35,45][i]
	return {"company":i,"kind":kind,"count_needed":count,"day":g.social.day,
		"rate":g.quality.rates[kind],"premium":premium}

func accept(i):
	if not level or not g.workshop.surface() or not active.is_empty() or i not in range(3) or i in fulfilled: return
	active = offer(i)
	finish()

func cancel():
	if not g.workshop.surface() or active.is_empty(): return
	active = {}
	finish()

func payout(job):
	# Deliver lowest grades first. Pay for the actual grades removed.
	var k = job.kind
	var owned = g.bag.count(k)
	var base = 0
	for n in job.count_needed:
		var grade = g.quality.lowest(k,owned-n) if n<owned else 0
		base += g.quality.value(k,grade)
	return roundi(base*job.rate*(100+job.premium)/10000.0)

func deliver():
	if active.is_empty() or not g.workshop.surface(): return
	var k = active.kind
	if available(k)<active.count_needed: return
	var amount = payout(active)
	for i in active.count_needed: g.quality.take(g.bag,k)
	g.cash += amount
	report.contracts += amount
	fulfilled.append(active.company)
	active = {}
	g.guide.sold = true
	finish()

func open(index=0):
	tab = index
	offset = 0
	g.menu.show_page(g.menu.OFFICE)

func money(n):
	return ("−" if n<0 else "")+g.hud.money(absi(n))

func row(m,title,detail,price,tag,callback,enabled):
	var button = m.choice("",callback if callback.is_valid() else g.menu.refresh)
	Offer.new().summary(button,g,title,detail,price,tag)
	button.disabled = not enabled
	button.custom_minimum_size.y = 66

func panel(m):
	var surface = g.workshop.surface()
	m.title.text = Loc.t("광산 사무실")+("   Lv. %d"%level if level else "")
	m.balance.text = Loc.t("%d일차   ·   잔액 %s")%[g.social.day,money(g.cash)]
	m.info.text = Loc.t("지상에서 관리할 수 있어요") if not surface else ""
	if not level:
		row(m,Loc.t("사무실 건설"),Loc.t("집 동쪽 · 일일 결산, 기업 계약, 시세와 전력 관리"),money(COST),Loc.t("건설"),invest,surface and g.cash>=COST)
		m.choice(Loc.t("마을 관리"),g.town.open)
		return
	var nav = HBoxContainer.new()
	m.options.add_child(nav)
	for i in 4:
		var btn = m.choice(Loc.t(["일일 결산","광물 시세","기업 계약","설비 투자"][i]),open.bind(i),nav)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.select_tab(btn,tab==i)
	match tab:
		0:
			var r = report if offset==0 else history[offset-1]
			var bar = HBoxContainer.new()
			m.options.add_child(bar)
			for direction in [1,-1]:
				var btn = m.choice(Loc.t("← 이전 일자" if direction==1 else "다음 일자 →"),browse.bind(direction),bar)
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.disabled = offset+direction<0 or offset+direction>history.size()
			row(m,Loc.t("%d일차 채굴 기록")%r.day,Loc.t("직접 채굴 %d개 · 자동 채굴 %d개")%[r.mined,r.auto],Loc.t("합계 %d개")%[r.mined+r.auto],"",Callable(),false)
			row(m,Loc.t("총수입"),Loc.t("기업 납품 %s 포함")%money(r.contracts),money(r.income),"",Callable(),false)
			row(m,Loc.t("총지출"),Loc.t("연료 %s · 정비 %s 포함")%[money(r.fuel),money(r.upkeep)],money(r.expense),"",Callable(),false)
			m.info.text = Loc.t("순현금 흐름   %s")%money(r.income-r.expense)
		1:
			m.info.text = Loc.t("일반 원석 기준 · 매일 자정 변동 · 상점 보너스 별도")
			var scroll = ScrollContainer.new()
			scroll.custom_minimum_size.y = 295
			m.options.add_child(scroll)
			var list = VBoxContainer.new()
			list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(list)
			for k in Assay.FEED:
				var rate_now = g.quality.rates[k]
				var label = Label.new()
				label.text = "  %s    ·    %s    →    %s    (%+d%%)"%[g.LOOT[k],money(g.VALUES[k]),money(g.quality.market(k,g.VALUES[k])),rate_now-100]
				label.modulate = Color("82edcd" if rate_now>=100 else "ffbf99")
				label.add_theme_font_size_override("font_size",18)
				list.add_child(label)
		2:
			if surface: m.info.text = Loc.t("회사별 하루 1회 · 수락 시 시세 고정 · 낮은 등급부터 납품")
			for i in 3:
				var signed = active.get("company",-1)==i
				if not signed and not active.is_empty(): continue
				var job = active if signed else offer(i)
				var k = job.kind
				var detail = "%s  %d/%d   ·   %d%%  +%d%%"%[g.LOOT[k],mini(available(k),job.count_needed),job.count_needed,job.rate,job.premium]
				var tag = Loc.t("납품" if signed else "수락")
				if i in fulfilled: tag = Loc.t("납품 완료")
				row(m,Loc.t(COMPANIES[i]),detail,money(payout(job)),tag,deliver if signed else accept.bind(i),surface and i not in fulfilled and (not signed or available(k)>=job.count_needed))
			if not active.is_empty(): m.choice(Loc.t("계약 취소"),cancel).disabled = not surface
		3:
			if surface: m.info.text = Loc.t("전체 발전기 공용 · 실제 소비 전력에 비례해 연료 사용")
			fuel_row(m,surface)
			if level<3:
				var cost = EXPANSION[level-1]
				row(m,Loc.t("사무실 확장"),Loc.t("발전기당 +1 kW · 연료 저장량 +1통"),money(cost),Loc.t("확장"),invest,surface and g.cash>=cost)
			m.choice(Loc.t("마을 관리"),g.town.open)

func fuel_row(m,allowed):
	var services = g.building.services
	var kw = services.load_kw
	var detail = Loc.t("부하 %d kW · 연료 %d%% · 발전기당 %d kW")%[kw,ceili(100*fuel/capacity()),output()]
	row(m,Loc.t("연료 1통 + 정비"),detail,money(120),Loc.t("보급") if capacity()-fuel>=PACK else Loc.t("저장 공간 부족"),refill,allowed and capacity()-fuel>=PACK and g.cash>=120)

func browse(delta):
	offset = clampi(offset+delta,0,history.size())
	g.menu.refresh()
