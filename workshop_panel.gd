extends RefCounted

const Loc = preload("res://locales.gd")

var menu
var w
var tab = 0
var transfer = preload("res://stock_transfer.gd").new()
var service_slot = 0
var forging = false

var refinery_panel = preload("res://refinery_panel.gd").new()
var overview = preload("res://facility_panel.gd").new()
const Offer = preload("res://shop_offer.gd")

func smith(callback):
	if callback.call() and not menu.game.tool.reduced: forging = true

func open(m,index=0):
	if index==1:
		m.book.open(m.game.equipped)
		return
	menu = m
	w = m.game.workshop
	if index==5: service_slot = m.game.equipped
	transfer.reset()
	tab = index
	menu.show_page(menu.WORKSHOP)

func perform(callback):
	callback.call()
	menu.refresh()

func row(i,text):
	menu.rows[i].show()
	menu.rows[i].text = text

func button(title,fn,disabled=false):
	var b = menu.choice(title,perform.bind(fn))
	b.disabled = disabled
	b.add_theme_color_override("font_disabled_color",Color("96b6ba"))
	return b

func draw():
	var g = menu.game
	menu.action.hide()
	menu.title.text = [Loc.t("마을 공방"),Loc.t("장비 강화"),Loc.t("지상 창고"),Loc.t("광석 가공실"),Loc.t("곡괭이 제작"),Loc.t("장비 정비")][tab]
	menu.balance.text = Loc.t("소지금  ")+g.hud.money(g.cash)+Loc.t("     ·     가방  %d / %d") % [g.bag.size(),g.capacity]
	if tab==2: menu.balance.text += Loc.t("     ·     창고  %d / %d") % [w.cargo.size(),w.CAPACITY[w.freight]]
	overview.workshop = w
	overview.queue_redraw()
	if forging:
		forging = false
		var show = preload("res://smith_show.gd").new()
		menu.options.add_child(show)
		show.setup(menu)
		return
	var nav = HBoxContainer.new()
	menu.options.add_child(nav)
	nav.add_theme_constant_override("separation",8)
	for i in 6:
		var b = menu.choice([Loc.t("운송과 탐사"),Loc.t("장비 강화"),Loc.t("창고 관리"),Loc.t("광석 가공실"),Loc.t("곡괭이 제작"),Loc.t("장비 정비")][i],open.bind(menu,i),nav)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		menu.select_tab(b,i==tab)
	match tab:
		5: draw_service()
		4: preload("res://pick_panel.gd").new().draw(self)
		3: refinery_panel.draw(self)
		0:
			menu.info.text = Loc.t("보관분, 제작·납품·강화 재료, 보물, 전설 등급과 미감정 유물은 가방에 남아요.")
			var blocked = "" if w.surface() else Loc.t("지상에서 구매 가능")
			if w.freight<w.FREIGHT.size():
				var label = Loc.t("운송기 확장") if w.freight else Loc.t("운송기 설치")
				var detail = Loc.t("창고 용량  %d칸  →  %d칸") % [w.CAPACITY[w.freight],w.CAPACITY[w.freight+1]]
				Offer.new().attach(button("",w.buy.bind(0)),g,label,detail,w.FREIGHT[w.freight],-1,false,blocked)
			if w.freight:
				var toggle = button("",w.toggle)
				Offer.new().summary(toggle,g,Loc.t("자동 발송"),Loc.t("지하에서 가방이 차면 창고로 보내요."),Loc.t("끄기") if w.automatic else Loc.t("켜기"),Loc.t("현재 켜짐") if w.automatic else Loc.t("현재 꺼짐"))
			if not w.robot:
				Offer.new().attach(button("",w.buy.bind(1)),g,Loc.t("루미 구입"),Loc.t("가장 가까운 미수집 광맥을 찾아요."),w.ROBOT,-1,false,blocked)
		2:
			if transfer.visible: transfer.refresh(menu)
			var kinds = []
			for k in w.cargo:
				if k not in kinds: kinds.append(k)
			var pages = maxi(1,ceili(kinds.size()/5.0))
			menu.page = clampi(menu.page,0,pages-1)
			if kinds.is_empty():
				row(0,Loc.t("창고가 비었어요.") if w.freight else Loc.t("운송과 탐사에서 운송기를 설치하면 창고가 열려요."))
			for j in 5:
				var index = menu.page*5+j
				if index>=kinds.size(): break
				var k = kinds[index]
				menu.icons[j].set_kind(k)
				var n = w.cargo.count(k)
				menu.rows[j].present(g.LOOT[k],Loc.t("%d개") % n,Loc.t("잠금") if g.held.has(k) else g.hud.money(g.quality.cargo_value(w.cargo,k)),g.Catalog.TINTS[g.Catalog.TIERS[k]])
			menu.info.text = Loc.t("창고 판매 가능액   ")+g.hud.money(w.quote())+Loc.t("   ·   매입소에서 판매")
			if g.social.premium()>0: menu.info.text += Loc.t("   ·   보너스 %d%% 포함") % g.social.premium()
			if pages>1:
				menu.reserve_rows(5)
				menu.pager(pages)
			if w.surface():
				var count = mini(g.capacity-g.bag.size(),w.cargo.size())
				var label = Loc.t("가방에 옮기기   ·   먼저 보낸 %d개") % count if count>0 else (Loc.t("창고에 물건이 없어요") if kinds.is_empty() else Loc.t("가방에 빈칸이 없어요"))
				button(label,w.withdraw,count<=0)
				if g.nearby()==0:
					var sale = button(Loc.t("잠금 제외 판매   +")+g.hud.money(w.quote()),w.sell,w.quote()<=0)
					sale.add_theme_stylebox_override("normal",menu.style("197463"))
			else:
				var count = w.send(true)
				var label = Loc.t("가방에서 지상으로 %d개 보내기") % count
				if count==0:
					if not w.freight: label = Loc.t("지상에서 운송기를 먼저 설치하세요.")
					elif w.cargo.size()>=w.CAPACITY[w.freight]: label = Loc.t("창고가 가득 찼어요.")
					else: label = Loc.t("가방에 발송할 수 있는 물건이 없어요.")
				button(label,w.send,count==0)

func select_tool(i):
	service_slot = i
	menu.refresh()

func draw_service():
	var g = menu.game
	var s = g.forge.service
	var i = service_slot
	var slots = HBoxContainer.new()
	menu.options.add_child(slots)
	for j in 4:
		var b = menu.choice(g.forge.label(j),select_tool.bind(j),slots)
		b.disabled = not g.forge.owned(j)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",16)
		if j==i: b.add_theme_stylebox_override("normal",menu.style("197463"))
	var row = HBoxContainer.new()
	menu.options.add_child(row)
	var view = preload("res://gear_view.gd").new()
	row.add_child(view)
	view.custom_minimum_size = Vector2(258,139)
	view.present(i,g.forge.ranks[i],g.forge.ranks[i],w.selected[i],false,g.tool.reduced,g.engraving.tiers[i],g.forge.pick.tier,s.parts[i])
	var column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	var fee = s.price(i)
	refinery_panel.line(column,Loc.t("내구도 %d%%")%s.durability(i),"ff966f" if s.durability(i)<=20 else "8ee4c6",22)
	var repair = menu.choice(Loc.t("수리   ·   %s")%g.hud.money(fee),perform.bind(s.repair.bind(g,i)),column)
	repair.disabled = not w.surface() or fee==0 or g.cash<fee
	menu.info.text = Loc.t("내구도 20% 아래부터 채굴이 느려져요. 0%에서도 채굴할 수 있어요.")
	if i==0: return
	var label = Loc.t("곡괭이 날" if i==1 else "드릴 비트")
	var active = Loc.t("기본") if not s.parts[i] else g.LOOT[g.Catalog.NICKEL+s.parts[i]-1]
	var stock = menu.choice(label+"   ·   "+active+"     /     "+Loc.t("기본 장착"),perform.bind(s.fit.bind(g,i,0)),column)
	stock.disabled = not s.can_fit(g,i,0)
	for id in range(1,5):
		var k = g.Catalog.NICKEL+id-1
		var effect = Loc.t(s.EFFECT[id])
		var base_power = preload("res://mining_rules.gd").power(i,g.forge.ranks[i],g.forge.pick.tier)
		if id>=3 and base_power>=id-1: effect += "  ("+Loc.t("이미 가능")+")"
		var title = g.LOOT[k]+"   ·   "+effect+"     /     "
		var callback = s.fit.bind(g,i,id)
		if s.owns(i,id):
			title += Loc.t("장착 중" if id==s.parts[i] else "무료 교체")
		else:
			title += "%s    ·    %d / 2    ·    %s"%[g.Catalog.hint(k),g.bag.count(k)-g.reserved(k),g.hud.money(s.COST[id])]
			callback = smith.bind(callback)
		var option = button(title,callback,not s.can_fit(g,i,id))
		option.add_theme_font_size_override("font_size",17)
		if id==s.parts[i]: option.add_theme_color_override("font_disabled_color",Color("8ee4c6"))
	menu.info.text = Loc.t("집에서 광물 2개로 제작하면 수리까지 완료돼요. 지상에서 무료로 교체하세요.")
