extends Control

var value = 3

func _draw():
	var font = ThemeDB.fallback_font
	var spacing = (size.x-54)/20
	for n in 21:
		var x = 27+spacing*n
		var color = Color("ffb255") if n<=value else Color("365763")
		if n==13: color = Color("62f2bf")
		draw_rect(Rect2(x-8,39,16,40),color)
		if n%5==0 or n==13:
			draw_string(font,Vector2(x-18,105),str(n),HORIZONTAL_ALIGNMENT_CENTER,36,16,Color("acfce4") if n==13 else Color.WHITE)
	var tip = Vector2(27+value*spacing,35)
	draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-9,-12),tip+Vector2(9,-12)]),Color("ffe5a5"))
