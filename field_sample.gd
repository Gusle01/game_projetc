extends PanelContainer

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
const Specimen = preload("res://specimen.gd")
var view
var column
var menu
var counts = {}
var selected = 0
var samples = []
var caption
var reading
var meter
var kind

func cycle(delta):
	selected = posmod(selected+delta,samples.size())
	var q = samples[selected].x
	var g = menu.game
	caption.text = g.Catalog.LABELS[g.Catalog.TIERS[kind]]+"   ·   "+Loc.t("품질 %s ×%d") % [g.quality.label(q),counts[q]]
	caption.add_theme_color_override("font_color",Color(g.quality.COLORS[q]))
	if view and view.finish is ShaderMaterial: view.finish.set_shader_parameter("grade",float(q))
	if Assay.FEED.has(kind):
		var tag = g.quality.tag_at(kind,q,g.quality.specimens,samples[selected].y)
		var cell = Assay.source(tag)
		var lot = Assay.sample(g.deposits.world_seed,kind,q,cell)
		if view:
			column.remove_child(view)
			view.queue_free()
		view = Specimen.new()
		column.add_child(view)
		column.move_child(view,2)
		view.setup(g,kind,-1,q,cell)
		view.custom_minimum_size = Vector2(314,290)
		view.vp.size = Vector2i(628,580)
		view.frame_stone()
		view.finish.set_shader_parameter("grade",float(q))
		caption.text = g.quality.label(q)+"   %d / %d"%[selected+1,samples.size()]
		if cell!=null: caption.text += "   #%05d"%Assay.serial(cell)
		var fraction = float(lot.y)/lot.x
		reading.text = Loc.t("표본  %d g   ·   추정 순도 %.1f%%") % [lot.x,100.0*fraction]
		meter.value = 100.0*fraction
		if view.finish is ShaderMaterial: view.set_finish(fraction,1.0 if tag%Assay.STRIDE>=3 or g.quality.surface(tag)>0 else 0.0)
	view.refresh()

func label(parent,text,px,tint):
	var line = Label.new()
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",px)
	line.add_theme_color_override("font_color",Color(tint))
	line.text = text
	parent.add_child(line)
	return line

func open(m,id):
	kind = id
	menu = m
	var g = menu.game
	var grades = g.quality.bag.get(kind,[])
	var q = 0 if grades.is_empty() else grades.back()
	var mineral = Assay.FEED.has(kind)
	for grade in range(4,-1,-1):
		var n = grades.count(grade) if grade else g.bag.count(kind)-grades.size()
		if n>0:
			counts[grade] = n
			for i in (n if mineral else 1): samples.append(Vector2i(grade,i))
	var tier = g.Catalog.TIERS[kind]
	var tint = g.quality.COLORS[q] if q else g.Catalog.TINTS[tier]
	custom_minimum_size.x = 364
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var frame = menu.style("102632",14)
	frame.border_color = Color(tint)
	frame.set_border_width_all(2)
	add_theme_stylebox_override("panel",frame)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation",9)
	add_child(column)
	label(column,("★  " if g.favorites.has(kind) else "")+g.LOOT[kind]+"   × "+str(g.bag.count(kind)),22,tint)
	var nav = HBoxContainer.new()
	column.add_child(nav)
	for delta in [-1,1]:
		if delta==1:
			caption = label(nav,g.Catalog.LABELS[tier],16,"c5d9dc")
			caption.size_flags_horizontal = SIZE_EXPAND_FILL
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if samples.size()>1:
			var b = menu.choice("◀" if delta<0 else "▶",cycle.bind(delta),nav)
			b.add_theme_font_size_override("font_size",15)
			b.tooltip_text = Loc.t("품질별 표본 비교")
	if not mineral:
		view = Specimen.new()
		column.add_child(view)
		view.setup(g,kind)
		view.tooltip_text = ""
		view.custom_minimum_size = Vector2(314,290)
		view.vp.size = Vector2i(628,580)
		view.frame_stone()
	label(column,Loc.t("드래그로 회전 · 휠로 확대 · 더블 클릭으로 초기화"),14,"c5d9dc")
	if mineral:
		reading = label(column,"",17,"96e1c9")
		meter = ProgressBar.new()
		meter.show_percentage = false
		meter.custom_minimum_size.y = 7
		meter.step = 0.01
		for part in ["background","fill"]:
			var bg = menu.style("244955" if part=="background" else "72dfbb",4)
			bg.set_content_margin_all(0)
			meter.add_theme_stylebox_override(part,bg)
		column.add_child(meter)
	if kind in g.quality.MINERALS or mineral: cycle(0)
	var available = g.bag.count(kind)-g.reserved(kind)
	var quote = g.social.sale(g.quality.sell_amount(kind,available))
	label(column,Loc.t("판매 가능 %d개   ·   예상 %s") % [available,g.hud.money(quote)] if available else Loc.t("전량 보관"),18,"ffcf79")
	var back = Button.new()
	back.text = Loc.t("제작 계획으로 돌아가기")
	back.add_theme_stylebox_override("normal",menu.style("245361"))
	back.pressed.connect(menu.refresh)
	column.add_child(back)
