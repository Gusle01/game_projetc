extends Label

# Shared columns for the journal, delivery checklist, and warehouse.
var marker = ""
var heading = ""
var detail = ""
var trailing = ""
var tint = Color.WHITE
var state = ""
var font = ThemeDB.fallback_font

func reset():
	heading = ""
	custom_minimum_size.y = 0
	tooltip_text = ""
	text = ""
	queue_redraw()

func present(label,note,value,color,tag="",mode=""):
	show()
	text = ""
	heading = label
	detail = note
	trailing = value
	tint = Color(color)
	marker = tag
	state = mode
	custom_minimum_size.y = 48
	queue_redraw()

func _draw():
	if heading.is_empty(): return
	var cy = size.y*0.5
	var line_y = cy+6
	var muted = Color("b6d0d6")
	if not marker.is_empty():
		draw_circle(Vector2(32,cy),15,Color("0f2e3c"))
		draw_string(font,Vector2(16,line_y),marker,HORIZONTAL_ALIGNMENT_CENTER,32,17,tint)
	if state=="quest":
		draw_string(font,Vector2(63,line_y),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,18,tint)
		draw_string(font,Vector2(size.x-130,line_y),trailing,HORIZONTAL_ALIGNMENT_RIGHT,109,17,tint)
		return
	draw_string(font,Vector2(61,line_y),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,18,tint)
	draw_string(font,Vector2(size.x*0.42,line_y),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,16,muted)
	draw_string(font,Vector2(size.x-176,line_y),trailing,HORIZONTAL_ALIGNMENT_RIGHT,155,17,tint)
