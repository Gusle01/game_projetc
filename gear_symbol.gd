extends Control

var kind = 0
const GOLD = Color("ffbf59")
const STEEL = Color("badae8")
const MINT = Color("67ebc7")

func _draw():
	var o = Vector2.ZERO
	if kind==1:
		draw_line(Vector2(-11,12),Vector2(8,-8),GOLD,4,true)
		draw_colored_polygon(PackedVector2Array([Vector2(-10,-12),Vector2(0,-12),Vector2(8,-9),Vector2(13,-1),Vector2(14,9),Vector2(6,-3),Vector2(-3,-7),Vector2(-10,-7)]),STEEL)
		draw_circle(Vector2(5,-6),2,Color("35404a"))
	elif kind==0:
		draw_line(Vector2(-10,11),Vector2(7,-6),GOLD,4,true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(10,-14),Vector2(15,-5),Vector2(8,3)]),Color("d98448"))
		draw_circle(Vector2(-9,10),5,STEEL,false,2,true)
	elif kind<4:
		draw_line(Vector2(-7,3),Vector2(-10,13),STEEL,6,true)
		draw_colored_polygon(PackedVector2Array([Vector2(3,-8),Vector2(17,-3),Vector2(3,2)]),STEEL)
		draw_rect(Rect2(-14,-11,19,16),GOLD if kind==3 else MINT)
		for i in 3: draw_line(Vector2(-10+4*i,-6),Vector2(-10+4*i,0),Color("163744"),2)
	elif kind==4:
		for i in 3: draw_rect(Rect2(-14+i*10,10-i*7,7,-11),GOLD)
	elif kind==5:
		for i in [-1,0,1]:
			var v = Vector2(i*10,0)
			draw_polyline(PackedVector2Array([v+Vector2(-4,-10),v+Vector2(4,0),v+Vector2(-4,10)]),MINT,3,true)
	elif kind==6:
		draw_circle(o,13,STEEL,false,2,true)
		draw_circle(o,7,MINT,false,2,true)
		draw_circle(o,2,GOLD)
	else:
		draw_circle(o,12,GOLD,false,3,true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(6,0),Vector2(0,9),Vector2(-6,0)]),MINT)
