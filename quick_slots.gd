extends Control

const Palette = preload("res://ui_skin.gd")
const MINT = Color(Palette.MINT)
const DIM = Color("94b6c2")
var symbols = []
var selected = -1
var ranks = []
var owned = []
var bread = -1
var hungry = false
var pulse = 0.0
var frame = StyleBoxFlat.new()
var key = StyleBoxFlat.new()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(22,632)
	size = Vector2(282,62)
	frame.set_corner_radius_all(Palette.RADIUS)
	frame.set_border_width_all(2)
	key.set_corner_radius_all(4)
	for i in 4:
		var icon = preload("res://gear_symbol.gd").new()
		icon.kind = i
		icon.position = Vector2(i*57+28,35)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		symbols.append(icon)

func update_state(g,dt):
	visible = not g.hud.compact and not g.lodge.inside
	if not visible: return
	var changed = selected!=g.equipped or ranks!=g.forge.ranks or bread!=g.bread or hungry!=(g.stamina<g.maximum)
	changed = changed or owned.is_empty() or owned[1]!=g.steel or owned[2]!=g.drill or owned[3]!=g.rewarded
	if not changed and pulse<=0: return
	if selected>=0 and selected!=g.equipped: pulse = 0.28
	pulse = 0 if g.tool.reduced else maxf(0,pulse-dt)
	if changed:
		selected = g.equipped
		ranks = g.forge.ranks.duplicate()
		owned = [true,g.steel,g.drill,g.rewarded]
		bread = g.bread
		hungry = g.stamina<g.maximum
	for i in 4:
		symbols[i].modulate.a = 1.0 if owned[i] else 0.34
		symbols[i].scale = Vector2.ONE*(1.0+0.16*sin(PI*pulse/0.28) if i==selected else 0.9)
	queue_redraw()

func label(x,y,value,tint,px=14):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func _draw():
	if selected<0: return
	for i in 5:
		var x = i*57
		var active = i==selected
		var available = owned[i] if i<4 else bread>0 and hungry
		frame.bg_color = Color(Palette.ROW if active else Palette.PANEL,0.95)
		frame.border_color = MINT if active else Color("64949d" if available else "38545f")
		draw_style_box(frame,Rect2(x,0,53,62))
		if active: draw_rect(Rect2(x+4,58,45,3),MINT)
		key.bg_color = MINT if active else Color("365865" if available else "253f4a")
		var binding = get_parent().game.keys.key(KEY_B if i==4 else KEY_1+i)
		var px = 13 if binding.length()==1 else 10
		draw_style_box(key,Rect2(x+5,5,17 if px==13 else 34,17))
		label(x+7,18,binding.left(3),Color("152834") if active else (Color.WHITE if available else DIM),px)
		if i==4:
			var c = Color("ffbd66" if bread else "889ba1")
			draw_circle(Vector2(x+26,37),11,c)
			draw_circle(Vector2(x+19,39),8,c)
			draw_circle(Vector2(x+34,39),8,c)
			for j in 3:
				draw_line(Vector2(x+18+j*7,31),Vector2(x+21+j*7,37),c.darkened(0.32),2,true)
			draw_string(ThemeDB.fallback_font,Vector2(x+3,18),str(bread),HORIZONTAL_ALIGNMENT_RIGHT,44,14,MINT if available else DIM)
		elif not available:
			draw_arc(Vector2(x+39,12),4,PI,TAU,12,DIM,2,true)
			draw_rect(Rect2(x+33,12,12,9),DIM)
			draw_circle(Vector2(x+39,16),1.6,Color("122f38"))
		elif ranks[i]>0:
			label(x+27,18,"+%d" % ranks[i],MINT)
		if active:
			draw_line(Vector2(x+13,55),Vector2(x+40,55),MINT,3,true)
