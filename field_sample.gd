extends PanelContainer

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
const Specimen = preload("res://specimen.gd")
var view
var menu
var counts = {}
var selected = 0
var caption
var reading
var meter
var kind

func cycle(delta):
	selected = posmod(selected+delta,counts.size())
	var q = counts.keys()[selected]
	var g = menu.game
	caption.text = g.Catalog.LABELS[g.Catalog.TIERS[kind]]+"   ·   "+Loc.t("품질 %s ×%d") % [g.quality.label(q),counts[q]]
	caption.add_theme_color_override("font_color",Color(g.quality.COLORS[q]))
	if view.finish is ShaderMaterial: view.finish.set_shader_parameter("grade",float(q))
	if Assay.FEED.has(kind):
		var lot = Assay.sample(g.deposits.world_seed,kind,q)
		var fraction = float(lot.y)/lot.x
		reading.text = Loc.t("표본  %d g   ·   추정 순도 %.1f%%") % [lot.x,100.0*fraction]
		meter.value = 100.0*fraction
		if view.finish is ShaderMaterial: view.set_finish(fraction,0.0)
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
		if n>0: counts[grade] = n
	var tier = g.Catalog.TIERS[kind]
	var tint = g.quality.COLORS[q] if q else g.Catalog.TINTS[tier]
	custom_minimum_size.x = 364
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var frame = menu.style("102632",14)
	frame.border_color = Color(tint)
	frame.set_border_width_all(2)
	add_theme_stylebox_override("panel",frame)
	var column = VBoxContainer.new()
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
		if counts.size()>1:
			var b = menu.choice("◀" if delta<0 else "▶",cycle.bind(delta),nav)
			b.add_theme_font_size_override("font_size",15)
			b.tooltip_text = Loc.t("품질별 표본 비교")
	view = Specimen.new()
	column.add_child(view)
	view.setup(g,kind)
	view.tooltip_text = ""
	view.custom_minimum_size = Vector2(314,290)
	view.vp.size = Vector2i(628,580)
	view.extent = 1.04
	view.pivot.position.y = 0.085
	# The glove stays still while the player turns the stone.
	var hand = MeshInstance3D.new()
	hand.mesh = g.tool.GRIPS[1]
	hand.material_override = g.tool.workwear(true)
	hand.material_override.set_shader_parameter("wrist",g.tool.WRIST)
	hand.material_override.set_shader_parameter("bend",Basis.IDENTITY)
	hand.position = Vector3(0.034,-0.21,-0.022)
	hand.rotation = Vector3(0.64,0.64,0.09)
	hand.scale = Vector3.ONE*2.2
	view.vp.add_child(hand)
	var cuff = g.tool.tube(hand,g.tool.WRIST+Vector3.BACK*0.044,0.114,0.073,0.078,"493529")
	cuff.rotation.x = PI/2
	cuff.material_override = g.tool.LEATHER
	var sleeve = g.tool.tube(hand,g.tool.WRIST+Vector3.BACK*0.18,0.2,0.087,0.075,"354d50")
	sleeve.rotation.x = PI/2
	sleeve.material_override = g.tool.workwear(false)
	for segment in [cuff,sleeve]: segment.layers = 1
	view.reset()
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
