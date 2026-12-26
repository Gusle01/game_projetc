extends HBoxContainer

const Loc = preload("res://locales.gd")

var menu
var kind = -1
var icon = preload("res://loot_icon.gd").new()
var item = Label.new()
var selling = Label.new()
var price = Label.new()
var hold: Button
var drop: Button
var heading = false
var reserved
var discard
var stripe = StyleBoxFlat.new()

func column(node,width):
	add_child(node)
	node.custom_minimum_size.x = width
	if node is Label:
		node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		node.add_theme_font_size_override("font_size",16 if heading else 18)
		node.add_theme_color_override("font_color",Color("9bc9cd" if heading else "e4f6f5"))

func setup(owner,header=false):
	menu = owner
	heading = header
	add_theme_constant_override("separation",10)
	custom_minimum_size.y = 24 if heading else 46
	stripe.set_corner_radius_all(10)
	stripe.bg_color = Color("22424b")
	var slot = Control.new()
	column(slot,44)
	slot.add_child(icon)
	icon.position.x = -8
	column(item,173)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column(selling,70)
	column(price,104)
	if heading:
		reserved = Label.new()
		column(reserved,106)
		discard = Label.new()
		column(discard,96)
		refresh_heading()
		return
	item.gui_input.connect(inspect_item)
	slot.gui_input.connect(inspect_item)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold = Button.new()
	drop = Button.new()
	for button in [hold,drop]:
		column(button,106 if button==hold else 96)
		button.add_theme_font_size_override("font_size",16)
		for state in ["normal","hover","pressed","disabled"]:
			var bg = menu.style({"normal":"2b5460","hover":"397784","pressed":"19665a","disabled":"19343d"}[state],9)
			bg.content_margin_left = 4
			bg.content_margin_right = 4
			bg.content_margin_top = 6
			bg.content_margin_bottom = 6
			button.add_theme_stylebox_override(state,bg)
		button.add_theme_color_override("font_disabled_color",Color("9ab4b8"))
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hold.pressed.connect(toggle_hold)
	drop.pressed.connect(drop_one)

func _draw():
	if heading: return
	if kind<0:
		draw_line(Vector2(10,size.y-1),Vector2(size.x-10,size.y-1),Color("34505a"),1)
	else:
		draw_style_box(stripe,Rect2(0,0,hold.position.x-8,size.y))

func display(id):
	show()
	kind = id
	queue_redraw()
	if heading:
		get_child(-1).visible = menu.shop==-1
		refresh_heading()
		return
	for node in get_children(): node.visible = id>=0
	if id<0:
		custom_minimum_size.y = menu.inventory[0].get_combined_minimum_size().y
		return
	custom_minimum_size.y = 46
	var g = menu.game
	var n = g.bag.count(kind)
	var kept = g.reserved(kind)
	var locked = g.held.has(kind)
	var tier = g.Catalog.TIERS[kind]
	icon.set_kind(kind)
	item.text = "%s  × %d" % [g.LOOT[kind],n]
	item.add_theme_color_override("font_color",Color(g.Catalog.TINTS[tier]))
	if g.quality.bag.has(kind):
		item.text = "✦ "+item.text
		item.add_theme_color_override("font_color",Color(g.quality.COLORS[g.quality.bag[kind].back()]))
	var inspectable = menu.shop==-1 and preload("res://assay.gd").FEED.has(kind)
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if inspectable else Control.CURSOR_ARROW
	if inspectable: item.text += "  ⤢"
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	selling.text = Loc.t("%d개") % (n-kept)
	price.text = g.hud.money(g.quality.sell_amount(kind,n-kept)) if n>kept else Loc.t("전량 보관")
	var color = Color("ffdc90" if n==kept else "8fe9ce")
	price.add_theme_color_override("font_color",color)
	selling.add_theme_color_override("font_color",color)
	stripe.bg_color = Color("3e3c31" if n==kept else "193944")
	var skin = preload("res://ui_skin.gd")
	skin.accent(stripe,skin.GOLD if kept else g.Catalog.TINTS[tier])
	get_child(0).mouse_default_cursor_shape = item.mouse_default_cursor_shape
	var automatic = Loc.t("예약") if g.orders.required(kind)>0 else Loc.t("재료")
	hold.text = Loc.t("보관 해제") if locked else (Loc.t("%s %d개") % [automatic,kept] if kept>0 else Loc.t("전부 보관"))
	hold.disabled = not locked and kept==n
	hold.tooltip_text = Loc.t("수동 보관을 해제해도 제작·납품·강화에 필요한 수량은 남아요.") if locked else (Loc.t("목표에 필요한 수량을 자동으로 보관 중이에요.") if hold.disabled else Loc.t("이 품목을 모두 판매에서 제외합니다."))
	hold.add_theme_color_override("font_color",Color("ffdb87") if kept>0 else Color.WHITE)
	drop.visible = menu.shop==-1
	drop.disabled = kind in g.Catalog.CHESTS or kind==g.Catalog.SEALED or n==kept
	drop.text = Loc.t("1개 놓기")
	drop.tooltip_text = Loc.t("상자 보물, 봉인된 유물, 보관분은 내려놓을 수 없어요.") if drop.disabled else Loc.t("발밑에 하나 내려놓기 · F로 회수")
	if not drop.disabled and g.quality.bag.has(kind): drop.tooltip_text += "   ·   "+g.quality.label(menu.drop_grade(kind))

func inspect_item(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		menu.examine(kind)

func toggle_hold():
	var g = menu.game
	if g.held.has(kind): g.held.erase(kind)
	else: g.held[kind] = true
	g.SaveData.write(g)
	menu.refresh()

func drop_one():
	menu.discard_one(kind)

func refresh_heading():
	item.text = Loc.t("품목 · 클릭해 관찰") if menu.shop==-1 else Loc.t("품목  ×  보유량")
	selling.text = Loc.t("판매 수량")
	price.text = Loc.t("기본 금액")
	reserved.text = Loc.t("판매 제외")
	discard.text = Loc.t("내려놓기")
