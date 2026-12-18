extends Button

const Loc = preload("res://locales.gd")

var rail = StyleBoxFlat.new()
var heading = ""
var detail = ""

func setup(title,description):
	heading = title
	detail = description
	tooltip_text = description
	toggle_mode = true
	custom_minimum_size = Vector2(380,68)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	rail.set_corner_radius_all(11)
	for state in ["normal","hover","pressed","hover_pressed"]:
		var bg = StyleBoxFlat.new()
		bg.set_corner_radius_all(11)
		bg.bg_color = Color({"normal":"1b404b","hover":"295764","pressed":"164c4b","hover_pressed":"24625d"}[state])
		add_theme_stylebox_override(state,bg)

func _draw():
	var font = get_theme_font("font")
	draw_string(font,Vector2(17,28),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("fff5de"))
	draw_string(font,Vector2(17,52),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("b6d2d6"))
	var on = button_pressed
	var x = size.x-63
	rail.bg_color = Color("61dcb6" if on else "53707c")
	draw_style_box(rail,Rect2(x,22,46,24))
	draw_circle(Vector2(x+(34 if on else 12),34),9,Color("10363c" if on else "eef4f7"),true,-1,true)
	draw_string(font,Vector2(x-31,40),Loc.t("켬") if on else Loc.t("끔"),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("82edcd" if on else "c2dade"))
