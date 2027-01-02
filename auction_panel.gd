extends RefCounted

const Auction = preload("res://gem_auction.gd")
const Cut = preload("res://gem_cut.gd")
const Loc = preload("res://locales.gd")
const Specimen = preload("res://specimen.gd")
const DEMAND = ["매우 낮음","낮음","보통","높음","매우 높음"]
const COLORS = ["f1a383","f3c295","c8dbe0","93ebcf","65f8cb"]
var selected = 0
var rate = 110
var revealed = 3
var confirming = false
var view

func open(m):
	revealed = 3
	confirming = false
	rate = 110
	m.show_page(m.AUCTION)

func choose(m,id):
	selected = id
	open(m)

func reserve(m,percent):
	rate = percent
	m.refresh()

func list_gem(m):
	if m.shop!=m.AUCTION or not Auction.list_gem(m.game,selected,rate): return
	revealed = 0
	m.refresh()

func advance(m,id,step):
	if m.shop!=m.AUCTION or selected!=id or revealed!=step: return
	revealed += 1
	m.game.sound.play("ring")
	m.refresh()

func decide(m,accept):
	if m.shop!=m.AUCTION or revealed<3: return
	if accept and not confirming:
		confirming = true
	elif not accept and confirming:
		confirming = false
	else:
		if not Auction.resolve(m.game,selected,accept): return
		confirming = false
	m.refresh()

func button(m,parent,text,callback):
	var b = m.choice(text,callback,parent)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",17)
	return b

func draw(m):
	var g = m.game
	var ui = m.certificates
	m.action.hide()
	m.shade.material = m.backdrop
	m.card.custom_minimum_size.x = 728
	m.title.text = Loc.t("보석 경매")+"   ·   "+Loc.t("보석 감정사")+" "+m.PEOPLE[3]
	m.close.text = Loc.t("매입소로")+"   [Esc]"
	m.balance.text = Loc.t("%d일차   ·   잔액 %s")%[g.social.day,g.hud.money(g.cash)]
	m.info.text = Loc.t("보석마다 하루 한 번 출품할 수 있습니다.")
	var ids = []
	var records = g.quality.certificates
	for id in records:
		var gem = records[id].get("gem",{})
		if gem.is_empty(): continue
		if not gem.sold or Auction.today(g,gem).get("won",false): ids.append(id)
	if ids.is_empty():
		m.dialogue.present(3,m.PEOPLE[3],Loc.t("집에서 원석을 연마하고 세공해 오세요. 제가 보석의 가치를 봐 드릴게요."))
		m.dialogue.more.hide()
		m.dialogue.custom_minimum_size.y = 395
		m.info.text = Loc.t("집 관리 → 원석 감정서 → 보석 세공")
		return
	if selected not in ids: selected = ids.front()
	var c = records[selected]
	var gem = c.gem
	var lot = Auction.today(g,gem)
	var level = Auction.demand(g,c.kind)
	var base = Cut.price(g,c,gem) if lot.is_empty() else lot.base
	var advice = Loc.t("오늘은 수요가 높아요. 높은 최저가도 시도해 볼 만합니다.") if level>=3 else Loc.t("최저가가 너무 높으면 유찰될 수 있어요. 내일 다시 오셔도 됩니다.")
	if level==2: advice = Loc.t("공방은 무게를, 수집가는 정밀도를, 박물관은 등급을 눈여겨봅니다.")
	var nav = ui.row(m.options)
	var index = ids.find(selected)
	for delta in [-1,1]:
		if delta==1:
			var title = ui.label(nav,"%s   #%05d     ·     %d / %d"%[g.LOOT[c.kind],selected,index+1,ids.size()],20,"f8dd99",true)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.choice("◀" if delta<0 else "▶",choose.bind(m,ids[posmod(index+delta,ids.size())]),nav).disabled = ids.size()==1 or revealed<3 or confirming
	var body = ui.row(m.options)
	view = Specimen.new()
	body.add_child(view)
	view.setup(g,c.kind,-1,c.grade,g.assay.source(c.tag),c)
	view.custom_minimum_size = Vector2(248,208)
	view.vp.size = Vector2i(496,416)
	view.frame_stone()
	view.pivot.rotation.x = 0.83
	view.refresh()
	var facts = VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	facts.add_theme_constant_override("separation",10)
	body.add_child(facts)
	ui.label(facts,Cut.name_of(gem.style)+"   ·   %d g"%gem.grams,22,"fff0c9")
	ui.label(facts,g.quality.label(c.grade)+"   ·   "+Loc.t("정밀도 %d%%")%gem.precision,18,"cbdde4")
	ui.label(facts,Loc.t("오늘의 수요   %s")%Loc.t(DEMAND[level]),20,COLORS[level])
	ui.label(facts,Loc.t("감정가   %s")%g.hud.money(base),25,"8ae5d2")
	if lot.is_empty():
		var prices = ui.row(m.options)
		for percent in Auction.RESERVES:
			var reserve_price = Auction.floor_price(base,percent)
			var b = button(m,prices,"%d%%   %s"%[percent,g.hud.money(reserve_price)],reserve.bind(m,percent))
			m.select_tab(b,rate==percent)
		var start = m.choice(Loc.t("최저가 %s로 출품")%g.hud.money(Auction.floor_price(base,rate)),list_gem.bind(m))
		start.disabled = not Auction.at_counter(g)
	else:
		var line = ui.row(m.options)
		var current = lot.rounds[revealed-1] if revealed>0 else {"leader":-1,"amount":0}
		if current.leader>=0:
			var change = current.amount-base
			var delta_text = ("+" if change>=0 else "−")+g.hud.money(absi(change))
			ui.label(facts,Loc.t("감정가 대비   %s")%delta_text,18,"83e7bd" if change>=0 else "ffab88")
		for i in 3:
			var bid = lot.rounds[i]
			var amount = "…"
			if i<revealed:
				var offer = current.amount if i==current.leader else bid.limit
				amount = g.hud.money(offer) if offer else Loc.t("불참")
			var item = ui.label(line,Loc.t(Auction.BUYERS[i])+"\n"+amount,17,"ffdb8f" if current.leader==i else "b9d3de",true)
			item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var final_bid = lot.rounds.back()
		var amount = final_bid.amount
		m.info.text = Loc.t("최저가 %s   ·   입찰 %d / 3")%[g.hud.money(lot.reserve),revealed]
		if revealed<3:
			advice = Loc.t("입찰 중입니다. 최고 입찰자를 금색으로 표시할게요.")
			# Bind the timer to the row so leaving the page cancels the reveal.
			line.create_tween().tween_callback(advance.bind(m,selected,revealed)).set_delay(1.1)
		elif lot.closed:
			if lot.get("won",false):
				advice = Loc.t("경매 낙찰   ·   %s")%Loc.t(Auction.BUYERS[final_bid.leader])
				m.info.text = Loc.t("낙찰가 %s   ·   실수령 %s")%[g.hud.money(amount),g.hud.money(amount-lot.deduction)]
			else:
				advice = Loc.t("보석은 그대로 보관합니다. 내일 다시 출품할 수 있어요.")
				m.info.text = Loc.t("유찰 · 최저가 미달") if not amount else Loc.t("판매 보류")
		else:
			advice = Loc.t("최고 입찰자   ·   %s")%Loc.t(Auction.BUYERS[final_bid.leader])
			var controls = ui.row(m.options)
			button(m,controls,Loc.t("취소" if confirming else "보석 보관"),decide.bind(m,false))
			button(m,controls,Loc.t("판매 확정" if confirming else "낙찰 수락")+"   "+g.hud.money(amount),decide.bind(m,true))
			m.info.text = Loc.t("구조비 %s 차감 후 %s 수령")%[g.hud.money(mini(amount,g.travel.debt)),g.hud.money(maxi(0,amount-g.travel.debt))]
	m.dialogue.present(3,m.PEOPLE[3],advice)
	m.dialogue.more.hide()
	m.dialogue.custom_minimum_size.y = 395
