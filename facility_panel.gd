extends Control

const Loc = preload("res://locales.gd")

# Workshop overview. The gantry and scout are drawn on the same scale as the item icons.
var workshop
const INK = Color("0d2732")
const GOLD = Color("ffcb68")
const MINT = Color("70e3c1")
const STEEL = Color("a9cbd6")
const PAPER = Color("fff4d8")

func _ready():
	custom_minimum_size.y = 146
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func panel(x,y,w,h,color,r=9):
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(r)
	draw_style_box(style,Rect2(x,y,w,h))

func text(x,y,s,c,px):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _draw():
	if not workshop: return
	var w = workshop
	var cap = w.CAPACITY[w.freight]
	panel(0,0,size.x,146,INK,14)
	draw_line(Vector2(367,18),Vector2(367,127),Color("325564"),2)
	# Crane with a hanging ore crate.
	draw_circle(Vector2(65,69),48,Color("163d47"))
	var beam = GOLD if cap else STEEL
	for i in 3:
		var y = 46+i*17
		draw_line(Vector2(39,y),Vector2(55,y+17),beam,3,true)
		draw_line(Vector2(39,y+17),Vector2(55,y),beam,3,true)
	for x in [39,55]: draw_line(Vector2(x,44),Vector2(x,97),beam,4)
	draw_line(Vector2(48,41),Vector2(56,27),beam,3,true)
	draw_line(Vector2(56,27),Vector2(97,41),beam,3,true)
	panel(28,40,79,7,beam,3)
	panel(29,97,36,7,STEEL,3)
	draw_line(Vector2(87,47),Vector2(87,70),STEEL,2)
	panel(72,69,30,24,Color("c47c43"),4)
	for x in [77,92]: panel(x,69,4,24,GOLD,1)
	text(127,41,Loc.t("운송기   Lv.%d") % w.freight,PAPER,21)
	text(127,74,Loc.t("창고  %d / %d칸") % [w.cargo.size(),cap] if cap else Loc.t("설치하면 창고 16칸 제공"),STEEL,17)
	panel(127,91,210,10,Color("34535f"),5)
	if cap and w.cargo.size():
		panel(127,91,210.0*w.cargo.size()/cap,10,GOLD if w.cargo.size()>=cap else MINT,5)
	text(127,128,Loc.t("미설치") if not cap else (Loc.t("자동 발송 켜짐") if w.automatic else Loc.t("자동 발송 꺼짐")),MINT if cap and w.automatic else STEEL,16)
	# Lumi, the ore scanner.
	draw_circle(Vector2(432,69),48,Color("163d47"))
	draw_line(Vector2(432,49),Vector2(432,33),STEEL,3)
	draw_circle(Vector2(432,33),5,GOLD)
	for x in [390,464]: panel(x,60,10,24,GOLD,5)
	panel(399,48,66,47,STEEL,17)
	panel(405,54,54,33,INK,13)
	for x in [420,444]: panel(x,63,6,14,MINT,3)
	for y in [101,109]: draw_line(Vector2(423,y),Vector2(441,y),MINT,3)
	text(492,43,Loc.t("탐사 로봇 루미"),PAPER,21)
	text(492,75,Loc.t("희귀 광맥을 15초간 추적"),STEEL,17)
	text(492,109,w.game.keys.text(Loc.t("C 키로 탐사 시작")) if w.robot else Loc.t("구입 전"),MINT if w.robot else STEEL,17)
