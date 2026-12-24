extends RefCounted

const Loc = preload("res://locales.gd")

var menu
var w
var tab = 0
var refinery_panel = preload("res://refinery_panel.gd").new()
var overview = preload("res://facility_panel.gd").new()
const Offer = preload("res://shop_offer.gd")

func open(m,index=0):
	if index==1:
		m.book.open(m.game.equipped)
		return
	menu = m
	w = m.game.workshop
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
	menu.title.text = [Loc.t("마을 공방"),Loc.t("장비 강화"),Loc.t("지상 창고"),Loc.t("광석 가공실"),Loc.t("곡괭이 제작")][tab]
	menu.balance.text = Loc.t("소지금  ")+g.hud.money(g.cash)+Loc.t("     ·     가방  %d / %d") % [g.bag.size(),g.capacity]
	if tab==2: menu.balance.text += Loc.t("     ·     창고  %d / %d") % [w.cargo.size(),w.CAPACITY[w.freight]]
	overview.workshop = w
	overview.queue_redraw()
	var nav = HBoxContainer.new()
	menu.options.add_child(nav)
	nav.add_theme_constant_override("separation",8)
	for i in 5:
		var b = menu.choice([Loc.t("운송과 탐사"),Loc.t("장비 강화"),Loc.t("창고 관리"),Loc.t("광석 가공실"),Loc.t("곡괭이 제작")][i],open.bind(menu,i),nav)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i==tab:
			b.add_theme_stylebox_override("normal",menu.style("197463"))
			b.add_theme_color_override("font_color",Color("fff1af"))
	match tab:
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
				menu.rows[j].present(g.LOOT[k],Loc.t("%d개") % n,g.hud.money(g.quality.cargo_value(w.cargo,k)),g.Catalog.TINTS[g.Catalog.TIERS[k]])
			menu.info.text = Loc.t("창고 전체 판매가   ")+g.hud.money(w.quote())+Loc.t("   ·   매입소에서 판매")
			if g.social.premium()>0: menu.info.text += Loc.t("   ·   보너스 %d%% 포함") % g.social.premium()
			if pages>1:
				menu.reserve_rows(5)
				menu.pager(pages)
			if w.surface():
				var count = mini(g.capacity-g.bag.size(),w.cargo.size())
				var label = Loc.t("가방에 옮기기   ·   먼저 보낸 %d개") % count if count>0 else (Loc.t("창고에 물건이 없어요") if kinds.is_empty() else Loc.t("가방에 빈칸이 없어요"))
				button(label,w.withdraw,count<=0)
				if g.nearby()==0:
					var sale = button(Loc.t("창고 전부 판매   +")+g.hud.money(w.quote()),w.sell,kinds.is_empty())
					sale.add_theme_stylebox_override("normal",menu.style("197463"))
			else:
				var count = w.send(true)
				var label = Loc.t("가방에서 지상으로 %d개 보내기") % count
				if count==0:
					if not w.freight: label = Loc.t("지상에서 운송기를 먼저 설치하세요.")
					elif w.cargo.size()>=w.CAPACITY[w.freight]: label = Loc.t("창고가 가득 찼어요.")
					else: label = Loc.t("가방에 발송할 수 있는 물건이 없어요.")
				button(label,w.send,count==0)
