extends Control

var game
var font = ThemeDB.fallback_font
var panel = StyleBoxFlat.new()

func _ready():
	game = get_parent()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.bg_color = Color("102639ed")
	panel.set_corner_radius_all(14)
	panel.set_border_width_all(1)
	panel.border_color = Color("def2fa53")

func caption(x,y,value,color="ffffff",px=19):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(color))

func _draw():
	var goal = game.guide.goal()
	if not goal.is_empty():
		var w = font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+56
		draw_style_box(panel,Rect2(640-w/2,24,w,46))
		draw_circle(Vector2(658-w/2,47),5,Color("ffc75b"))
		caption(674-w/2,54,goal,"fff3ce",18)
	draw_style_box(panel,Rect2(22,20,284,100))
	caption(42,51,"체력    %d / %d" % [game.stamina,game.maximum])
	caption(229,51,"빵  %d" % game.bread,"ffcf80",17)
	draw_line(Vector2(43,68),Vector2(285,68),Color("384d5b"),10)
	draw_line(Vector2(43,68),Vector2(43+242*game.stamina/game.maximum,68),Color("65e2b8" if game.stamina>20 else "ff845d"),10)
	caption(42,102,"%s    ·    %.1fm" % [game.TOOLS[game.equipped],0.0 if game.lodge.inside else clampf(0.5-game.player.position.y,0,game.terrain.LIMIT)],"b4dfe8",18)
	draw_style_box(panel,Rect2(975,20,282,100))
	caption(994,50,"가방  %d / %d" % [game.bag.size(),game.capacity])
	caption(1144,50,"%d원" % game.cash,"ffcf80")
	var step = 244.0/game.capacity
	for i in game.capacity:
		var tint = Color(game.deposits.COLORS[game.bag[i]]) if i<game.bag.size() else Color("3c5364")
		draw_rect(Rect2(994+i*step,62,step-3,13),tint)
	caption(994,102,"판매가  %d원" % game.total(),"b4dfe8",17)
	var minutes = int(game.day_time*1440)%1440
	caption(1177,102,"%02d:%02d" % [minutes/60,minutes%60],"fff0ca",17)
	if game.lodge.scan_left>0:
		var target = game.lodge.marker
		var screen = game.camera.unproject_position(target)
		var center = Vector2(640,360)
		var local = game.camera.to_local(target)
		if local.z>=-0.01:
			screen = center+Vector2(local.x,-local.y).normalized()*780
			if screen==center: screen.y = 595
		screen = screen.clamp(Vector2(85,170),Vector2(1195,561))
		draw_arc(screen,16,0,TAU,24,Color("ffcf4d"),3,true)
		draw_circle(screen,5,Color("fff5b7"))
		draw_style_box(panel,Rect2(screen.x-72,screen.y+22,144,38))
		caption(screen.x-53,screen.y+48,"%s  %.1fm" % [game.lodge.radar,target.distance_to(game.player.position)],"ffdf7d",17)
