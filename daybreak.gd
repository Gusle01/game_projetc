extends Control

var elapsed = 0.0

func begin(reduced):
	custom_minimum_size.y = 240
	clip_contents = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	if reduced:
		elapsed = 5.0
		set_process(false)

func _process(dt):
	elapsed = minf(5,elapsed+dt)
	queue_redraw()
	if elapsed>=5: set_process(false)

func _draw():
	var t = smoothstep(0,4.5,elapsed)
	var center = size.x*0.5
	var top = Color("07152d").lerp(Color("245778"),t)
	var base = Color("426285").lerp(Color("ffc075"),t)
	for y in range(0,240,3):
		draw_rect(Rect2(0,y,size.x,3),top.lerp(base,smoothstep(0,175,y)))
	for i in 56:
		draw_circle(Vector2(fmod(i*97.8,size.x),i*i%113),1,Color(1,1,1,0.7-t*0.65))
	var sun = Vector2(center,183-105*t)
	for r in range(110,26,-4): draw_circle(sun,r,Color(1,0.75,0.35,0.032))
	draw_circle(sun,28,Color("fff4c5"))
	for layer in 3:
		var ridge = PackedVector2Array([Vector2(0,240)])
		for i in 51:
			var h = 131+layer*31+sin(i*0.42+layer*3)*14+sin(i*2.4)*6-absf(i-25)*1.5
			ridge.append(Vector2(size.x*i/50,h+(1-t)*layer*6))
		ridge.append(Vector2(size.x,240))
		draw_colored_polygon(ridge,[Color("865c61"),Color("394056"),Color("142839")][layer])
	for side in [1,-1]:
		draw_set_transform(Vector2(0 if side==1 else size.x,0),0,Vector2(side,1))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(222,0),Vector2(169,22),Vector2(125,29),Vector2(88,105),Vector2(115,168),Vector2(181,204),Vector2(213,240),Vector2(0,240)]),Color("091624"))
		draw_colored_polygon(PackedVector2Array([Vector2(88,105),Vector2(115,168),Vector2(181,204),Vector2(114,184),Vector2(65,135)]),Color("273445"))
	draw_set_transform(Vector2.ZERO)
	draw_string(ThemeDB.fallback_font,Vector2(0,220),"500 m",HORIZONTAL_ALIGNMENT_CENTER,size.x,32,Color("fff4c5"))
