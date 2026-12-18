extends Control

const Loc = preload("res://locales.gd")

const Catalog = preload("res://catalog.gd")
var icon = preload("res://loot_icon.gd").new()
var kind = -1
var life = 0.0
var duration = 0.0
var quiet = false
var frame = StyleBoxFlat.new()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(284,88)
	position = Vector2(22,214)
	add_child(icon)
	frame.bg_color = Color("102938f7")
	frame.set_corner_radius_all(14)
	frame.border_width_left = 4
	hide()

func outranks(id):
	return life>0 and Catalog.TIERS[kind]>Catalog.TIERS[id]

func present(id,reduced):
	var tier = Catalog.TIERS[id]
	if tier==0 or outranks(id): return
	kind = id
	quiet = reduced
	frame.border_color = Color(Catalog.TINTS[tier])
	icon.set_kind(kind)
	duration = 1.6+0.48*tier
	life = duration
	show()
	tick(0)

func tick(dt):
	if life<=0: return
	life = maxf(0,life-dt)
	if life==0:
		hide()
		return
	position.x = 22 if quiet else 22-30*(1-smoothstep(0,0.18,duration-life))
	modulate.a = smoothstep(0,0.32,life)
	queue_redraw()

func _draw():
	var tier = Catalog.TIERS[kind]
	var color = frame.border_color
	var font = ThemeDB.fallback_font
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var center = Vector2(34,44)
	draw_circle(center,23,Color(color,0.17))
	var age = 0.0 if quiet else duration-life
	for j in 2+tier:
		var point = center+Vector2.UP.rotated(age+j*TAU/(2+tier))*24
		draw_circle(point,2,color)
	draw_string(font,Vector2(68,33),Loc.t("첫 발견   /   ")+Catalog.LABELS[tier],HORIZONTAL_ALIGNMENT_LEFT,-1,16,color)
	draw_string(font,Vector2(68,64),Catalog.NAMES[kind],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("fff6df"))
	draw_string(font,Vector2(212,32),get_parent().game.keys.text(Loc.t("J 도감")),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("aed4d7"))
	draw_line(Vector2(68,78),Vector2(68+190*life/duration,78),color,2)
