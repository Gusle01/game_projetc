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
	if g.menu.shop not in [1,2,3,4]:
		button.tooltip_text = "  ".join([label,description,price,status])
	if g.menu.shop in [1,2,3,4] and cost>0:
		var comparison = detail
		if id in [1,2]:
			comparison = Loc.t("간격 %.3f → %.3f초   ·   반경 %.2f → %.2fm") % [g.dig_interval(0),g.dig_interval(0,id),g.dig_radius(),g.dig_radius(id)]
		g.menu.dialogue.summary.bind_offer(button,title,comparison,g.cash,g.cash-cost,primary)
	button.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if symbol>=0:
		if symbol>=10:
			preload("res://shop_symbol.gd").attach(self,symbol,Vector2(31,36))
			return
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
	var skin = preload("res://ui_skin.gd")
	var inactive = get_parent().disabled
	var ink = Color(skin.MUTED if inactive else "f7fdff")
	var accent = skin.ALERT if shortfall else (skin.LINE if inactive else skin.MINT)
	draw_line(Vector2(3,10),Vector2(3,size.y-10),Color(accent),3)
	var muted = Color(skin.MUTED)
	if primary:
		var chip = StyleBoxFlat.new()
		chip.bg_color = Color("b6cbd1" if get_parent().disabled else "ffda87")
		chip.set_corner_radius_all(6)
		draw_style_box(chip,Rect2(left,12,26,24))
		draw_string(font,Vector2(left,30),shortcut_key,HORIZONTAL_ALIGNMENT_CENTER,26,16 if shortcut_key.length()==1 else 10,Color("152e38"))
	if size.y<50 and symbol<0 and not primary:
		var span = font.get_string_size(price,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		var start_x = left+minf(325,size.x-span-280)
		draw_string(font,Vector2(left,28),title,HORIZONTAL_ALIGNMENT_LEFT,start_x-left-10,16,ink)
		draw_string(font,Vector2(start_x,28),detail,HORIZONTAL_ALIGNMENT_LEFT,size.x-start_x-span-34,14,muted)
		draw_string(font,Vector2(size.x-160,28),price,HORIZONTAL_ALIGNMENT_RIGHT,141,16,Color("ffdc8b"))
		return
	var right = maxf(font.get_string_size(price,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x,font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
	var column = minf(maxf(130,right+28),size.x*0.46)
	if price.is_empty() and status.is_empty(): column = 0
	if column>0:
		draw_line(Vector2(size.x-column-12,10),Vector2(size.x-column-12,size.y-10),Color("ffffff30"),1)
	var space = size.x-26-left-column
	var start = left+(35 if primary else 0)
	var px = 20
	while px>13 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>space-start+left: px -= 1
	draw_string(font,Vector2(start,31),title,HORIZONTAL_ALIGNMENT_LEFT,space-start+left,px,ink)
	px = 16
	while px>12 and font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>space: px -= 1
	draw_string(font,Vector2(left,56),detail,HORIZONTAL_ALIGNMENT_LEFT,space,px,muted)
	if column>0:
		var status_px = 16
		while status_px>12 and font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,status_px).x>column-20: status_px -= 1
		draw_string(font,Vector2(size.x-column,31),price,HORIZONTAL_ALIGNMENT_RIGHT,column-20,20,Color(skin.GOLD))
		draw_string(font,Vector2(size.x-column,56),status,HORIZONTAL_ALIGNMENT_RIGHT,column-20,status_px,Color(skin.ALERT) if shortfall else (muted if inactive else Color(skin.MINT)))
