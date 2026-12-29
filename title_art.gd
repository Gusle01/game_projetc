extends Control

const Loc = preload("res://locales.gd")

# Original vector title scene, laid out in the game's 1280 x 720 canvas.
var font = ThemeDB.fallback_font
const INK = "182c37"

func oval(x,y,w,h,c):
	draw_set_transform(Vector2(x,y),0,Vector2(w,h)/100.0)
	draw_circle(Vector2.ZERO,100,Color(c),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func dome(x,y,w,h,c):
	var points = []
	for j in 61:
		var a = PI*j/60
		points.append(Vector2(x+cos(a)*w,y-sin(a)*h))
	shape(points,c)

func shape(points,c):
	draw_colored_polygon(PackedVector2Array(points),Color(c))

func star(x,y,r,c):
	var points = []
	for k in 8:
		points.append(Vector2(x,y)+Vector2.UP.rotated(k*PI/4)*(r if k%2==0 else r*0.31))
	shape(points,c)

func gem(x,y,w,h,angle,c):
	var origin = Vector2(x,y)
	var colors = [Color(c).darkened(0.35),Color(c),Color(c).lightened(0.54)]
	var top = origin+Vector2(0,-h).rotated(angle)
	for i in 3:
		var a = Vector2((i-1.5)*w,0).rotated(angle)
		var b = Vector2((i-0.5)*w,0).rotated(angle)
		var up = Vector2(0,-h*0.74).rotated(angle)
		draw_colored_polygon([origin+a,origin+b,origin+b+up,origin+a+up],colors[i])
		draw_colored_polygon([origin+a+up,origin+b+up,top],colors[i].lightened(0.22))

func word(x,y,txt,px,tint):
	while font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>515: px -= 1
	var pos = Vector2(x,y)
	for dy in [9,0]:
		draw_string_outline(font,pos+Vector2(0,dy),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,18,Color(INK))
	draw_string_outline(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(tint))
	draw_string(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(tint))

var recovery = ""
var resume = false
var best = 0.0
var wallet = ""
var finds = 0
var total = 0

var clock = 0.0
var last_frame = -1

func _process(dt):
	if not is_visible_in_tree(): return
	clock += dt
	# Limit redraws of the illustrated landscape to 20 Hz.
	var frame = int(clock*20)
	if frame!=last_frame:
		last_frame = frame
		queue_redraw()

func present(game):
	if game.tool.reduced: clock = 0.0
	set_process(not game.tool.reduced)
	resume = game.resumed
	recovery = ""
	if game.from_backup: recovery = Loc.t("이전 백업에서 복구했어요.")
	if game.unreadable: recovery = Loc.t("저장 손상 · 다른 광산을 선택하세요.")
	best = game.progress.record
	wallet = game.hud.money(game.cash)
	finds = game.discovered.size()
	total = game.LOOT.size()
	queue_redraw()

func tile(area,color,radius):
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(color)
	bg.set_corner_radius_all(radius)
	draw_style_box(bg,area)

func caption(x,y,value,tint,px):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(tint))

func draw_start():
	tile(Rect2(83,356,510,282),"13212aba",26)
	tile(Rect2(83,348,510,282),preload("res://ui_skin.gd").PANEL,20)
	tile(Rect2(106,438,464,4),"314952",2)
	if resume and best>0: tile(Rect2(106,438,464*minf(1,best/500.0),4),"89e9c6",2)
	draw_circle(Vector2(122,385),14,Color("184e52"))
	draw_circle(Vector2(122,385),6,Color("77ebc6"))
	caption(148,393,Loc.t("저장된 탐험") if resume else Loc.t("첫 탐험"),"87f0d4",21)
	if recovery!="":
		caption(111,428,recovery,"ffcf8d",18)
	elif resume:
		draw_string(font,Vector2(262,392),Loc.t("최고 깊이  %.1f m") % best,HORIZONTAL_ALIGNMENT_RIGHT,299,20,Color("ffdc84"))
		caption(111,428,Loc.t("발견물  %d / %d") % [finds,total],"e6f3ed",18)
		draw_string(font,Vector2(286,428),Loc.t("소지금  ")+wallet,HORIZONTAL_ALIGNMENT_RIGHT,275,18,Color("e6f3ed"))
	else:
		caption(111,428,Loc.t("마당에서 시작해 지하 500m까지 탐험해 보세요."),"fff4d3",19)
		for i in 3: star(490+i*28,385,8+i%2*4,"ffda7a")

func _draw():
	var rng = RandomNumberGenerator.new()
	rng.seed = 907
	for j in 100:
		draw_rect(Rect2(0,j*6,1280,7),Color("4cbed1").lerp(Color("ffe3a5"),j/99.0))
	for i in 5:
		oval(989,234,190-i*22,190-i*22,"fff2ad37" if i<4 else "fff4c0")
	for cloud in [Vector2(67,140),Vector2(516,89),Vector2(1222,161),Vector2(765,209)]:
		for k in 5: oval(cloud.x+52*k-93+18*sin(clock*0.28+cloud.y),cloud.y,65,11+sin(k*PI/4)*27,"fff8dc")
	for layer in 3:
		var base = 310+layer*83
		var ridge = [Vector2(-10,720)]
		for k in range(-1,21):
			ridge.append(Vector2(k*69,base+rng.randf_range(-85,35)))
		ridge.append(Vector2(1400,720))
		shape(ridge,["80b5aa","4c9689","286968"][layer])
	for k in 48:
		var x = k*29
		var y = 461+rng.randf_range(-48,45)
		for j in 3:
			var w = 44-j*9
			shape([Vector2(x-w,y-j*32),Vector2(x,y-j*32-82),Vector2(x+w,y-j*32)],"1b5860" if k%2 else "21525a")
	# Cross-section of a tunnel.
	for i in 3:
		var edge = [Vector2(0,734)]
		for k in 33:
			edge.append(Vector2(k*40,452+24*i+sin(k*0.4)*20-65*cos(k*0.16)+rng.randf_range(-6,8)))
		edge.append(Vector2(1280,734))
		shape(edge,["9eba57","9c5e39","452f39"][i])
	for k in 110:
		var x = rng.randi_range(0,1280)
		var y = rng.randi_range(566,720)
		oval(x,y,rng.randf_range(3,19),rng.randf_range(2,7),"302735" if k%2 else "61403f")
	for side in [-1,1]:
		var center = 931+side*228
		for i in 4:
			gem(center+i*26,575,18,110+44*sin(i*1.8+side),side*0.38+i*0.12,"36c6ba" if side==1 else "9b7bcc")
	# Tori's lamp, helmet, whiskers and digging gloves.
	oval(943,470,223,191,INK)
	oval(943,464,213,185,"593c3c")
	oval(933,475,180,142,"785047")
	oval(930,478,133,97,"efb580")
	for side in [-1,1]:
		var x = 931+side*94
		var blink = smoothstep(0.0,0.11,absf(fmod(clock,5.1)-3.1))
		oval(x,410,17,3+20*blink,INK)
		if blink>0.4: oval(x-4,410-8*blink,5,7*blink,"fff9db")
		oval(931+side*136,456,24,12,"d07a65")
		for j in 2:
			draw_line(Vector2(931+side*137,475+j*14),Vector2(931+side*190,468+j*27),Color("ffc992"),4,true)
	draw_arc(Vector2(932,477),33,0.35,PI-0.35,25,Color(INK),6,true)
	oval(932,450,50,32,INK)
	oval(932,445,46,28,"ef8271")
	oval(918,435,12,6,"ffce9e")
	dome(943,303,197,134,INK)
	dome(943,307,188,129,"d46c25")
	dome(935,294,168,114,"ffae30")
	oval(872,222,43,12,"ffd971")
	draw_rect(Rect2(751,294,384,47),Color("8b4826"))
	for j in 3: oval(944,343-j*5,232-j*7,36-j*5,[INK,"ed8528","ffca46"][j])
	for j in 5: oval(931,289,79-11*j,79-11*j,[INK,"446171","1a353d","ffc03e","fff6c1"][j])
	for i in 4:
		draw_circle(Vector2(931,289),46+i*19+6*sin(clock*1.7),Color("fff1ab16"))
	star(924,278,28+6*sin(clock*1.7),"ffffff")
	oval(948,657,298,42,"292433")
	for side in [-1,1]:
		var x = 945+side*158
		oval(x,571,98,70,INK)
		oval(x,567,89,62,"bb6740")
		for j in range(-1,2):
			oval(x+j*50,606,26,44,INK)
			oval(x+j*50,603,20,38,"ffe3ab")
	for k in 16:
		star(rng.randf_range(637,1268),rng.randf_range(525,712)-9*sin(clock+k),rng.randf_range(3,11)*(1.0+0.32*sin(clock*2+k)),"ffdf88")
	word(106,191,Loc.t("지구"),116,"fff8d7")
	word(99,310,Loc.t("반대편까지"),110,"ffc445")
	var accent_x = 402 if Loc.language!="en" else 640
	star(accent_x,110,24,"fff4c0")
	star(accent_x+40,151,12,"fff4c0")
	draw_start()
	tile(Rect2(80,641,86,54),"102732",10)
	caption(94,664,"v0.37","b8d3d9",16)
	caption(103,685,"RC15.22","ffcf79",16)
