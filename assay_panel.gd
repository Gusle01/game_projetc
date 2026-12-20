extends RefCounted

const Loc = preload("res://locales.gd")
var kind = -1
var step = 0
var offer = {}
var receipt = false
var stats
var buttons = []

func open(m):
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

func preview(parent,g):
	var view = SubViewportContainer.new()
	view.custom_minimum_size = Vector2(212,196)
	parent.add_child(view)
	var vp = SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(212,196)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	view.add_child(vp)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.89 if kind in [2,5,34,37] else 0.68
	camera.position.z = 2
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("bdd1e3")
	camera.environment.ambient_light_energy = 0.46
	vp.add_child(camera)
	for side in [-1,1]:
		var light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-38,side*52,0)
		light.light_color = Color("ffddae" if side<0 else "95d3ff")
		light.light_energy = 1.1 if side<0 else 0.62
		vp.add_child(light)
	var sample = g.deposits.loot_model(kind)
	vp.add_child(sample)
	if not g.tool.reduced:
		sample.create_tween().set_loops().tween_property(sample,"rotation:y",TAU,14).as_relative()
	else:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func draw(m):
	var g = m.game
	m.title.text = Loc.t("광석 감정 · 선별")
	m.close.text = Loc.t("매입소로")+"   [Esc]"
	var kinds = g.assay.available(g)
	offer = {}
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
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",m.style("112e38"))
	m.options.add_child(panel)
	var report = HBoxContainer.new()
	panel.add_child(report)
	report.add_theme_constant_override("separation",24)
	preview(report,g)
	stats = VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	report.add_child(stats)
	for j in 5:
		label(stats,"",21 if j<3 else 18,"7ee5c6" if j==1 else "e0edf0")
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
	step = index
	offer = g.assay.quote(g,kind,step)
	if offer.is_empty(): return
	for j in buttons.size():
		buttons[j].add_theme_stylebox_override("normal",m.style("94652b" if step==j else "245361"))
	var raw = g.assay.quote(g,kind,0)
	var diff = offer.net-raw.net
	var values = [
		Loc.t("중량   %d g  →  %d g") % [offer.mass,offer.output],
		Loc.t("순도   %.1f%%  →  %.1f%%") % [offer.raw*100,offer.purity*100],
		Loc.t("유효 성분   %d g  →  %d g   ·   회수율 %.1f%%") % [offer.valuable,offer.recovered,offer.recovery*100],
		Loc.t("감정가 %s   ·   선별비 %s   ·   구조비 %s") % [g.hud.money(offer.gross),g.hud.money(offer.fee),g.hud.money(offer.debt)],
		Loc.t("원석 대비 순이익 차이   %s") % [("+" if diff>=0 else "−")+g.hud.money(absi(diff))]]
	for j in values.size(): stats.get_child(j).text = values[j]
	stats.get_child(4).add_theme_color_override("font_color",Color("ffac92" if diff<0 else "ffdc92"))
	m.action.text = (Loc.t("원석 판매") if step==0 else Loc.t("선별 후 판매"))+"   ·   "+Loc.t("실수령 %s") % g.hud.money(offer.cash)

func confirm(m):
	if m.shop!=m.ASSAY or offer.is_empty(): return
	receipt = m.game.assay.settle(m.game,offer)
	step = 0
	m.refresh()
