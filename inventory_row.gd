extends HBoxContainer

var menu
var kind = -1
var icon = preload("res://loot_icon.gd").new()
var item = Label.new()
var price = Label.new()
var hold = Button.new()
var drop = Button.new()

func setup(owner):
	menu = owner
	add_theme_constant_override("separation",6)
	custom_minimum_size.y = 46
	var slot = Control.new()
	slot.custom_minimum_size.x = 48
	slot.add_child(icon)
	icon.position.x = -8
	add_child(slot)
	for label in [item,price]:
		add_child(label)
		label.add_theme_font_size_override("font_size",18)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.custom_minimum_size.x = 183
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.custom_minimum_size.x = 97
	for button in [hold,drop]:
		add_child(button)
		button.custom_minimum_size.x = 94
		button.add_theme_font_size_override("font_size",16)
		for state in ["normal","hover","pressed","disabled"]:
			var bg = menu.style({"normal":"23505a","hover":"347885","pressed":"19665a","disabled":"18373f"}[state],9)
			bg.content_margin_left = 6
			bg.content_margin_right = 6
			button.add_theme_stylebox_override(state,bg)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hold.pressed.connect(toggle_hold)
	drop.pressed.connect(drop_one)

func display(id):
	show()
	kind = id
	var g = menu.game
	var n = g.bag.count(kind)
	var kept = g.reserved(kind)
	var locked = g.held.has(kind)
	var tier = g.Catalog.TIERS[kind]
	icon.set_kind(kind)
	item.text = "%s  × %d" % [g.LOOT[kind],n]
	item.add_theme_color_override("font_color",Color(g.Catalog.TINTS[tier]))
	item.tooltip_text = g.Catalog.LABELS[tier]+"   ·   개당 %d원   ·   판매 %d개   ·   보관 %d개" % [g.VALUES[kind],n-kept,kept]
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	price.text = "%d원" % (g.VALUES[kind]*(n-kept)) if n>kept else "전량 보관"
	price.add_theme_color_override("font_color",Color("ffdb87") if kept>0 else Color("d4e7ed"))
	var automatic = "예약" if g.orders.required(kind)>0 else "재료"
	hold.text = "보관 해제" if locked else ("%s %d개" % [automatic,kept] if kept>0 else "보관")
	hold.disabled = not locked and kept==n
	hold.tooltip_text = "품목 보관 해제 · 제작·납품·강화에 필요한 수량은 유지됩니다" if locked else "이 품목을 모두 판매에서 제외합니다"
	hold.add_theme_color_override("font_color",Color("ffdb87") if kept>0 else Color.WHITE)
	drop.visible = menu.shop==-1
	drop.disabled = kind in g.Catalog.CHESTS or kind==g.Catalog.SEALED or n==kept
	drop.text = "1개 놓기"
	drop.tooltip_text = "상자 보물, 봉인된 유물, 보관분은 내려놓을 수 없어요." if drop.disabled else "발밑에 하나 내려놓기 · F로 회수"

func toggle_hold():
	var g = menu.game
	if g.held.has(kind): g.held.erase(kind)
	else: g.held[kind] = true
	g.SaveData.write(g)
	menu.refresh()

func drop_one():
	menu.discard_one(kind)
