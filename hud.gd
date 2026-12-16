extends Control

var game
var discovery = preload("res://discovery_card.gd").new()
var feed = preload("res://loot_feed.gd").new()
var compact = false
var font = ThemeDB.fallback_font
var panel = StyleBoxFlat.new()
var keycap = StyleBoxFlat.new()

func _ready():
	game = get_parent()
	add_child(feed)
	add_child(discovery)
	keycap.bg_color = Color("ffce69")
	keycap.set_corner_radius_all(6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.bg_color = Color("122e36ed")
	panel.shadow_color = Color("101c2544")
	panel.shadow_size = 3
	panel.shadow_offset = Vector2(0,3)
	panel.set_corner_radius_all(16)
	panel.set_border_width_all(1)
	panel.border_color = Color("ffecbc72")

func caption(x,y,value,color="ffffff",px=19):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(color))

func _draw():
	feed.position.y = 182 if game.workshop.freight and not compact else 131
	if game.hint.visible and not game.hint.text.is_empty():
		var width = font.get_string_size(game.hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
		draw_style_box(panel,Rect2(640-width/2,645,width,44))
	var goal = game.guide.goal()
	discovery.position.y = 330 if game.guide.learning() and game.guide.destination()>=0 else 214
	if game.guide.learning() and not compact:
		draw_lesson(goal)
	elif not goal.is_empty():
		var w = font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+56
		draw_style_box(panel,Rect2(640-w/2,24,w,46))
		draw_circle(Vector2(658-w/2,47),5,Color("ffc75b"))
		caption(674-w/2,54,goal,"fff3ce",18)
	draw_style_box(panel,Rect2(22,20,284,100))
	draw_colored_polygon(PackedVector2Array([Vector2(44,42),Vector2(55,31),Vector2(51,41),Vector2(59,41),Vector2(46,55),Vector2(50,43)]),Color("ffcd5d"))
	caption(67,51,"체력    %d / %d" % [game.stamina,game.maximum])
	caption(229,51,"빵  %d" % game.bread,"ffcf80",17)
	for x in [43,285]:
		draw_circle(Vector2(x,68),5,Color("384d5b"))
	draw_line(Vector2(43,68),Vector2(285,68),Color("384d5b"),10)
	if game.stamina>0:
		var end = 43+242.0*game.stamina/game.maximum
		var fill = Color("65e2b8" if game.stamina>20 else "ff845d")
		draw_line(Vector2(43,68),Vector2(end,68),fill,10)
		for x in [43,end]: draw_circle(Vector2(x,68),5,fill)
	var tool_label = game.TOOLS[game.equipped]
	if game.tool.rank>0: tool_label += " +%d" % game.tool.rank
	caption(42,102,"%s    ·    %.1fm" % [tool_label,0.0 if game.lodge.inside else clampf(0.5-game.player.position.y,0,game.terrain.LIMIT)],"b4dfe8",18)
	draw_style_box(panel,Rect2(975,20,282,100))
	caption(994,50,"가방  %d / %d" % [game.bag.size(),game.capacity])
	draw_circle(Vector2(1130,43),9,Color("eaa431"))
	draw_circle(Vector2(1130,43),6,Color("ffdc71"))
	caption(1144,50,"%d원" % game.cash,"ffcf80")
	var step = 244.0/maxi(game.capacity,1)
	for i in game.capacity:
		var tint = Color(game.deposits.COLORS[game.bag[i]]) if i<game.bag.size() else Color("3c5364")
		draw_rect(Rect2(994+i*step,62,step-3,13),tint)
	caption(994,102,"판매가  %d원" % game.total(),"b4dfe8",17)
	var minutes = int(game.day_time*1440)%1440
	caption(1177,102,"%02d:%02d" % [minutes/60,minutes%60],"fff0ca",17)
	if not compact and not game.lodge.inside and game.player.position.y<0 and game.expedition.room()<0:
		depth_meter()
	if game.workshop.freight and not compact:
		var w = game.workshop
		draw_style_box(panel,Rect2(975,130,282,43))
		caption(994,158,"창고   %d / %d" % [w.cargo.size(),w.CAPACITY[w.freight]],"ffce69" if w.cargo.size()==w.CAPACITY[w.freight] else "cdeae2",17)
		caption(1135,158,"U  "+("자동" if w.automatic else "수동"),"ffce69",17)
	if game.workshop.banner_left>0:
		var w = game.workshop
		var accent = Color(w.TINT[w.banner])
		var center = Vector2(476,107)
		draw_style_box(panel,Rect2(448,82,384,50))
		for sign_x in [-1,1]:
			var side = center+Vector2(sign_x*11,0)
			draw_colored_polygon(PackedVector2Array([center+Vector2.UP*15,side,center+Vector2.DOWN*15]),accent if sign_x==1 else accent.lightened(0.55))
		caption(499,114,"희귀 광맥 발견",w.TINT[w.banner],19)
		draw_line(Vector2(628,96),Vector2(628,118),Color("ffffff55"),1)
		caption(645,114,w.SEAMS[w.banner],"fff4d6",20)
	draw_reticle()
	if game.recall>0:
		var progress = clampf(game.recall/2,0,1)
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
		screen = screen.clamp(Vector2(85,170),Vector2(1195,561))
		if discovery.visible and screen.x<385 and abs(screen.y+40-discovery.position.y-44)<76: screen.y = discovery.position.y+110
		if game.lodge.radar=="광맥" and screen.distance_to(center)<68:
			screen.y = center.y-84
		if game.pickup_target!=null and Rect2(405,330,470,220).has_point(screen): return
		draw_arc(screen,16,0,TAU,24,Color("ffcf4d"),3,true)
		draw_circle(screen,5,Color("fff5b7"))
		draw_style_box(panel,Rect2(screen.x-72,screen.y+22,144,38))
		caption(screen.x-53,screen.y+48,"%s  %.1fm" % [game.lodge.radar,target.distance_to(game.player.position)],"ffdf7d",17)

func draw_lesson(goal):
	var step = game.guide.lesson()
	draw_style_box(panel,Rect2(356,20,568,94))
	for i in 4:
		var x = 381+i*132
		var active = i==step
		var tint = Color("ffce69" if active else ("6ae4ba" if i<step else "9ebcc2"))
		draw_circle(Vector2(x+9,46),10,tint)
		draw_string(font,Vector2(x-1,51),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,20,14,Color("12313a"))
		caption(x+27,52,["채굴","줍기","첫 판매","첫 장비"][i],tint,17)
		if i<3: draw_line(Vector2(x+96,46),Vector2(x+120,46),Color("52777b"),2)
	draw_string(font,Vector2(366,92),goal,HORIZONTAL_ALIGNMENT_CENTER,548,18,Color("fff6db"))
	var shop = game.guide.destination()
	if shop<0 or game.nearby()==shop: return
	var target = game.shops[shop]+Vector3(0,2,2.6)
	var local = game.camera.to_local(target)
	var pos = game.camera.unproject_position(target) if local.z< -0.01 else Vector2(1200 if local.x>=0 else 80,250)
	var direction = -1 if pos.x<90 else (1 if pos.x>1190 else 0)
	pos = pos.clamp(Vector2(90,195),Vector2(1190,560))
	if pos.x<385 and discovery.visible: pos.y = minf(pos.y,277)
	if pos.x>895 and not feed.entries.is_empty(): pos.y = maxf(pos.y,398)
	if abs(pos.x-640)<205 and (game.pickup_target!=null or abs(pos.y-360)<65): return
	draw_style_box(panel,Rect2(pos.x-74,pos.y-19,148,38))
	draw_string(font,Vector2(pos.x-70,pos.y+6),"%s   %.1fm" % [game.SHOPS[shop],game.player.position.distance_to(target)],HORIZONTAL_ALIGNMENT_CENTER,140,17,Color("ffdd87"))
	var tip = pos+Vector2(74*direction,0) if direction else pos+Vector2.DOWN*19
	var out = Vector2.RIGHT*direction if direction else Vector2.DOWN
	draw_colored_polygon(PackedVector2Array([tip+out.orthogonal()*8,tip-out.orthogonal()*8,tip+out*9]),Color("ffcf68"))

func draw_reticle():
	var center = Vector2(640,360)
	var active = game.deposits.loose.has(game.pickup_target)
	var gold = Color("ffce69")
	var ink = Color("102330")
	var impact = game.guide.impact/0.13
	draw_circle(center,4+impact*2,ink,true,-1,true)
	draw_circle(center,2.4+impact*2,gold if active else Color.WHITE.lerp(gold,impact),true,-1,true)
	if impact>0:
		var tint = gold if game.guide.hit_ore else Color.WHITE
		tint.a = impact
		for i in 4:
			var ray = Vector2.RIGHT.rotated(PI/4+i*PI/2)
			var start = center+ray*(14+7*(1-impact))
			draw_line(start,start+ray*(9 if game.guide.hit_ore else 5),tint,2,true)
	if not active: return
	draw_arc(center,10,0,TAU,32,ink,4,true)
	draw_arc(center,10,0,TAU,32,gold,2,true)
	var item = game.LOOT[game.deposits.loose[game.pickup_target].kind]
	var key = "F"
	var verb = "가방에 넣기"
	if not game.pickup_in_reach:
		key = ""
		verb = "조금 더 가까이"
	elif game.bag.size()>=game.capacity:
		key = "Tab"
		verb = "가방 가득 참"
	var name_width = font.get_string_size(item,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	var verb_width = font.get_string_size(verb,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var cap_width = 0 if key.is_empty() else (32 if key=="F" else 48)
	var width = name_width+verb_width+cap_width+65
	var left = roundf(640-width/2)
	var distance = game.camera.global_position.distance_to(game.deposits.loose[game.pickup_target].position)
	var top = 360+roundf(clampf(150.0/maxf(distance,0.1),66,154))
	draw_style_box(panel,Rect2(left,top,width,46))
	caption(left+18,top+30,item,"fff5d9")
	var x = left+name_width+33
	draw_line(Vector2(x,top+12),Vector2(x,top+34),Color("ffffff55"),1)
	x += 13
	if cap_width>0:
		draw_style_box(keycap,Rect2(x,top+9,cap_width,28))
		draw_string(font,Vector2(x,top+29),key,HORIZONTAL_ALIGNMENT_CENTER,cap_width,17,ink)
	caption(x+cap_width+7,top+30,verb,"ffffff",18)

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
	var label = "다음 지점   %dm" % next
	if depth>=game.terrain.LIMIT: label = "최심부 도착"
	caption(41,160,label,"ffda88",17)
	draw_string(font,Vector2(170,160),"최고 %.1fm" % game.progress.record,HORIZONTAL_ALIGNMENT_RIGHT,116,15,Color("b4dfe8"))
	draw_line(Vector2(44,180),Vector2(284,180),Color("375a60"),5)
	draw_line(Vector2(44,180),Vector2(44+240*fraction,180),Color("ffcb60"),5)
	draw_circle(Vector2(44+240*fraction,180),5,Color("ffdf8d"))
