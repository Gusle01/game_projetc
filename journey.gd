extends Control

const GOLD = Color("ffcf6b")
const MINT = Color("69e5bd")
const IVORY = Color("fff5da")
const MUTED = Color("aac9cc")
const INK = Color("132e39")
var font = ThemeDB.fallback_font
var game
var badges = false
var toggle = Button.new()

func setup(menu):
	game = menu.game
	custom_minimum_size = Vector2(458,580)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(toggle)
	toggle.position = Vector2(25,510)
	toggle.size = Vector2(408,46)
	toggle.add_theme_font_size_override("font_size",18)
	toggle.add_theme_stylebox_override("normal",menu.style("255860"))
	toggle.add_theme_stylebox_override("hover",menu.style("377a7a"))
	toggle.pressed.connect(switch_view)
	refresh()

func switch_view():
	badges = not badges
	refresh()

func refresh():
	toggle.text = "동굴별 탐험 현황" if badges else "탐험 배지   %d / 8" % earned()
	queue_redraw()

func text_at(x,y,words,color=IVORY,px=18):
	draw_string(font,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func old_chests():
	var count = 0
	for i in 5:
		if game.expedition.opened.has(i): count += 1
	return count

func challenges():
	return [
		["첫 거래","매입소에서 판매",int(game.guide.sold),1],
		["보물 사냥꾼","동굴의 금빛 상자",old_chests(),5],
		["지하의 이웃","주민 의뢰 완료",game.guide.completed.size(),3],
		["마을의 장인","집에서 장비 제작",game.lodge.made.size(),3],
		["박물관장","발견물 도감 등록",mini(33,game.discovered.size()),33],
		["최심부 탐험가","최고 깊이 (m)",mini(200,floori(game.progress.record)),200],
		["심층 개척자","심층 상자 2개와 300m",int(game.expedition.opened.has(5))+int(game.expedition.opened.has(6))+int(game.progress.record>=300),3],
		["별의 계승자","장신구 3개와 500m",int(game.progress.record>=500)+int(game.discovered.has(47))+int(game.discovered.has(48))+int(game.discovered.has(49)),4]
	]

func earned():
	var count = 0
	for task in challenges():
		if task[2]>=task[3]: count += 1
	return count

func _draw():
	var frame = StyleBoxFlat.new()
	frame.bg_color = Color("102f39")
	frame.border_color = Color("5ba89d")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(22)
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	if badges: draw_badges()
	else: draw_route()

func room_status(i):
	var e = game.expedition
	if not e.visited.has(i): return "미탐사"
	if i>=7: return "장신구 적용 중" if e.opened.has(i) else "장신구 상자 열기"
	if i>=5: return "유물 회수 완료" if e.opened.has(i) else e.deep.prompt(i)
	if not e.opened.has(i): return "금빛 상자 찾기"
	if i==0: return "황동 열쇠 발견"
	if i==1:
		if game.solved: return "시계 수리 완료"
		return "멈춘 시계 조사" if game.discovered.has(6) else "26m 황동 열쇠 필요"
	if game.guide.completed.has(i-2): return "주민 의뢰 완료"
	return game.guide.NAMES[i-2]+"에게 보상 받기"

func draw_route():
	var e = game.expedition
	text_at(27,44,"지하 탐험 경로",IVORY,26)
	text_at(27,75,"최고 깊이 %.1fm   ·   비밀 상자 %d / 12" % [game.progress.record,game.lodge.opened.size()],MUTED,17)
	draw_line(Vector2(304,36),Vector2(432,36),Color("38616b"),6)
	draw_line(Vector2(304,36),Vector2(304+128*clampf(game.progress.record/500.0,0,1),36),MINT,6)
	draw_line(Vector2(48,108),Vector2(48,471),Color("38616b"),4)
	for i in 11:
		var y = 105+i*36
		var end = i==10
		var visited = game.progress.record>=500 if end else e.visited.has(i)
		var done = visited
		var title = "최심부"
		var depth = 500
		var note = "탐험 완료" if visited else "500m 도달"
		var tint = GOLD
		if not end:
			title = e.NAMES[i]
			depth = 1-e.FLOORS[i]
			note = room_status(i)
			done = e.opened.has(i) and (i>=5 or i==0 or (i==1 and game.solved) or game.guide.completed.has(i-2))
			tint = Color(e.HUES[i])
		draw_circle(Vector2(48,y+5),14,INK)
		draw_circle(Vector2(48,y+5),12,tint if visited else Color("55818b"),false,3,true)
		if done:
			draw_polyline(PackedVector2Array([Vector2(42,y+5),Vector2(47,y+10),Vector2(55,y)]),MINT,3,true)
		elif visited: draw_circle(Vector2(48,y+5),5,tint)
		text_at(73,y+10,"%dm" % depth,tint if visited else MUTED)
		text_at(139,y+10,title,IVORY if visited else MUTED,16)
		draw_string(font,Vector2(262,y+10),note,HORIZONTAL_ALIGNMENT_RIGHT,172,15,MINT if done else (GOLD if visited else MUTED))

func draw_badges():
	text_at(27,44,"탐험 배지",IVORY,26)
	text_at(27,75,"달성한 목표   %d / 8" % earned(),MUTED,17)
	var y = 120
	for task in challenges():
		var done = task[2]>=task[3]
		var tint = GOLD if done else Color("698997")
		var center = Vector2(53,y+3)
		draw_circle(center,22,Color("324e56"))
		draw_circle(center,20,tint,false,2,true)
		var points = PackedVector2Array()
		for j in 10:
			points.append(center+Vector2.UP.rotated(j*PI/5)*(14 if j%2==0 else 7))
		draw_colored_polygon(points,tint)
		text_at(91,y,task[0],tint if done else IVORY,19)
		text_at(91,y+24,task[1],MUTED,16)
		draw_string(font,Vector2(320,y+2),"%d / %d" % [task[2],task[3]],HORIZONTAL_ALIGNMENT_RIGHT,107,17,MINT if done else MUTED)
		draw_line(Vector2(315,y+17),Vector2(427,y+17),Color("345663"),6)
		if task[2]>0: draw_line(Vector2(315,y+17),Vector2(315+112.0*task[2]/task[3],y+17),MINT if done else GOLD,6)
		y += 50
