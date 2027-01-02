extends RefCounted

const Loc = preload("res://locales.gd")
var selected = -1

func show_scale(w,lot):
	var m = w.menu
	m.scale_panel = preload("res://scale_panel.gd").new()
	var layout = m.plan.get_parent()
	layout.add_child(m.scale_panel)
	layout.move_child(m.scale_panel,m.plan.get_index()+1)
	m.scale_panel.setup(w,lot)

func process(g,lot,precise):
	if g.refinery.process(g,lot,precise):
		g.refinery.art.showpiece.play(lot,precise)

func cycle(m,kinds,delta):
	selected = kinds[posmod(kinds.find(selected)+delta,kinds.size())]
	m.refresh()

func line(parent,text,color="bfd6d9",size=18):
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",Color(color))
	l.add_theme_font_size_override("font_size",size)
	parent.add_child(l)
	return l

func draw(w):
	var m = w.menu
	var g = m.game
	var r = g.refinery
	var cash = g.hud.money
	var home = g.lodge.inside
	var gear = [Loc.t("정밀 전자저울"),Loc.t("파쇄기"),Loc.t("세척기"),Loc.t("용광로")]
	var steps = [Loc.t("원석"),Loc.t("분쇄광"),Loc.t("정광"),Loc.t("주괴")]
	var track = HBoxContainer.new()
	m.options.add_child(track)
	for i in 4:
		var slot = PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_stylebox_override("panel",m.style("175b53" if i<r.installed else "223743"))
		track.add_child(slot)
		line(slot,("✓ " if i<r.installed else "")+gear[i],"8de9c2" if i<r.installed else "a3bac4")
	if r.installed<4:
		var cost = r.COST[r.installed]
		var title = Loc.t("설치   ·   %s   −%s") % [gear[r.installed],cash.call(cost)]
		w.button(title,r.install.bind(g),not home or g.cash<cost)
	m.info.text = Loc.t("집에서 가공할 수 있습니다. 지상에서는 판매만 가능합니다.") if not home else Loc.t("보관분 제외   ·   한 번에 한 묶음 가공   ·   매일 시세 변경")
	var lot = r.batch
	if lot.is_empty():
		if not r.last.is_empty():
			line(m.options,Loc.t("최근 판매   %s %s   ·   순도 %.2f%%   ·   수령 %s") % [g.LOOT[r.last.kind],steps[r.last.stage],100*r.last.purity,cash.call(r.last.cash)],"8de9c2")
		if not r.installed:
			line(m.options,Loc.t("저울을 설치하면 가방의 원석을 무료로 감정합니다."),"ffda8c",20)
			line(m.options,Loc.t("모든 원석은 세척까지, 구리·철·은은 주괴까지 가공할 수 있습니다."))
			return
		var kinds = g.assay.available(g)
		if kinds.is_empty():
			show_scale(w,{})
			line(m.options,Loc.t("감정할 원석이 없어요. 보관 중인 광석과 가공품은 제외돼요."))
			return
		if selected not in kinds: selected = kinds[0]
		lot = r.weigh(g,selected)
		var row = HBoxContainer.new()
		m.options.add_child(row)
		m.choice("◀",cycle.bind(m,kinds,-1),row).disabled = kinds.size()==1
		line(row,"%s ×%d   ·   %d / %d" % [g.LOOT[selected],lot.count,kinds.find(selected)+1,kinds.size()],"ffda8c",22).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.choice("▶",cycle.bind(m,kinds,1),row).disabled = kinds.size()==1
	show_scale(w,lot)
	var p = r.price(g,lot)
	var card = PanelContainer.new()
	card.add_theme_stylebox_override("panel",m.style("112e38"))
	m.options.add_child(card)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	card.add_child(box)
	line(box,"%s   ·   %s     %d g     %.2f%%" % [g.LOOT[lot.kind],steps[lot.stage],lot.mass,100*p.purity],"ffdb93",24)
	line(box,Loc.t("유효 성분 %d g   ·   회수율 %.1f%%   ·   누적 가공비 %s") % [lot.metal,100.0*lot.metal/lot.initial,cash.call(lot.spent)])
	line(box,Loc.t("시세 %d%%   ·   평가액 %s   ·   미납 구조비 차감 %s") % [p.market,cash.call(p.gross),cash.call(p.debt)],"8de9c2")
	if lot.has("raw_mass"):
		line(box,Loc.t("원석 순도 %.2f%%   →   현재 %.2f%%") % [100.0*lot.initial/lot.raw_mass,100*p.purity],"a3cddd",17)
	line(box,Loc.t("원석 시세 %s   ·   가공비 차감 후 %s") % [cash.call(r.raw_value(g,lot)),cash.call(p.gross-lot.spent)],"ffdb93",17)
	if lot.stage==0:
		line(m.options,Loc.t("파쇄 시 선택한 원석 전량을 가방에서 작업장으로 옮깁니다."),"ffce94")
	for precise in ([false,true] if lot.stage==1 else [false]):
		var next = r.process_quote(lot,precise)
		if next.is_empty(): break
		var fee = next.spent-lot.spent
		var q = r.price(g,next)
		var label = [Loc.t("파쇄"),Loc.t("정밀 세척") if precise else Loc.t("일반 세척"),Loc.t("제련")][lot.stage]
		var delta = r.margin(g,next)
		var diff = ("+" if delta>=0 else "−")+cash.call(absi(delta))
		var text = Loc.t("%s  −%s    →    %d g   ·   %.2f%%   ·   원석 대비 %s") % [label,cash.call(fee),next.mass,100*q.purity,diff]
		w.button(text,process.bind(g,lot,precise),not home or r.installed<lot.stage+2 or g.cash<fee)
	if lot.stage>0:
		line(m.options,Loc.t("정광·주괴 순도 할증   ·   90% 이상 / 99.5% 이상"),"afc5ca",16)
		var gain = r.margin(g,lot)
		var payout = Loc.t("%s 판매   ·   실수령 %s") % [steps[lot.stage],cash.call(p.cash)]
		var difference = Loc.t("원석 대비 손익 %s") % (("+" if gain>=0 else "−")+cash.call(absi(gain)))
		var sell = w.button(payout+"    ·    "+difference,r.sell.bind(g,p),not g.workshop.surface())
		sell.add_theme_stylebox_override("normal",m.style("197463"))
