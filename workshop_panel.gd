extends RefCounted

var menu
var w
var tab = 0
var page = 0

func open(m,index=0):
	if index==1:
		m.book.open(m.game.equipped)
		return
	menu = m
	w = m.game.workshop
	tab = index
	page = 0
	menu.show_page(menu.WORKSHOP)

func perform(callback):
	callback.call()
	menu.refresh()

func switch_page(delta):
	page += delta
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
	menu.title.text = ["마을 공방","장비 강화","지상 창고"][tab]
	menu.balance.text = "소지금  %d원     ·     창고  %d / %d" % [g.cash,w.cargo.size(),w.CAPACITY[w.freight]]
	var nav = HBoxContainer.new()
	menu.options.add_child(nav)
	for i in 3:
		var b = menu.choice(["운송과 탐사","장비 강화","창고 관리"][i],open.bind(menu,i),nav)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i==tab:
			b.add_theme_stylebox_override("normal",menu.style("197463"))
			b.add_theme_color_override("font_color",Color("fff1af"))
	match tab:
		0:
			row(0,"운송기   Lv.%d   ·   지하에서 가방이 차면 자동 발송" % w.freight)
			row(1,"보관·제작·납품·강화 재료와 보물, 전설, 미감정 유물 제외")
			row(2,"탐사 로봇 루미   ·   C로 희귀 광맥을 15초간 추적")
			menu.info.text = "구입과 강화는 지상에서 할 수 있어요." if not w.surface() else "운송한 물건은 매입소에서 따로 판매하세요."
			if w.freight<3:
				var price = w.FREIGHT[w.freight]
				button("운송기 %s   ·   창고 %d칸   /   %d원" % ["확장" if w.freight else "설치",w.CAPACITY[w.freight+1],price],w.buy.bind(0),not w.surface() or price>g.cash)
			if w.freight:
				button("자동 발송   ·   "+("켜짐" if w.automatic else "꺼짐"),w.toggle)
			button("루미   ·   "+("탐사 준비 완료" if w.robot else "구입   /   %d원" % w.ROBOT),w.buy.bind(1),w.robot or not w.surface() or g.cash<w.ROBOT)
		2:
			var kinds = []
			for k in w.cargo:
				if k not in kinds: kinds.append(k)
			var pages = maxi(1,ceili(kinds.size()/5.0))
			page = clampi(page,0,pages-1)
			if kinds.is_empty(): row(0,"창고가 비었어요")
			for j in 5:
				var index = page*5+j
				if index>=kinds.size(): break
				var k = kinds[index]
				menu.icons[j].set_kind(k)
				row(j,"%s    × %d     ·     %d원" % [g.LOOT[k],w.cargo.count(k),w.cargo.count(k)*g.VALUES[k]])
			menu.info.text = "창고 판매가   %d원   ·   매입소에서 판매" % w.quote()
			if pages>1:
				var bar = HBoxContainer.new()
				menu.options.add_child(bar)
				menu.choice("← 이전",switch_page.bind(-1),bar).disabled = page==0
				var l = Label.new()
				bar.add_child(l)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.text = "%d / %d" % [page+1,pages]
				menu.choice("다음 →",switch_page.bind(1),bar).disabled = page+1>=pages
			if w.surface():
				button("먼저 보낸 순서로 가방에 옮기기",w.withdraw,kinds.is_empty() or g.bag.size()>=g.capacity)
				if g.nearby()==0: button("창고 전부 판매   +%d원" % w.quote(),w.sell,kinds.is_empty())
			else:
				var count = w.send(true)
				button("가방에서 지상으로 %d개 보내기" % count,w.send,count==0)
