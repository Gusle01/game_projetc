extends Control

const Loc = preload("res://locales.gd")

const GOLD = Color("ffda82")
const MINT = Color("76efd1")
const PAPER = Color("e4f4fa")
const MUTED = Color("91b6c3")
const STEP = [5,10,18,30]
const PLAN = Vector2(536,52)
const CELL = 24
var game
var depth = 1
var zoom = 2
var visited = {}
var markers = {}
var rooms = {}
var hidden_cells = {}
var features = []
var slices = {}
var last_cell = Vector3i.MAX
var top_depth = 0
var hover = Vector3i.MAX

func _ready():
	custom_minimum_size = Vector2(916,388)
	mouse_exited.connect(clear_hover)

func clear_hover():
	hover = Vector3i.MAX
	queue_redraw()

func state():
	return {"visited":visited,"markers":markers,"zoom":zoom}

func restore(data):
	visited = data.get("visited",{})
	markers = data.get("markers",{})
	zoom = data.get("zoom",2)

# Generated voids share the terrain dictionary with tunnels. Index them once
# so old dig sites are visible without disclosing untouched rooms.
func register_room(id,p,label,tint,cells,known):
	rooms[id] = [p,label,tint]
	if known: visited[id] = true
	for cell in cells: hidden_cells[cell] = id

func space(p,small=false):
	var cells = []
	var r = 1 if small else 2
	for x in range(-r,r+1):
		for z in range(-r,r+1):
			for y in range(-1 if small else 0,2 if small else 4):
				cells.append(p+Vector3i(x,y,z))
	return cells

func setup(g):
	game = g
	for i in g.expedition.floors.size():
		register_room("cave%d"%i,Vector3i(g.expedition.chests[i].get_parent().position),g.expedition.NAMES[i],MINT,g.expedition.floors[i],g.expedition.visited.has(i))
	for i in g.hollows.rooms:
		var h = g.hollows
		register_room("hollow%d"%i,h.rooms[i][0],Loc.t(h.NAMES[i]),Color(h.TINT[i]),h.cells[i],h.visited.has(i))
	for i in g.trail.rooms:
		var p = g.trail.rooms[i][0]
		register_room("vault%d"%i,p,Loc.t("숨은 보물방"),GOLD,space(p),g.trail.opened.has(i))
	for i in g.risk.rooms:
		var p = g.risk.rooms[i]
		register_room("risk%d"%i,p,g.risk.NAMES[i],Color("ff9277"),space(p),g.risk.paid.has(i))
	for i in g.sites.sites:
		var p = g.sites.sites[i]
		register_room("site%d"%i,p,g.sites.NAMES[i],GOLD,space(p),g.sites.done.has(g.sites.DOOR if i==g.sites.CABIN else i))
	for entry in g.workshop.centers:
		register_room("seam%d"%entry[1],entry[0],Loc.t("희귀 광맥"),GOLD,space(entry[0],true),g.workshop.found.has(entry[1]))
	survey()

func survey():
	if game.lodge.inside: return
	var cell = Vector3i((game.player.position+Vector3.UP*0.55).round())
	if cell==last_cell: return
	last_cell = cell
	if hidden_cells.has(cell): visited[hidden_cells[cell]] = true

func player_depth():
	return 0 if game.lodge.inside else clampi(roundi(0.5-game.player.position.y),0,500)

func floor_cell(p):
	return Vector3i(roundi(p.x),1-clampi(roundi(0.5-p.y),1,500),roundi(p.z))

func open():
	survey()
	depth = maxi(player_depth(),1)
	game.menu.show_page(game.menu.MAP)

func scan():
	for id in game.workshop.found: visited["seam%d"%id] = true
	slices.clear()
	features.clear()
	for p in game.terrain.holes:
		if hidden_cells.has(p) and not visited.has(hidden_cells[p]): continue
		var d = clampi(1-p.y,1,500)
		if not slices.has(d): slices[d] = {}
		slices[d][Vector2i(p.x,p.z)] = true
	for id in visited:
		if rooms.has(id): features.append(rooms[id])
	for i in game.travel.stations:
		features.append([floor_cell(game.travel.stations[i]),Loc.t("승강기"),Color("7acbff")])
	for p in game.building.placed:
		var item = game.building.placed[p]
		features.append([floor_cell(p),item.note if item.kind==4 else game.building.NAMES[item.kind],Color("d2acff")])
	for p in markers: features.append([p,Loc.t("내 표식"),Color("ff8fb8")])
	features.sort_custom(func(a,b): return a[0].y>b[0].y)

func panel(m):
	scan()
	m.title.text = Loc.t("지하 탐험 지도")
	m.balance.text = Loc.t("현재 %dm     ·     최고 %.1fm     ·     발견한 장소 %d곳     ·     표식 %d개") % [player_depth(),game.progress.record,visited.size(),markers.size()]
	m.info.text = Loc.t("단면도 클릭 또는 휠로 깊이 이동    ·    평면도에서 탐험한 칸을 클릭해 표식 추가 / 삭제")
	var bar = HBoxContainer.new()
	m.options.add_child(bar)
	for pair in [[Loc.t("− 축소"),-2],[Loc.t("＋ 확대"),2],["↑ 1m",-1],["↓ 1m",1],[Loc.t("현재 위치"),0],[Loc.t("다음 표식"),3]]:
		var b = m.choice(pair[0],navigate.bind(pair[1]),bar)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if pair[1]==3: b.disabled = markers.is_empty()
	queue_redraw()

func navigate(n):
	match n:
		0: depth = maxi(1,player_depth())
		-1,1: depth = clampi(depth+n,1,500)
		-2,2: zoom = clampi(zoom+signi(n),0,STEP.size()-1)
		3:
			var levels = []
			for p in markers: levels.append(1-p.y)
			levels.sort()
			if not levels.is_empty():
				var next = levels.bsearch(depth,false)
				depth = levels[next%levels.size()]
	clear_hover()

func mark(p):
	if not slices.get(1-p.y,{}).has(Vector2i(p.x,p.z)): return
	if markers.has(p): markers.erase(p)
	else: markers[p] = true
	game.SaveData.write(game)
	game.menu.refresh()

func _gui_input(e):
	if e is InputEventMouseMotion:
		var cell = Vector2i(((e.position-PLAN)/CELL).floor())-Vector2i(6,6)
		hover = Vector3i(cell.x,1-depth,cell.y)
		queue_redraw()
	if not e is InputEventMouseButton or not e.pressed: return
	if e.button_index==MOUSE_BUTTON_WHEEL_UP: navigate(-1)
	elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN: navigate(1)
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if Rect2(PLAN,Vector2.ONE*13*CELL).has_point(e.position):
			var cell = Vector2i(((e.position-PLAN)/CELL).floor())-Vector2i(6,6)
			mark(Vector3i(cell.x,1-depth,cell.y))
		elif e.position.x<487 and e.position.y>=47:
			depth = clampi(top_depth+floori((e.position.y-48)/STEP[zoom]),1,500)
			queue_redraw()
	accept_event()

func words(x,y,s,tint=PAPER,px=16):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func dot(pos,tint,r=5):
	draw_circle(pos,r+2,Color("0a222f"))
	draw_circle(pos,r,tint)

func plan_pos(p):
	return PLAN+Vector2(p.x+6.5,p.z+6.5)*CELL

func _draw():
	if not visible or not game: return
	var scale_y = STEP[zoom]
	var count = floori(320.0/scale_y)
	top_depth = clampi(depth-count/2,1,501-count)
	var dark = Color("0a202e")
	draw_rect(Rect2(0,0,482,387),dark)
	draw_rect(Rect2(490,0,426,387),dark)
	words(16,29,Loc.t("동서 단면도"),GOLD,19)
	words(156,28,Loc.t("사다리"),GOLD)
	words(232,28,Loc.t("승강기"),Color("7acbff"))
	words(316,28,Loc.t("시설"),Color("d2acff"))
	words(393,28,Loc.t("표식"),Color("ff8fb8"))
	words(514,29,Loc.t("평면도   %dm")%depth,GOLD,19)
	words(796,29,Loc.t("↑  북쪽"),MUTED)
	var row_end = 31
	for j in count:
		var d = top_depth+j
		var y = 48+j*scale_y
		if d==depth: draw_rect(Rect2(6,y,470,scale_y),Color("30545c"))
		if d%(5 if scale_y<=10 else 2)==0:
			draw_line(Vector2(57,y),Vector2(470,y),Color("24404c"))
			if absi(d-depth)*scale_y>15: words(12,y+5,"%dm"%d,MUTED,14)
		for c in slices.get(d,{}):
			draw_rect(Rect2(68+(c.x+6)*16,y,16,scale_y),Color("397d83" if d!=depth else "64b9ae"))
		for entry in game.travel.ladders:
			var p = floor_cell(entry[0])
			if d>1-p.y or d<1-p.y-ceili(entry[2]): continue
			var x = 76+p.x*16+96
			draw_rect(Rect2(x-3,y,6,scale_y),GOLD)
			draw_line(Vector2(x-6,y+2),Vector2(x+6,y+2),GOLD,2)
		if d==depth: words(10,y+scale_y/2+5,"%dm"%d,GOLD,15)
	for x in range(-6,7):
		for z in range(-6,7):
			var p = Vector3i(x,1-depth,z)
			var known = slices.get(depth,{}).has(Vector2i(x,z))
			var color = Color("447e83") if known else Color("152f3e")
			if known and p==hover: color = Color("87cfbd")
			draw_rect(Rect2(plan_pos(p)-Vector2.ONE*11,Vector2.ONE*22),color)
	for entry in game.travel.ladders:
		var p = floor_cell(entry[0])
		if depth<=1-p.y and depth>=1-p.y-ceili(entry[2]): dot(plan_pos(p),GOLD)
	for entry in features:
		var p = entry[0]
		var d = 1-p.y
		if d<top_depth or d>=top_depth+count: continue
		var y = 48+(d-top_depth+0.5)*scale_y
		dot(Vector2(172+p.x*16,y),entry[2])
		var line_y = maxf(minf(y,350.0),row_end+21)
		if line_y<376:
			words(290,line_y+5,"%dm  %s"%[d,entry[1].left(18 if Loc.language=="en" else 11)],entry[2],15)
			row_end = line_y
		if d==depth:
			dot(plan_pos(p),entry[2],7)
			if p==hover: words(514,383,entry[1].left(15),entry[2],14)
	var here = floor_cell(game.player.position)
	if player_depth()>0:
		var d = player_depth()
		if d>=top_depth and d<top_depth+count:
			dot(Vector2(172+here.x*16,48+(d-top_depth+0.5)*scale_y),Color.WHITE,6)
		if d==depth:
			var pos = plan_pos(here)
			var dir = Vector2.UP.rotated(-game.player.rotation.y)
			draw_colored_polygon(PackedVector2Array([pos+dir*15,pos-dir*8+dir.orthogonal()*9,pos-dir*4,pos-dir*8-dir.orthogonal()*9]),Color.WHITE)
	if not slices.has(depth): words(620,218,Loc.t("미탐험 구역"),MUTED,20)
