extends PanelContainer

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
const Specimen = preload("res://specimen.gd")
var view
var menu

func label(parent,text,px,tint):
	var line = Label.new()
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",px)
	line.add_theme_color_override("font_color",Color(tint))
	line.text = text
	parent.add_child(line)

func open(m,kind):
	menu = m
	var g = menu.game
	var grades = g.quality.bag.get(kind,[])
	var q = 0 if grades.is_empty() else grades.back()
	var lot = Assay.sample(g.deposits.world_seed,kind,q)
	custom_minimum_size.x = 364
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var frame = menu.style("19272b",14)
	frame.border_color = Color("bd9b68")
	frame.set_border_width_all(2)
	add_theme_stylebox_override("panel",frame)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation",9)
	add_child(column)
	label(column,g.LOOT[kind]+"   ·   "+g.quality.label(q),23,"ffdc98")
	label(column,Loc.t("가방에서 가장 높은 등급의 표본"),15,"c5d9dc")
	view = Specimen.new()
	column.add_child(view)
	view.setup(g,kind)
	view.finish.set_shader_parameter("grade",float(q))
	view.set_finish(float(lot.y)/lot.x,0.0)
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
	label(column,Loc.t("원석 %d g   ·   추정 순도 %.1f%%") % [lot.x,100.0*lot.y/lot.x],18,"96e1c9")
	var back = Button.new()
	back.text = Loc.t("제작 계획으로 돌아가기")
	back.add_theme_stylebox_override("normal",menu.style("245361"))
	back.pressed.connect(menu.refresh)
	column.add_child(back)
