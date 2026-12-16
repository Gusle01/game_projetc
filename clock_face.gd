extends Control

var hour = 12
var minute = 30

func _draw():
	var center = size*0.5
	draw_circle(center,92,Color("e4b961"))
	draw_circle(center,86,Color("0c2037"))
	for i in 12:
		var ray = Vector2.UP.rotated(i*TAU/12)
		draw_line(center+ray*67,center+ray*79,Color("ffedbc"),5 if i%3==0 else 2,true)
	var long_hand = Vector2.UP.rotated(minute*TAU/60)
	var short_hand = Vector2.UP.rotated((hour+minute/60.0)*TAU/12)
	draw_line(center,center+long_hand*65,Color("99e5db"),4,true)
	draw_line(center,center+short_hand*46,Color("ffca60"),8,true)
	draw_circle(center,7,Color("fff7cd"))
