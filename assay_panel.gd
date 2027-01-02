extends RefCounted

const Loc = preload("res://locales.gd")
var kind = -1
var step = 0
var offer = {}
var receipt = false
var manual = false
var bench
var lines = []
var buttons = []

func set_manual(m,enabled):
	manual = enabled
	step = 0
	m.refresh()

func open(m):
	manual = false
	receipt = false
	kind = -1
	step = 0
	m.show_page(m.ASSAY)

func cycle(m,direction):
	var kinds = m.game.assay.available(m.game)
	if kinds.is_empty(): return
	kind = kinds[posmod(kinds.find(kind)+direction,kinds.size())]
	step = 0
	m.refresh()

func label(parent,text,size,color):
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	parent.add_child(l)
	return l

var specimen
var gauge

func preview(parent,g):
	var box = VBoxContainer.new()
	parent.add_child(box)
	specimen = preload("res://specimen.gd").new()
	box.add_child(specimen)
	specimen.setup(g,kind)
	var help = label(box,Loc.t("드래그 회전 · 휠 확대"),15,"a5c7cd")
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func draw(m):
	var g = m.game
	m.title.text = Loc.t("광석 감정 · 선별")
	m.close.text = Loc.t("매입소로")+"   [Esc]"
	var kinds = g.assay.available(g)
	offer = {}
	specimen = null
	bench = null
	buttons.clear()
	var last = g.assay.last
	if not last.is_empty():
		m.balance.text = Loc.t("최근 정산   %s ×%d   ·   순도 %.1f%%   ·   수령 %s") % [g.LOOT[last.kind],last.count,100*last.purity,g.hud.money(last.cash)]
	else:
		m.balance.text = Loc.t("무료 감정   ·   가방의 판매 가능 원석만 묶어서 분석합니다")
	if receipt:
		m.action.hide()
		m.info.text = Loc.t("판매 완료   ·   소지금 %s") % g.hud.money(g.cash)
		if not kinds.is_empty(): m.choice(Loc.t("다음 광석 감정"),open.bind(m))
		return
	if kinds.is_empty():
		m.info.text = Loc.t("감정할 원석이 없어요. 보관 중인 광석과 가공품은 제외돼요.")
		m.action.hide()
		return
	if kind not in kinds: kind = kinds[0]
	var row = HBoxContainer.new()
	m.options.add_child(row)
	m.choice("◀",cycle.bind(m,-1),row).disabled = kinds.size()==1
	var nameplate = label(row,"%s    ×%d      ·      %d / %d" % [g.LOOT[kind],g.bag.count(kind)-g.reserved(kind),kinds.find(kind)+1,kinds.size()],23,"ffda8c")
	nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nameplate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.choice("▶",cycle.bind(m,1),row).disabled = kinds.size()==1
	if manual:
		bench = preload("res://sorting_bench.gd").new()
		m.options.add_child(bench)
		bench.setup(m,kind)
		return
	m.choice(Loc.t("수작업대"),set_manual.bind(m,true),row)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",m.style("112e38"))
	m.options.add_child(panel)
	var report = HBoxContainer.new()
	panel.add_child(report)
	report.add_theme_constant_override("separation",24)
	preview(report,g)
	var stats = VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	report.add_child(stats)
	lines.clear()
	for j in 5:
		lines.append(label(stats,"",21 if j<3 else 18,"7ee5c6" if j==1 else "e0edf0"))
	gauge = ProgressBar.new()
	gauge.show_percentage = false
	gauge.max_value = 1.0
	gauge.step = 0.001
	gauge.custom_minimum_size.y = 8
	for key in ["fill","background"]:
		var bar = StyleBoxFlat.new()
		bar.set_corner_radius_all(4)
		bar.bg_color = Color("65debb" if key=="fill" else "43535a")
		gauge.add_theme_stylebox_override(key,bar)
	stats.add_child(gauge)
	stats.move_child(gauge,2)
	lines.append(label(stats,"",17,"a7c5cb"))
	var controls = HBoxContainer.new()
	m.options.add_child(controls)
	for j in g.assay.STEPS+1:
		var text = Loc.t("원석") if j==0 else Loc.t("선별 %d%%") % (j*25)
		var b = m.choice(text,select.bind(m,j),controls)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.append(b)
	var hint = label(m.options,Loc.t("순도 80% 도달 시 가산금   ·   더 강하게 선별하면 유효 성분도 일부 잃습니다"),17,"9ebdc4")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	select(m,step)

func select(m,index):
	var g = m.game
	var animate = not offer.is_empty()
	step = index
	offer = g.assay.quote(g,kind,step)
	if offer.is_empty(): return
	for j in buttons.size():
		buttons[j].add_theme_stylebox_override("normal",m.style("94652b" if step==j else "245361"))
	var raw = g.assay.quote(g,kind,0)
	var diff = offer.net-raw.net
	var discarded = offer.mass-offer.valuable-(offer.output-offer.recovered)
	var wash = float(discarded)/maxi(1,offer.mass-offer.valuable)
	specimen.set_finish(offer.purity,wash,animate)
	gauge.value = offer.purity
	lines[5].text = Loc.t("제거한 불순물 %d g   ·   유효 성분 손실 %d g") % [discarded,offer.valuable-offer.recovered]
	var values = [
		Loc.t("중량   %d g  →  %d g") % [offer.mass,offer.output],
		Loc.t("순도   %.1f%%  →  %.1f%%") % [offer.raw*100,offer.purity*100],
		Loc.t("유효 성분   %d g  →  %d g   ·   회수율 %.1f%%") % [offer.valuable,offer.recovered,offer.recovery*100],
		Loc.t("감정가 %s   ·   선별비 %s   ·   구조비 %s") % [g.hud.money(offer.gross),g.hud.money(offer.fee),g.hud.money(offer.debt)],
		Loc.t("원석 대비 순이익 차이   %s") % [("+" if diff>=0 else "−")+g.hud.money(absi(diff))]]
	for j in values.size(): lines[j].text = values[j]
	lines[4].add_theme_color_override("font_color",Color("ffac92" if diff<0 else "ffdc92"))
	m.action.text = (Loc.t("원석 판매") if step==0 else Loc.t("선별 후 판매"))+"   ·   "+Loc.t("실수령 %s") % g.hud.money(offer.cash)

func confirm(m):
	if m.shop!=m.ASSAY: return
	if manual:
		if not is_instance_valid(bench) or bench.offer.is_empty(): return
		receipt = m.game.assay.sell_sample(m.game,bench.offer)
		manual = false
		m.refresh()
		return
	if offer.is_empty(): return
	receipt = m.game.assay.settle(m.game,offer)
	step = 0
	m.refresh()
