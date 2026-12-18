extends Control

const Loc = preload("res://locales.gd")

const GOLD = Color("ffce71")
const MINT = Color("7aebcc")
const RED = Color("ffae96")
var delta = 0
var tint = MINT
var age = 0.0
var heading = ""
var note = ""
var frame = StyleBoxFlat.new()
var font = ThemeDB.fallback_font

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(330,513)
	size = Vector2(689,53)
	frame.set_corner_radius_all(11)
	frame.set_border_width_all(1)
	clear()

func clear():
	hide()
	set_process(false)

func present(g,index,before,price):
	var forge = g.forge
	var after = forge.level(index)
	delta = after-before
	tint = MINT if delta>0 else (GOLD if delta==0 else RED)
	frame.bg_color = Color("124940" if delta>0 else ("493d29" if delta==0 else "502f34"))
	frame.border_color = tint.darkened(0.35)
	heading = Loc.t("강화 성공") if delta>0 else (Loc.t("단계 유지") if delta==0 else Loc.t("한 단계 하락"))
	note = "%s   +%d  →  +%d" % [forge.label(index),before,after]
	if index==forge.CHARM:
		heading = Loc.t("제작 완료")
		note = Loc.t("행운의 브로치 착용   ·   성공률 +10%p")
	elif delta<=0: note += Loc.t("    ·    다음 성공률 %d%%") % forge.odds(index)[0]
	note += "    /    −"+g.hud.money(price)
	age = 1.0 if g.tool.reduced else 0.0
	show()
	set_process(not g.tool.reduced)
	queue_redraw()

func _process(dt):
	age = minf(1,age+dt/0.85)
	if age>=1 or not is_visible_in_tree(): set_process(false)
	queue_redraw()

func _draw():
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var mid = Vector2(31,26)
	var pulse = sin(PI*age)
	draw_circle(mid,17+2*pulse,tint.darkened(0.58))
	if delta==0:
		for y in [-4,4]:
			draw_line(mid+Vector2(-8,y),mid+Vector2(8,y),tint,3,true)
	else:
		for y in [-4,4]:
			var p = mid+Vector2(0,y-3*pulse*delta)
			draw_polyline(PackedVector2Array([p+Vector2(-8,3*delta),p+Vector2(0,-3*delta),p+Vector2(8,3*delta)]),tint,3,true)
	draw_string(font,Vector2(59,33),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,20,tint)
	draw_line(Vector2(182,12),Vector2(182,41),Color("ffffff44"),1)
	draw_string(font,Vector2(201,33),note,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fff5d9"))
	if age>=1: return
	if delta>0:
		for i in 18:
			var t = clampf((age-0.045*(i%5))*1.22,0,1)
			var a = (i*2.4)
			var p = mid+Vector2(cos(a),sin(a))*(18+44*t)
			var radius = 4*sin(PI*t)
			var color = GOLD if i%2 else MINT
			draw_line(p-Vector2.UP*radius,p+Vector2.UP*radius,color,1.6,true)
			draw_line(p-Vector2.RIGHT*radius,p+Vector2.RIGHT*radius,color,1.6,true)
	else:
		var r = 18+10*age
		draw_arc(mid,r,0,TAU,40,Color(tint,1-age),2,true)
