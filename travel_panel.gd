extends RefCounted

const Loc = preload("res://locales.gd")
const Offer = preload("res://shop_offer.gd")

func row(m):
	var box = HBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	m.options.add_child(box)
	return box

func button(m,parent,label,callback,active=false):
	var b = m.choice(label,callback,parent)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",17)
	if active: b.add_theme_stylebox_override("normal",m.style("197463"))
	return b

func cell(parent,label,value,warning=false):
	var box = PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style = StyleBoxFlat.new()
	style.bg_color = Color("403438" if warning else "173944")
	style.set_corner_radius_all(9)
	style.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel",style)
	parent.add_child(box)
	var stack = VBoxContainer.new()
	box.add_child(stack)
	for i in 2:
		var l = Label.new()
		l.text = label if i==0 else str(value)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size",16 if i==0 else 22)
		l.modulate = Color("cbdce2" if i==0 else ("ffbe91" if warning else "8ef1cf"))
		stack.add_child(l)

func select(t,page):
	t.confirming = false
	t.page = page
	t.game.menu.refresh()

func draw(t,m):
	var g = t.game
	m.title.text = Loc.t("탐험 준비") if t.page==0 else Loc.t("승강기 노선")
	m.balance.text = Loc.t("소지금  ")+g.hud.money(g.cash)
	if t.debt: m.balance.text += Loc.t("   ·   미납 %s") % g.hud.money(t.debt)
	if t.confirming:
		preview(t,m)
		return
	var tabs = row(m)
	button(m,tabs,Loc.t("탐험 준비"),select.bind(t,0),t.page==0)
	button(m,tabs,Loc.t("승강기 노선")+"   ·   %dm" % t.LIMITS[t.tier],select.bind(t,1),t.page==1)
	if t.page==0: inventory(t,m)
	else: routes(t,m)
	if t.underground():
		var b = button(m,row(m),Loc.t("구조 요청   ·   비용 확인")+"   "+g.hud.money(t.fee()),t.request)
		b.add_theme_stylebox_override("normal",m.style("71403d"))

func inventory(t,m):
	var g = t.game
	var top = row(m)
	cell(top,Loc.t("체력"),"%d / %d" % [g.stamina,g.maximum],g.stamina<=g.maximum*0.3)
	cell(top,Loc.t("빵"),g.bread)
	cell(top,Loc.t("횃불"),g.building.kits.get(0,0),not g.building.kits.get(0,0))
	var kit = row(m)
	cell(kit,Loc.t("사다리"),("%d   ·   ≤ %dm" % [t.stock,t.stock*t.LENGTH]) if t.stock else "0",not t.stock)
	cell(kit,Loc.t("귀환석")+"   ·   5s",t.stones,not t.stones and not t.swift)
	cell(kit,Loc.t("강화 귀환석")+"   ·   2s",t.swift)
	var actions = row(m)
	button(m,actions,Loc.t("사다리 제작   ·   목재 %d / 5") % g.building.wood,t.craft.bind(0),g.guide.teach_craft()).disabled = not t.craftable(0)
	if t.stones+t.swift:
		button(m,actions,Loc.t("R %d초   ·   귀환석 전환") % t.duration(),t.switch_stone).disabled = not (t.swift and t.stones)
	if g.lodge.inside and t.blueprint:
		for i in [1,2]:
			button(m,row(m),Loc.t("귀환석 제작   ·   수정 2 + 구리 1") if i==1 else Loc.t("강화 귀환석 제작   ·   귀환석 1 + 비취 1 + 자수정 1"),t.craft.bind(i)).disabled = not t.craftable(i)
	m.info.text = g.guide.return_tip()
	if g.lodge.inside and not t.blueprint: m.info.text = Loc.t("철물점에서 귀환석 설계도를 구매하세요")
	elif g.guide.teach_craft(): m.info.text = Loc.t("목재 5개로 사다리 1개 제작 · 최대 %dm") % t.LENGTH
	elif g.guide.learning() and t.stock and not t.underground(): m.info.text = Loc.t("지하에서 Z로 설치하고 W로 오르세요")
	elif not t.underground() and t.stock+t.swift+t.stones==0: m.info.text = Loc.t("귀환 장비 없음   ·   계단처럼 파고 W + Space로 올라오세요")

func routes(t,m):
	var here = t.station()
	var ready = t.at_terminal() or t.stations.has(here)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",8)
	m.options.add_child(grid)
	button(m,grid,Loc.t("지상"),t.ride.bind(-1)).disabled = not t.stations.has(here)
	for i in t.ROUTE:
		var built = t.stations.has(i)
		var locked = t.DEPTHS[i]>t.LIMITS[t.tier]
		var install = not built and not locked and here==i and t.game.player.is_on_floor()
		var label = Loc.t("승강기 증설 필요") if locked else Loc.t("현장에서 설치")
		if built: label = Loc.t("현재 위치") if i==here else Loc.t("탑승")
		elif install: label = Loc.t("정거장 설치")
		var b = button(m,grid,"%dm   ·   " % t.DEPTHS[i]+label,t.install_stop.bind(i) if install else t.ride.bind(i),install)
		b.disabled = not install and not (built and ready and here!=i)
	m.info.text = Loc.t("루카에게 건설 후 해당 깊이 바닥에서 V로 설치")
	if t.at_terminal() and t.game.lodge.expanded.has(4): legacy(t,m)
	if ready and not t.stations.is_empty(): m.info.text = Loc.t("개통한 역을 선택하세요")
	elif not ready and not t.underground(): m.info.text = Loc.t("지상 승강기에서 루카와 대화하세요")

func preview(t,m):
	var g = t.game
	m.title.text = Loc.t("구조 요청")
	var item = t.rescue_item()
	var left = g.cash-t.fee()+(g.VALUES[item] if item>=0 else 0)
	var cost = row(m)
	cell(cost,Loc.t("구조비 20% · 최소 50원"),g.hud.money(t.fee()),true)
	cell(cost,Loc.t("매각"),g.LOOT[item]+" ×1" if item>=0 else "—",item>=0)
	cell(cost,Loc.t("추가 미납") if left<0 else Loc.t("남은 돈"),g.hud.money(abs(left)),left<0)
	m.info.text = Loc.t("장비와 보관품 보호   ·   미납금은 다음 가방 판매에서 차감")
	var buttons = row(m)
	button(m,buttons,Loc.t("취소"),select.bind(t,t.page),true)
	button(m,buttons,Loc.t("구조 요청"),t.request).add_theme_stylebox_override("normal",m.style("93473e"))

func shop(t,m):
	var g = t.game
	button(m,row(m),Loc.t("승강기 노선")+"   ·   %dm" % t.LIMITS[t.tier],t.open.bind(1))
	for i in 4:
		var needs = []
		if i==0: needs.append(Loc.t("목재 %d") % g.building.wood+"/5")
		if i==2: needs.append(Loc.t("강철 주괴")+" %d/2" % g.town.stock[2])
		for k in t.PARTS[i]: needs.append(g.LOOT[k]+" %d/%d" % [g.social.free_count(k),t.PARTS[i][k]])
		var title = Loc.t(t.NAMES[i])+"   ·   %dm" % t.LIMITS[i+1]
		var cost = g.social.price(4,t.PRICES[i])
		if i==t.tier:
			Offer.new().attach(m.action,g,title,"   +   ".join(needs),cost,preload("res://shop_symbol.gd").LIFT,true,Loc.t("재료 부족") if g.cash>=cost and not t.can_build() else "")
		else:
			var status = Loc.t("완성") if i<t.tier else "  +  ".join(needs)+"   ·   "+g.hud.money(cost)
			button(m,row(m),title+"     "+status,m.refresh).disabled = true
	if t.tier==4: m.action.hide()
	legacy(t,m)
	m.info.text = Loc.t("루카에게 건설 후 해당 깊이 바닥에서 V로 설치")

func legacy(t,m):
	var g = t.game
	if g.lift or g.express:
		var old = row(m)
		if g.lift: button(m,old,Loc.t("마지막 귀환 지점"),g.legacy_return.bind(false)).disabled = g.checkpoint==null
		if g.express: button(m,old,Loc.t("최심부로 이동"),g.legacy_return.bind(true)).disabled = g.deepest==null
