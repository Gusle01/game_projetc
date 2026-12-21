extends Control

const Loc = preload("res://locales.gd")

# Keep the whole row clickable, including the price and availability text.
var title = ""
var detail = ""
var price = ""
var status = ""
var shortfall = false
var primary = false
var shortcut_key = "E"
var symbol = -1
var inset = 19

func attach(button,g,label,description,cost,id=-1,shortcut=false,blocked=""):
	name = "Offer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title = label
	detail = g.keys.text(description)
	symbol = id
	primary = shortcut
	shortcut_key = g.keys.key(KEY_E)
	if g.keys.code_for(KEY_E)<0: shortcut_key = "↵"
	shortfall = cost>g.cash and blocked.is_empty()
	price = g.hud.money(cost) if cost>0 else ""
	if not blocked.is_empty():
		status = blocked
	elif shortfall:
		status = g.hud.money(cost-g.cash)+Loc.t(" 부족")
	elif cost>0:
		status = Loc.t("구매 후 ")+g.hud.money(g.cash-cost)
	button.text = ""
	button.disabled = shortfall or not blocked.is_empty()
	button.custom_minimum_size.y = 72
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
	button.tooltip_text = "  ".join([label,description,price,status])
	if id in [1,2] and label==g.TOOLS[id]:
		button.tooltip_text += "\n"+Loc.t("간격 %.2f초    반경 %.2fm    체력 −%d") % [g.DELAYS[id],g.RADII[id],g.COSTS[id]]
	button.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if symbol>=0:
		var icon = preload("res://gear_symbol.gd").new()
		icon.kind = symbol
		icon.position = Vector2(34,36)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)

func summary(button,g,label,description,value,note):
	attach(button,g,label,description,0)
	price = value
	status = note
	button.tooltip_text = "  ".join([title,detail,price,status])

func _draw():
	var font = get_theme_font("font")
	var left = 59 if symbol>=0 else inset
	var ink = Color("fff5df")
	var muted = Color("c0dbdf")
	if primary:
		var chip = StyleBoxFlat.new()
		chip.bg_color = Color("b6cbd1" if get_parent().disabled else "ffda87")
		chip.set_corner_radius_all(6)
		draw_style_box(chip,Rect2(left,12,26,24))
		draw_string(font,Vector2(left,30),shortcut_key,HORIZONTAL_ALIGNMENT_CENTER,26,16 if shortcut_key.length()==1 else 10,Color("152e38"))
	draw_string(font,Vector2(left+(35 if primary else 0),31),title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)
	draw_string(font,Vector2(left,56),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,16,muted)
	draw_string(font,Vector2(size.x-205,31),price,HORIZONTAL_ALIGNMENT_RIGHT,186,20,Color("ffdc8b"))
	draw_string(font,Vector2(size.x-205,56),status,HORIZONTAL_ALIGNMENT_RIGHT,186,16,Color("ffb19f") if shortfall else muted)
