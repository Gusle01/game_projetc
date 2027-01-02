extends Control

enum { BREAD=10, BAG, BLAST, LADDER, STONE, WOOD, SWIFT, PLAN, HEALTH, LIFT, LUCK, SPEED, REACH, MARKET }
const GOLD = Color("ffcf79")
const MINT = Color("79ebc6")
const IRON = Color("c8e2e9")
const INK = Color("132f3c")
var kind

static func attach(parent,id,at):
	var icon = new()
	icon.kind = id
	icon.position = at
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func block(x,y,w,h,tint,r=3):
	var style = StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(x,y,w,h))

func line(x,y,u,v,tint,width=2):
	draw_line(Vector2(x,y),Vector2(u,v),tint,width,true)

func _draw():
	draw_circle(Vector2.ZERO,21,Color("0c222d"))
	match kind:
		BREAD:
			draw_set_transform(Vector2.ZERO,-0.42)
			block(-16,-9,32,19,Color("cc733e"),10)
			block(-16,-10,32,16,GOLD,9)
			for x in [-7,0,7]: line(x-2,-7,x+1,0,Color("ab5f34"),3)
		BAG:
			draw_arc(Vector2(0,-7),6,PI,TAU,12,IRON,3,true)
			block(-12,-9,24,23,Color("b87340"),6)
			block(-12,-9,24,11,GOLD,5)
			block(-3,0,6,6,IRON,1)
		BLAST:
			draw_arc(Vector2(7,-7),6,PI,TAU,12,GOLD,2,true)
			for x in [-10,-3,4]: block(x,-8,6,21,Color("ff765c"))
			block(-11,-1,22,6,IRON,1)
			draw_circle(Vector2(12,-10),3,GOLD)
		LADDER:
			for x in [-9,9]: block(x-2,-14,4,28,GOLD,1)
			for y in [-9,-3,3,9]: line(-8,y,8,y,IRON)
		STONE,SWIFT,MARKET:
			var tint = MINT if kind==STONE else (GOLD if kind==MARKET else Color("c4a3ff"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-15),Vector2(11,-2),Vector2(0,15),Vector2(-11,-2)]),tint.darkened(0.27))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-15),Vector2(0,15),Vector2(-11,-2)]),tint)
			line(0,-11,-6,-3,Color.WHITE)
			if kind==SWIFT:
				for y in [-5,1]: line(-15,y,-9,y,IRON)
		WOOD:
			for y in [-8,0,8]:
				block(-12,y-4,25,7,Color("b57842"))
				draw_circle(Vector2(-10,y),4,GOLD)
				draw_circle(Vector2(-10,y),2,Color("9c653e"))
		PLAN:
			block(-11,-14,22,28,Color("4988b5"))
			for y in [-9,7,11]: line(-7,y,7,y,IRON)
			draw_circle(Vector2(0,-1),5,IRON,false,2,true)
		HEALTH:
			block(-5,-14,10,28,Color("ff887f"))
			block(-14,-5,28,10,Color("ff887f"))
		LIFT:
			for x in [-13,13]: line(x,-14,x,14,IRON)
			block(-10,-6,20,18,GOLD)
			line(0,-14,0,-5,IRON)
			line(0,-3,0,12,INK)
		LUCK:
			for i in 4: draw_circle(Vector2(7,0).rotated(i*PI/2),6,MINT)
			draw_circle(Vector2.ZERO,3,GOLD)
		SPEED:
			for x in [-10,0,10]:
				line(x-4,-9,x+3,0,MINT,3)
				line(x+3,0,x-4,9,MINT,3)
		REACH:
			for r in [6,13]: draw_circle(Vector2.ZERO,r,IRON,false,2,true)
			draw_circle(Vector2.ZERO,3,GOLD)
