extends Control

const Loc = preload("res://locales.gd")

const Palette = preload("res://ui_skin.gd")
var game
var discovery = preload("res://discovery_card.gd").new()
var feed = preload("res://loot_feed.gd").new()
var compact = false
var interaction = ""
var font = ThemeDB.fallback_font
var panel = StyleBoxFlat.new()
var keycap = StyleBoxFlat.new()

var slots = preload("res://quick_slots.gd").new()
var track = box("3b5965",5)
var energy = box("5be1b5",5)
var danger = box("ff8965",5)
var pack = box("ffc575",5)
var key_bg = box("355560",6)

func _ready():
	game = get_parent()
	add_child(slots)
	add_child(feed)
	add_child(discovery)
	keycap.bg_color = Color("ffce69")
	keycap.set_corner_radius_all(6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.bg_color = Color(Palette.PANEL,0.94)
	panel.shadow_color = Color("090c0e85")
	panel.shadow_size = 3
	panel.shadow_offset = Vector2(0,3)
	panel.set_corner_radius_all(Palette.RADIUS)
	panel.set_border_width_all(1)
	panel.border_color = Color(Palette.LINE)

func caption(x,y,value,color="ffffff",px=19):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(color))

func box(color,radius):
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(color)
	bg.set_corner_radius_all(radius)
	return bg

func fit_caption(x,y,width,value,tint,px):
	while px>12 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px -= 1
	caption(x,y,value,tint,px)

func right_label(edge,y,value,tint,px=18):
	caption(edge-font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,y,value,tint,px)

func money(amount):
	var digits = str(amount)
	for i in range(digits.length()-3,0,-3): digits = digits.insert(i,",")
	return digits+"원" if Loc.language=="ko" else "₩"+digits

func focus_ground():
	return game.camera.rotation.x < -1.20 and not game.lodge.inside and game.building.selecting<0 and not game.blasting.armed

func gauge(x,label,value,fraction,fill,warning):
	draw_style_box(panel,Rect2(x,20,283,62 if compact or (focus_ground() and game.stamina>20) else 96))
	var tint = Palette.ALERT if warning else fill.bg_color
	var edge = x+264
	var span = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
	fit_caption(x+46,51,edge-span-x-54,label,tint,19)
	right_label(edge,52,value,"fff6ef" if warning else "f5fffc",23)
	draw_style_box(track,Rect2(x+19,63,245,6))
	if fraction>0:
		draw_style_box(danger if warning else fill,Rect2(x+19,63,clampf(245*fraction,5,245),6))

func draw_stats():
	var full = game.bag.size()>=game.capacity
	var low = game.stamina<=20
	gauge(22,Loc.t("체력"),"%d / %d"%[game.stamina,game.maximum],float(game.stamina)/game.maximum,energy,low)
	gauge(974,Loc.t("가방 가득 참" if full else "가방"),"%d / %d"%[game.bag.size(),game.capacity],float(game.bag.size())/maxi(game.capacity,1),pack,full)
	draw_colored_polygon(PackedVector2Array([Vector2(41,43),Vector2(53,29),Vector2(50,40),Vector2(58,40),Vector2(45,56),Vector2(48,44)]),danger.bg_color if low else energy.bg_color)
	draw_arc(Vector2(1003,37),5,PI,TAU,12,danger.bg_color if full else pack.bg_color,2,true)
	draw_style_box(danger if full else pack,Rect2(993,36,20,17))
	draw_line(Vector2(996,44),Vector2(1010,44),Color("8d5c36"),2)
	draw_line(Vector2(1003,42),Vector2(1003,47),Color("694733"),3)
	var depth = clampf(0.5-game.player.position.y,0,game.terrain.LIMIT)
	if compact or (focus_ground() and not low):
		if not compact and slots.visible: draw_equipment()
		if not game.lodge.inside and game.player.position.y<0:
			draw_style_box(panel,Rect2(22,88,108,34))
			right_label(113,111,"%.1f m"%depth,"bde8ec",17)
		return
	var location = Loc.t("내 집") if game.lodge.inside else (Loc.t("지상") if depth<0.1 else "↓  %.1f m"%depth)
	if low and game.bread>0:
		key_label(game.keys.key(KEY_B),40,84,38,true)
		fit_caption(86,104,116,Loc.t("빵 %d")%game.bread,Palette.GOLD,17)
		fit_caption(209,104,77,location,"d3eaef",17)
	else:
		caption(41,104,location,"d3eaef",18)
		var minutes = int(game.day_time*1440)%1440
		right_label(286,104,"%02d:%02d" % [minutes/60,minutes%60],"d3eaef",18)
		var clock = Vector2(221,97)
		draw_arc(clock,8,0,TAU,24,Color("a4cad3"),1.8,true)
		draw_line(clock,clock+Vector2.UP*5,Color("a4cad3"),1.6,true)
		draw_line(clock,clock+Vector2(4,1),Color("a4cad3"),1.6,true)
	var weight = game.haul.ore_weight()
	var coin = Vector2(1003,97)
	draw_circle(coin,9,Color("dc8e36"))
	draw_circle(coin,7,Color(Palette.GOLD))
	draw_line(coin+Vector2.UP*4,coin+Vector2.DOWN*4,Color("b97c31"),2)
	fit_caption(1021,104,128,money(game.cash),Palette.GOLD,18)
	right_label(1238,104,"%.1f kg"%weight,Palette.GOLD if weight>=18 else "d3eaef",17)
	if slots.visible and not game.lodge.inside:
		draw_equipment()

func draw_equipment():
	if game.notice.visible and not game.notice.text.is_empty():
		var px = game.notice.get_theme_font_size("font_size")
		if font.get_string_size(game.notice.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>600: return
	var name_tag = game.engraving.title(game.equipped)
	if game.tool.rank>0: name_tag += " +%d" % game.tool.rank
	var condition = game.forge.service.durability(game.equipped)
	var status = Loc.t("내구도 %d%%")%condition
	var width = font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	draw_style_box(panel,Rect2(22,580,281,46))
	fit_caption(35,606,246-width,name_tag,"f6fffa",17)
	right_label(290,606,status,Palette.ALERT if condition<=20 else Palette.MINT,15)
	draw_style_box(track,Rect2(35,614,255,4))
	if condition>0:
		draw_style_box(danger if condition<=20 else energy,Rect2(35,614,maxf(4,2.55*condition),4))

func key_label(value,x,y,width,active):
	draw_style_box(keycap if active else key_bg,Rect2(x,y,width,25))
	var px = 16
	while px>9 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width-2: px -= 1
	draw_string(font,Vector2(x,y+18),value,HORIZONTAL_ALIGNMENT_CENTER,width,px,Color("162f39" if active else "ecfcff"))

func shortcuts():
	if game.lodge.inside: return [["E",Loc.t("집 관리와 제작")],["G",Loc.t("전시 교체")],["N",Loc.t("주민")],["R",Loc.t("마당으로")]]
	if compact or game.pickup_target!=null: return []
	if game.player.position.y>=0:
		return [[Loc.t("좌클릭"),Loc.t("채굴")],["Tab",Loc.t("가방")],["M",Loc.t("지도")],["F1",Loc.t("빠른 메뉴")]]
	var scan = game.lodge.made.has(0) or game.lodge.made.has(1)
	var full = game.bag.size()>=game.capacity
	var pairs = [["Tab",Loc.t("가방 정리" if full else "가방")],["M",Loc.t("지도")],["G",Loc.t("건설")]]
	if scan: pairs.push_front(["T",Loc.t("탐지기")])
	elif not full: pairs.push_front(["F",Loc.t("줍기")])
	var stones = game.travel.stones+game.travel.swift
	if stones>0: pairs.append(["R",Loc.t("귀환석 %d")%stones])
	elif game.travel.stock>0: pairs.append(["Z",Loc.t("사다리 %d")%game.travel.stock])
	else: pairs.append(["V",Loc.t("탐험 준비")])
	return pairs

func draw_hints():
	if game.notice.visible and not game.notice.text.is_empty():
		var size_px = game.notice.get_theme_font_size("font_size")
		var span = font.get_string_size(game.notice.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x+42
		draw_style_box(panel,Rect2(640-span/2,581,span,44))
	if not game.hint.visible: return
	if game.blasting.armed:
		var blast = game.blasting
		draw_style_box(panel,Rect2(350,640,580,54))
		key_label(game.keys.key(KEY_X),368,654,32,true)
		caption(412,674,Loc.t("폭약 %d개   ·   반경 3.2m") % blast.stock,"ffcf76",18)
		caption(612,674,game.keys.text(Loc.t("좌클릭 발파   /   X 취소")) if blast.ready_to_fire else blast.status,"fff2d8",18)
		return
	if not interaction.is_empty():
		var key_size = maxf(32,font.get_string_size(game.keys.key(KEY_E),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+12)
		var width = font.get_string_size(interaction,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+48+key_size
		var left = roundf(640-width/2)
		draw_style_box(panel,Rect2(left,645,width,46))
		key_label(game.keys.key(KEY_E),left+14,655,key_size,true)
		caption(left+25+key_size,674,interaction,"fff1c8",19)
		return
	if not game.hint.text.is_empty():
		var width = font.get_string_size(game.hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
		draw_style_box(panel,Rect2(640-width/2,645,width,44))
		return
	if focus_ground() and game.bag.size()<game.capacity and game.stamina>20:
		if game.guide.learning() and game.guide.starting_aim(): return
		if game.swing>0 or game.tool.drilling or game.tool.windup>0: return
	var pairs = shortcuts()
	if pairs.is_empty(): return
	var width = 16
	for pair in pairs:
		pair[0] = game.keys.text(pair[0])
		var key_width = maxi(27,ceili(font.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+14)
		var cell_width = key_width+30+ceili(font.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)
		pair.append(key_width)
		pair.append(cell_width)
		width += cell_width
	var margin = slots.position.x+slots.size.x+12 if slots.visible else 0.0
	var limit = (1090 if game.blasting.stock>0 else 1260)-margin
	while width>limit and pairs.size()>1:
		var dropped = pairs.pop_at(1 if pairs.size()>2 else 0)
		width -= dropped[3]
	var x = clampf(roundf(640-width*0.5),margin,margin+limit-width)
	draw_style_box(panel,Rect2(x,645,width,46))
	x += 18
	for pair in pairs:
		key_label(pair[0],x,655,pair[2],false)
		caption(x+pair[2]+7,674,pair[1],"e4f1f0",17)
		x += pair[3]

func _draw():
	feed.position.y = 99 if compact else (182 if game.workshop.freight else 131)
	if game.rail.driver.line:
		game.rail.driver.draw(self)
		return
	draw_hints()
	draw_stats()
	game.building.draw_water(self)
	if game.graphics.show_fps:
		draw_style_box(panel,Rect2(1147,598,110,32))
		var fps = Engine.get_frames_per_second()
		draw_string(font,Vector2(1147,620),"%d FPS"%fps,HORIZONTAL_ALIGNMENT_CENTER,110,16,Color(Palette.ALERT if fps<30 else Palette.MINT))
	var roof = game.trail.roof
	if roof.remaining>0:
		var danger = roof.exposed(game)
		var label = Loc.t("천장 붕괴 · 2.5m 대피 또는 [%s] 지지대")%game.keys.key(KEY_G) if danger else Loc.t("천장 붕괴 · 안전 거리 확보")
		if game.building.selecting==6 and game.building.ready_to_place:
			var covered = roof.protects(game.terrain,game.building.preview.position,roof.anchor)
			label = Loc.t("이곳에 설치하면 붕괴를 막을 수 있어요" if covered else "위험한 천장 아래로 지지대를 옮기세요")
			danger = not covered
		draw_style_box(panel,Rect2(374,169,532,52))
		fit_caption(390,199,432,label,"ffb286" if danger else "82f1c6",18)
		right_label(889,199,Loc.t("%.1f초")%roof.remaining,"fff3ce")
		draw_line(Vector2(391,211),Vector2(391+497*roof.remaining/roof.DELAY,211),Color("ff9469" if danger else "82f1c6"),3)
	elif game.trail.warning>0:
		var danger_zone = game.trail.exposed()
		draw_style_box(panel,Rect2(470,169,340,47))
		var prompt = Loc.t("낙석 경고   ·   1.6m 벗어나세요") if danger_zone else Loc.t("안전 거리 확보")
		caption(488,199,prompt,"ffad84" if danger_zone else "82f1c6",18)
		right_label(792,199,Loc.t("%.1f초") % game.trail.warning,"fff3ce")
	elif game.risk.active>=0:
		draw_style_box(panel,Rect2(396,169,488,47))
		caption(414,199,game.risk.status(),"ffda99",18)
	var e = game.engraving
	if e.remaining>0:
		var span = font.get_string_size(e.banner,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
		draw_style_box(panel,Rect2(640-span/2,247,span,43))
		caption(662-span/2,275,e.banner,"9af3d8",18)
	if e.tiers[game.equipped]>0 and not compact and not game.lodge.inside:
		var top = 211 if game.player.position.y<0 and game.expedition.room()<0 else 131
		draw_style_box(panel,Rect2(22,top,284,42))
		caption(41,top+28,"%s  ·  %s" % [game.Catalog.LABELS[e.tiers[game.equipped]],e.NAMES[e.options[game.equipped]]],game.Catalog.TINTS[e.tiers[game.equipped]],17)
		right_label(286,top+28,Loc.t("각인석 %d") % e.stones,"cfebe5",16)
	var goal = game.keys.text(game.guide.goal())
	if game.guide.enabled and game.career.remaining>0 and not game.guide.learning():
		goal = game.keys.text(game.career.toast)
	discovery.position.y = 330 if game.guide.learning() and game.guide.destination()>=0 else (264 if not compact and e.tiers[game.equipped]>0 else 214)
	if game.guide.learning() and not compact:
		draw_lesson(goal)
	elif not goal.is_empty():
		var w = minf(640,font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+56)
		draw_style_box(panel,Rect2(640-w/2,24,w,46))
		draw_circle(Vector2(658-w/2,47),5,Color("ffc75b"))
		fit_caption(674-w/2,54,w-54,goal,"fff3ce",18)
	if not compact and not game.lodge.inside and game.player.position.y<0 and game.expedition.room()<0:
		depth_meter()
	if game.workshop.freight and not compact:
		var w = game.workshop
		draw_style_box(panel,Rect2(975,130,282,43))
		fit_caption(994,158,136,Loc.t("창고   %d / %d") % [w.cargo.size(),w.CAPACITY[w.freight]],"ffce69" if w.cargo.size()==w.CAPACITY[w.freight] else "cdeae2",17)
		caption(1135,158,game.keys.key(KEY_U)+"  "+(Loc.t("자동") if w.automatic else Loc.t("수동")),"ffce69",17)
	if game.workshop.banner_left>0 and not (game.guide.learning() and not compact):
		var w = game.workshop
		var accent = Color(w.TINT[w.banner])
		var center = Vector2(476,107)
		draw_style_box(panel,Rect2(448,82,384,50))
		for sign_x in [-1,1]:
			var side = center+Vector2(sign_x*11,0)
			draw_colored_polygon(PackedVector2Array([center+Vector2.UP*15,side,center+Vector2.DOWN*15]),accent if sign_x==1 else accent.lightened(0.55))
		caption(499,114,Loc.t("희귀 광맥 발견"),w.TINT[w.banner],19)
		draw_line(Vector2(628,96),Vector2(628,118),Color("ffffff55"),1)
		caption(645,114,w.SEAMS[w.banner],"fff4d6",20)
	if game.blasting.armed:
		var tint = Color("ffcb69" if game.blasting.ready_to_fire else "ffa78c")
		draw_arc(Vector2(640,360),18,0,TAU,32,Color("16232c"),5,true)
		draw_arc(Vector2(640,360),18,0,TAU,32,tint,2,true)
		draw_circle(Vector2(640,360),3,tint)
	else:
		draw_reticle()
		game.haul.draw_hud(self)
		game.rail.draw_hud(self)
		if game.blasting.stock>0 and not compact and not game.lodge.inside:
			draw_style_box(panel,Rect2(1100,645,157,46))
			key_label(game.keys.key(KEY_X),1112,655,32,true)
			caption(1155,674,Loc.t("폭약 %d개") % game.blasting.stock,"ffdb95",17)
	if game.recall>0:
		var progress = clampf(game.recall/game.travel.duration(),0,1)
		draw_arc(Vector2(640,360),30,0,TAU,64,Color("102b36cc"),7,true)
		draw_arc(Vector2(640,360),30,-PI/2,TAU*progress-PI/2,64,Color("74ffdb"),5,true)
	if game.lodge.scan_left>0:
		var target = game.lodge.marker
		var screen = game.camera.unproject_position(target)
		var center = Vector2(640,360)
		var local = game.camera.to_local(target)
		if local.z>=-0.01:
			screen = center+Vector2(local.x,-local.y).normalized()*780
			if screen==center: screen.y = 595
		screen = screen.clamp(Vector2(85,170),Vector2(1195,510 if not game.notice.text.is_empty() else 561))
		if screen.x<385 and not compact: screen.y = maxf(screen.y,224)
		if screen.x>895 and not feed.entries.is_empty():
			screen.y = maxf(screen.y,feed.position.y+64*feed.entries.size()+14)
		if discovery.visible and screen.x<385 and abs(screen.y+40-discovery.position.y-44)<76: screen.y = discovery.position.y+110
		if game.lodge.radar=="광맥" and screen.distance_to(center)<68:
			screen.y = center.y-84
		if game.pickup_target!=null and Rect2(405,330,470,220).has_point(screen): return
		draw_arc(screen,16,0,TAU,24,Color("ffcf4d"),3,true)
		draw_circle(screen,5,Color("fff5b7"))
		draw_style_box(panel,Rect2(screen.x-72,screen.y+22,144,38))
		caption(screen.x-53,screen.y+48,"%s  %.1fm" % [Loc.t(game.lodge.radar),target.distance_to(game.player.position)],"ffdf7d",17)

func draw_lesson(goal):
	var step = game.guide.route_step()
	var stages = [Loc.t("채굴"),Loc.t("줍기"),Loc.t("귀환"),Loc.t("첫 판매"),Loc.t("첫 장비")]
	draw_style_box(panel,Rect2(356,20,568,124))
	for i in stages.size():
		var x = 376+i*109
		var tint = Color("ffce69" if i==step else ("6ae4ba" if i<step else "9ebcc2"))
		draw_circle(Vector2(x+9,45),10,tint)
		if i<step:
			draw_polyline(PackedVector2Array([Vector2(x+4,45),Vector2(x+8,49),Vector2(x+14,41)]),Color("12313a"),2,true)
		else:
			draw_string(font,Vector2(x-1,50),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,20,14,Color("12313a"))
		fit_caption(x+24,51,70,stages[i],tint,16)
		if i<4: draw_line(Vector2(x+95,45),Vector2(x+103,45),Color("52777b"),2)
	var px = 19
	while px>12 and font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>532: px -= 1
	draw_string(font,Vector2(374,84),goal,HORIZONTAL_ALIGNMENT_CENTER,532,px,Color("fff6db"))
	var cost = game.guide.steel_price()
	var funds = game.cash+game.net_sale()
	var tint = Color("6ae4ba" if funds>=cost else "ffce69")
	var label = Loc.t("강철 곡괭이   ·   판매 후 %s / %s") % [money(funds),money(cost)]
	if step==4: label = Loc.t("강철 곡괭이 · 소지금 %s / %s") % [money(game.cash),money(cost)]
	fit_caption(378,116,278,label,tint,16)
	var note = game.keys.text(game.guide.route_note(step))
	if not note.is_empty():
		var size_px = 16
		while size_px>12 and font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>240: size_px -= 1
		right_label(902,116,note,"96e9e1",size_px)
	draw_style_box(track,Rect2(378,127,524,6))
	if funds>0:
		draw_style_box(energy,Rect2(378,127,524*minf(1.0,float(funds)/cost),6))
	if step==0 and game.guide.starting_aim() and not game.blasting.armed and game.building.selecting<0:
		draw_first_aim()
	var shop = game.guide.destination()
	if shop<0 or game.nearby()==shop: return
	var target = game.shops[shop]+Vector3(0,2,2.6)
	var local = game.camera.to_local(target)
	var pos = game.camera.unproject_position(target) if local.z< -0.01 else Vector2(1200 if local.x>=0 else 80,250)
	var direction = -1 if pos.x<90 else (1 if pos.x>1190 else 0)
	pos = pos.clamp(Vector2(90,195),Vector2(1190,560))
	if pos.x<385 and discovery.visible: pos.y = minf(pos.y,277)
	if pos.x>895 and not feed.entries.is_empty(): pos.y = maxf(pos.y,feed.position.y+64*feed.entries.size()+23)
	if abs(pos.x-640)<205 and (game.pickup_target!=null or abs(pos.y-360)<65): pos.y = 248
	draw_style_box(panel,Rect2(pos.x-74,pos.y-19,148,38))
	draw_string(font,Vector2(pos.x-70,pos.y+6),"%s   %.1fm" % [game.SHOPS[shop],game.player.position.distance_to(target)],HORIZONTAL_ALIGNMENT_CENTER,140,17,Color("ffdd87"))
	var tip = pos+Vector2(74*direction,0) if direction else pos+Vector2.DOWN*19
	var out = Vector2.RIGHT*direction if direction else Vector2.DOWN
	draw_colored_polygon(PackedVector2Array([tip+out.orthogonal()*8,tip-out.orthogonal()*8,tip+out*9]),Color("ffcf68"))

func draw_first_aim():
	# The first guaranteed ore is directly below the spawn point.
	var ready = game.camera.rotation.x < -1.26
	var label = game.keys.key(game.keys.DIG)+"  "+Loc.t("채굴") if ready else Loc.t("마우스로 발밑 보기")
	var width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+32
	var color = Color("83edcf" if ready else "ffda81")
	draw_style_box(panel,Rect2(640-width/2,407,width,36))
	draw_string(font,Vector2(640-width/2,431),label,HORIZONTAL_ALIGNMENT_CENTER,width,17,color)
	if ready:
		draw_arc(Vector2(640,360),16,0,TAU,32,color,2,true)
	else:
		for y in [378,387]:
			var points = PackedVector2Array([Vector2(631,y),Vector2(640,y+6),Vector2(649,y)])
			draw_polyline(points,Color("132d35"),6,true)
			draw_polyline(points,color,3,true)

func draw_reticle():
	var center = Vector2(640,360)
	var active = game.deposits.loose.has(game.pickup_target)
	var gold = Color("ffce69")
	var ink = Color("102330")
	var impact = 0.0 if game.tool.reduced else game.guide.impact/0.13
	var precision = game.strike.precise
	if precision.cell!=null:
		var width = 20*precision.total
		for i in precision.total:
			var at = center+Vector2(-width*0.5+20*i,-53)
			draw_style_box(panel,Rect2(at-Vector2(1,1),Vector2(19,7)))
			var amount = clampf(game.strike.elapsed/precision.interval-i,0,1)
			draw_rect(Rect2(at,Vector2(17*amount,5)),gold if i<precision.taps else Color("86e9db"))
		var label = game.strike.prompt
		var length = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		draw_style_box(panel,Rect2(625-length/2,265,length+30,32))
		caption(640-length/2,287,label,"ffdd91",17)
		draw_circle(center,4,ink,true,-1,true)
		draw_circle(center,2.5,gold,true,-1,true)
		return
	if game.strike.progress>0 and not active and not compact:
		var start = center+Vector2(-21,26)
		draw_line(start,start+Vector2(42,0),ink,5,true)
		draw_line(start,start+Vector2(42*game.strike.progress,0),gold,3,true)
	if game.strike.duration>0 and not game.tool.reduced and not game.blasting.armed and not compact:
		var phase = game.strike.elapsed/game.strike.duration if game.tool.drilling else game.tool.windup
		draw_arc(center,15,-PI/2,TAU*phase-PI/2,40,Color("80e9da" if game.tool.drilling else "ffd08d"),2,true)
	if game.cooldown>0 and not game.tool.drilling and not game.tool.reduced and game.guide.strike_interval>0 and not game.blasting.armed and not compact and game.recall<=0:
		var sweep = clampf(game.cooldown/game.guide.strike_interval,0,1)
		var hue = Color("ffb17b" if game.stamina<=0 else "9ae7d2")
		draw_arc(center,15,-PI/2,TAU*sweep-PI/2,40,ink,4,true)
		draw_arc(center,15,-PI/2,TAU*sweep-PI/2,40,hue,2,true)
	draw_circle(center,4+impact*2,ink,true,-1,true)
	draw_circle(center,2.4+impact*2,gold if active else Color.WHITE.lerp(gold,impact),true,-1,true)
	if impact>0 and (game.equipped!=0 or game.guide.hit_ore):
		var tint = gold if game.guide.hit_ore else Color.WHITE
		if game.guide.hit_ore and game.guide.hit_tier>0: tint = Color(game.Catalog.TINTS[game.guide.hit_tier])
		tint.a = impact
		var rays = 8 if game.guide.hit_ore else 4
		for i in rays:
			var ray = Vector2.RIGHT.rotated(PI/4+i*TAU/rays)
			var start = center+ray*(18+12*(1-impact))
			draw_line(start,start+ray*(9 if game.guide.hit_ore else 5),tint,2,true)
	if not active:
		var text = game.strike.prompt
		if text!="" and game.building.selecting<0 and game.recall<=0 and not game.lodge.inside and interaction.is_empty():
			var width = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+38
			draw_style_box(panel,Rect2(640-width/2,398,width,38))
			caption(659-width/2,424,text,"ffdd91",18)
		return
	draw_arc(center,10,0,TAU,32,ink,4,true)
	draw_arc(center,10,0,TAU,32,gold,2,true)
	var kind = game.deposits.loose[game.pickup_target].kind
	var q = game.deposits.loose[game.pickup_target].grade
	var item = game.LOOT[kind]
	if kind in game.quality.MINERALS: item = game.quality.label(q)+" "+item+"   "+money(game.quality.market(kind,game.quality.assessed(kind,q,game.deposits.loose[game.pickup_target].appraisal(game.deposits.world_seed))))
	var grams = roundi(1000*game.deposits.loose[game.pickup_target].mass) if game.assay.FEED.has(kind) else 0
	if grams>0: item += "   %d g"%grams
	var tier = game.Catalog.TIERS[kind]
	var key = game.keys.key(KEY_F)
	var distance = game.camera.global_position.distance_to(game.deposits.loose[game.pickup_target].position)
	var verb = Loc.t("가방에 넣기")
	if not game.pickup_in_reach:
		key = ""
		verb = "%.1f m  ·  " % distance + Loc.t("조금 더 가까이")
	elif game.bag.size()>=game.capacity:
		key = game.keys.key(KEY_TAB)
		verb = Loc.t("가방 정리")
	if game.pickup_in_reach and game.inspection.available(kind):
		verb += "    ·    "+game.keys.key(game.keys.CANCEL)+"  "+Loc.t("원석 살펴보기")
	var name_width = font.get_string_size(item,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	var verb_width = font.get_string_size(verb,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var cap_width = 0 if key.is_empty() else maxf(32,font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+12)
	var width = name_width+verb_width+cap_width+84
	var left = roundf(640-width/2)
	var top = 360+roundf(clampf(150.0/maxf(distance,0.1),66,154))
	draw_style_box(panel,Rect2(left,top,width,46))
	var gem = Vector2(left+20,top+23)
	var hue = Color(game.Catalog.COLORS[kind])
	draw_colored_polygon(PackedVector2Array([gem+Vector2.UP*10,gem+Vector2.RIGHT*7,gem+Vector2.DOWN*10,gem+Vector2.LEFT*7]),hue)
	draw_line(gem+Vector2.UP*6,gem+Vector2.LEFT*3,hue.lightened(0.65),2,true)
	caption(left+36,top+30,item,game.quality.COLORS[q] if q else game.Catalog.TINTS[tier])
	var x = left+name_width+51
	draw_line(Vector2(x,top+12),Vector2(x,top+34),Color("ffffff55"),1)
	x += 13
	if cap_width>0:
		key_label(key,x,top+10,cap_width,true)
	caption(x+cap_width+7,top+30,verb,"ffcf76" if game.bag.size()>=game.capacity else "ffffff",18)

func depth_meter():
	var depth = snappedf(clampf(0.5-game.player.position.y,0,game.terrain.LIMIT),0.1)
	var last = 0
	var next = game.terrain.LIMIT
	for mark in [8,26,42,72,126,184,200,226,276,300,336,402,472,500]:
		if depth<mark:
			next = mark
			break
		last = mark
	var fraction = 1.0 if last==next else (depth-last)/(next-last)
	draw_style_box(panel,Rect2(22,131,284,69))
	var label = Loc.t("다음 지점   %dm") % next
	if depth>=game.terrain.LIMIT: label = Loc.t("최심부 도착")
	caption(41,160,label,"ffda88",17)
	draw_string(font,Vector2(170,160),Loc.t("최고 %.1fm") % game.progress.record,HORIZONTAL_ALIGNMENT_RIGHT,116,15,Color("b4dfe8"))
	draw_line(Vector2(44,180),Vector2(284,180),Color("375a60"),5)
	draw_line(Vector2(44,180),Vector2(44+240*fraction,180),Color("ffcb60"),5)
	draw_circle(Vector2(44+240*fraction,180),5,Color("ffdf8d"))
