extends PanelContainer
const Loc = preload("res://locales.gd")
var view
var lens_button
var controls = []

func toggle():
	view.lens.set_shader_parameter("active",lens_button.button_pressed)

func upgrade(m,index):
	if m.game.refinery.upgrade(m.game,index): m.refresh()

func setup(w,lot):
	var m = w.menu
	var g = m.game
	var r = g.refinery
	var ui = w.refinery_panel
	size_flags_vertical = SIZE_SHRINK_CENTER
	var frame = m.style("102632",14)
	frame.set_border_width_all(2)
	frame.border_color = Color("5b8b8b")
	add_theme_stylebox_override("panel",frame)
	var column = VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation",8)
	if not lot.is_empty():
		ui.line(column,Loc.t("묶음 중량   ·   %d개") % lot.count,"ffdb93",21)
		view = preload("res://scale_view.gd").new()
		column.add_child(view)
		view.prepare(g,lot)
		ui.line(column,Loc.t("드래그 회전 · 휠 확대 · 어두운 부분은 불순물"),"abd1d4",14)
		lens_button = m.choice(Loc.t("확대경")+"   ×2.4",toggle,column)
		lens_button.toggle_mode = true
		lens_button.add_theme_stylebox_override("pressed",m.style("94652b"))
	ui.line(column,Loc.t("가공 장비 개량"),"88e7c9",20)
	for i in 2:
		ui.line(column,Loc.t("파쇄기 · 불순물 제거 18% → 30%" if i==0 else "세척기 · 유효 성분 손실 절반"),"dce9ed",16)
		var cost = r.MOD_COST[i]
		var text = Loc.t("개량  −%s") % g.hud.money(cost)
		if r.modified[i]: text = "✓  "+Loc.t("개량 완료")
		elif r.installed<i+2: text = Loc.t("설치 필요")
		elif g.cash<cost: text += "   ·   "+g.hud.money(cost-g.cash)+Loc.t(" 부족")
		var b = m.choice(text,upgrade.bind(m,i),column)
		b.add_theme_font_size_override("font_size",16)
		b.disabled = not g.lodge.inside or g.cash<cost or r.installed<i+2 or r.modified[i]
		if r.modified[i]: b.add_theme_color_override("font_disabled_color",Color("88e7c9"))
		controls.append(b)
