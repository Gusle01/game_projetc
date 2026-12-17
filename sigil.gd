extends Control

var id = 0
var tint = Color.WHITE

func _draw():
	var o = Vector2.ZERO
	draw_circle(o,24,Color("102e3c"))
	draw_arc(o,23,0,TAU,40,Color(tint,0.48),1.5,true)
	match id:
		0:
			for i in 4: draw_circle(Vector2(6,6).rotated(i*PI/2),5.5,tint)
		1:
			for i in [-1,1]:
				var c = Vector2(i*5,i*4)
				draw_rect(Rect2(c-Vector2(7,8),Vector2(14,16)),Color("102e3c"))
				draw_rect(Rect2(c-Vector2(7,8),Vector2(14,16)),tint,false,2.5)
		2:
			draw_colored_polygon(PackedVector2Array([Vector2(3,-15),Vector2(-10,2),Vector2(-1,2),Vector2(-4,15),Vector2(11,-3),Vector2(2,-3)]),tint)
		3:
			for i in 8:
				var d = Vector2.RIGHT.rotated(i*PI/4)
				draw_line(d*6,d*(16 if i%2 else 12),tint,3,true)
			draw_circle(o,3,tint)
		4:
			draw_arc(o,10,0,PI,16,tint,6,true)
			for x in [-10,10]: draw_line(Vector2(x,0),Vector2(x,-11),tint,6,true)
		5:
			for d in [Vector2.UP,Vector2.RIGHT]: draw_line(-d*12,d*12,tint,7,true)
