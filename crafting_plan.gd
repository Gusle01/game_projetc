extends PanelContainer

const Palette = preload("res://ui_skin.gd")
const Loc = preload("res://locales.gd")

var menu
var cards = []
var heading = Label.new()
var note = Label.new()
const _EFFECTS = ["금속 탐지 9m","비밀 상자 탐지 18m","줍기 거리 +0.7m"]
static var EFFECTS:
	get: return Loc.group("crafting_plan.EFFECTS", _EFFECTS)

func setup(owner):
	menu = owner
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size.x = 364
	var frame = menu.style(Palette.PANEL,8)
	frame.set_border_width_all(1)
	frame.border_width_top = 3
	frame.border_color = Color("65bbac")
	frame.content_margin_top = 22
	frame.content_margin_bottom = 22
	add_theme_stylebox_override("panel",frame)
	var list = VBoxContainer.new()
	add_child(list)
	list.add_theme_constant_override("separation",14)
	list.add_child(heading)
	heading.add_theme_font_size_override("font_size",26)
	heading.add_theme_color_override("font_color",Color("ffcf71"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h = menu.game.lodge
	for i in h.GOODS.size():
		var b = Button.new()
		list.add_child(b)
		cards.append(b)
		b.custom_minimum_size.y = 94
		b.add_theme_font_size_override("font_size",18)
		b.pressed.connect(select.bind(i))
		b.add_theme_stylebox_override("hover",menu.style(Palette.HOVER))
		b.add_theme_stylebox_override("disabled",menu.style("193c43"))
		b.add_theme_color_override("font_disabled_color",Color("acceca"))
	list.add_child(note)
	note.add_theme_font_size_override("font_size",17)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color",Color("bce8df"))

func select(i):
	var h = menu.game.lodge
	if h.made.has(i): return
	h.tracked = -1 if h.tracked==i else i
	menu.game.SaveData.write(menu.game)
	menu.refresh()

func refresh():
	heading.text = Loc.t("제작 목표")
	var h = menu.game.lodge
	for i in cards.size():
		var b = cards[i]
		var active = h.tracked==i
		b.disabled = h.made.has(i)
		var bg = menu.style("185b52" if active else Palette.ROW)
		bg.set_border_width_all(2)
		bg.border_color = Color("ffce69") if active else Color.TRANSPARENT
		b.add_theme_stylebox_override("normal",bg)
		b.add_theme_color_override("font_color",Color("ffe3a0") if active else Color("e5f4f3"))
		var state = Loc.t("완성") if b.disabled else (Loc.t("추적 중") if active else Loc.t("선택"))
		b.text = "%s   ·   %s\n%s" % [h.GOODS[i],state,EFFECTS[i]]
		if not b.disabled: b.text += "\n"+h.materials(i)
	note.text = Loc.t("장비를 선택하면 판매할 때\n필요한 재료만 남겨요.")
	if h.tracked>=0:
		note.text = (Loc.t("집 제작대에서 만들 수 있어요.") if h.ready_to_craft(h.tracked) else Loc.t("필요한 수량만 자동 보관해요."))+Loc.t("\n다시 선택하면 추적을 멈춰요.")
	elif h.made.size()==cards.size():
		note.text = Loc.t("장비를 모두 완성했어요!\nT로 탐지기를 전환하세요.")
