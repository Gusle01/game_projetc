extends Control

const Catalog = preload("res://catalog.gd")
var kind = -1
const INK = Color("10243b")
const GOLD = Color("ffdc82")

func set_kind(id):
	kind = id
	queue_redraw()

func poly(points,tint):
	draw_colored_polygon(PackedVector2Array(points),tint)

func ring(p,r,c,w=2):
	draw_arc(p,r,0,TAU,28,c,w,true)

func shard(center,angle,length,tint):
	var tip = center+Vector2.UP.rotated(angle)*length
	var l = Vector2.LEFT.rotated(angle)*length*0.27
	var shoulder = center.lerp(tip,0.70)
	poly([center+l,shoulder+l,tip,center],tint.lightened(0.40))
	poly([center,tip,shoulder-l,center-l],tint.darkened(0.24))
	poly([shoulder+l,tip,shoulder-l,shoulder],tint.lightened(0.67))
	draw_line(center,shoulder,tint,1.6,true)

func _draw():
	if kind<0: return
	var c = Color(Catalog.COLORS[kind])
	var light = c.lightened(0.46)
	var dark = c.darkened(0.32)
	var o = Vector2.ZERO
	draw_set_transform(Vector2(32,get_parent().size.y*0.5))
	draw_circle(Vector2(0,1),18,Color("0d202bb0"))
	match kind:
		2,4,5,13,16,33,34,35,37,38,41,44,46:
			shard(Vector2(-6,11),-0.47,21,c.darkened(0.16))
			shard(Vector2(6,11),0.54,19,c)
			shard(Vector2(0,13),0.06,30,c)
		0,8,9,10,11,36,43,45,50,51,52:
			var a = Vector2(-16,4)
			var b = Vector2(-8,-10)
			var d = Vector2(5,-14)
			var e = Vector2(16,-3)
			var f = Vector2(11,10)
			var h = Vector2(-5,15)
			poly([a,b,d,e,f,h],dark)
			poly([a,b,d,Vector2(2,0)],light)
			poly([d,e,f,Vector2(2,0)],c)
			poly([a,Vector2(2,0),h],c.darkened(0.15))
			draw_polyline(PackedVector2Array([Vector2(-10,8),Vector2(1,-1),Vector2(4,0),Vector2(11,-7)]),light,2.1,true)
			for j in 3:
				draw_circle(Vector2(-6+j*5,-5+(kind+j*7)%11),1.6,GOLD if kind==11 else light)
		1,7,12,30:
			draw_circle(o,15,dark)
			draw_circle(Vector2(0,-1),13,c)
			ring(o,10,light)
			if kind==1: draw_rect(Rect2(-4,-4,8,8),INK)
			if kind==7:
				poly([Vector2(4,-12),Vector2(3,3),Vector2(-4,12),Vector2(-3,-3)],Color("cf544b"))
			if kind==12:
				draw_line(o,Vector2(0,-8),INK,2)
				draw_line(o,Vector2(6,0),INK,2)
				ring(Vector2(0,-15),3,GOLD)
			if kind==30: draw_line(Vector2(-6,5),Vector2(6,-5),Color.WHITE,3)
		3,26,29,31:
			draw_rect(Rect2(-16,-9,32,21),dark)
			draw_rect(Rect2(-15,-11,30,19),c)
			draw_rect(Rect2(-12,-8,24,13),light,false,2)
			if kind==29:
				draw_line(Vector2(0,-11),Vector2(0,12),INK,5)
				draw_circle(o,5,GOLD)
			if kind==26:
				for x in [-15,15]: draw_circle(Vector2(x,0),4,Color("203b52"))
			if kind==31: draw_circle(o,7,Color("b53f5b"))
		6:
			ring(Vector2(-8,-7),6,c,4)
			draw_line(Vector2(-4,-3),Vector2(12,13),c,5)
			draw_line(Vector2(8,9),Vector2(13,4),light,4)
		14,15,17,18,19:
			draw_line(Vector2(0,14),Vector2(0,-6),c,3)
			for side in [-1,1]:
				poly([Vector2(0,9),Vector2(13*side,5),Vector2(16*side,-4),Vector2(4*side,0)],dark)
			for i in 5: draw_circle(Vector2.UP.rotated(i*TAU/5)*6+Vector2(0,-6),5,c)
			draw_circle(Vector2(0,-6),4,GOLD)
		20,22,23,24:
			draw_set_transform(Vector2(32,get_parent().size.y*0.5),0,Vector2(0.82 if kind==24 else 1,1))
			draw_circle(o,15,c)
			if kind==23:
				var spiral = PackedVector2Array()
				for i in 50: spiral.append(Vector2.RIGHT.rotated(i*0.26)*i*0.27)
				draw_polyline(spiral,dark,2,true)
			elif kind==24:
				for p in [Vector2(-4,-6),Vector2(6,-1),Vector2(-2,7)]: draw_circle(p,3,dark)
			else:
				for i in range(-2,3): draw_line(Vector2(0,12),Vector2(i*5,-10),dark,2)
		53:
			for i in 4:
				poly([o,Vector2.UP.rotated(i*PI/2)*17,Vector2.UP.rotated((i+1)*PI/2)*17],[light,c,dark,c][i])
			draw_line(Vector2(0,-17),o,Color.WHITE,2,true)
		47,48,49:
			ring(Vector2(0,4),11,GOLD,4)
			poly([Vector2(-9,-9),Vector2(0,-17),Vector2(9,-9),Vector2(0,0)],c)
		39:
			draw_polyline(PackedVector2Array([Vector2(-9,-15),Vector2(-9,3),Vector2(9,3),Vector2(9,-15)]),c,5,true)
			draw_line(Vector2(0,3),Vector2(0,16),GOLD,5)
		40:
			draw_circle(o,9,c)
			ring(o,14,GOLD,3)
			draw_circle(Vector2(-3,-3),4,light)
		27:
			poly([Vector2(-16,-9),Vector2(-7,0),Vector2(0,-15),Vector2(7,0),Vector2(16,-9),Vector2(12,11),Vector2(-12,11)],c)
			draw_circle(Vector2(0,3),4,Color("20ac80"))
		28:
			draw_line(Vector2(-11,11),Vector2(11,-11),c,8)
			for p in [Vector2(-14,8),Vector2(-8,14),Vector2(14,-8),Vector2(8,-14)]: draw_circle(p,5,c)
		_:
			var edges = 5+kind%3
			var points = PackedVector2Array()
			for i in edges: points.append(Vector2.UP.rotated(i*TAU/edges)*16)
			draw_colored_polygon(points,c)
			for i in edges:
				poly([o,points[i],points[(i+1)%edges]],light if i==0 else (dark if i<4 else c))
			if kind==25: draw_circle(o,5,INK)
			if kind==32: ring(o,11,GOLD)
