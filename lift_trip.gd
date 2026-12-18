extends CanvasLayer

var travel
var canvas = Control.new()
var start_depth
var end_depth
var rescue
var elapsed = 0.0
var duration

func begin(t,a,b,emergency):
	travel = t
	start_depth = a
	end_depth = b
	rescue = emergency
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	duration = 1.3 if emergency else 1.8-t.tier*0.2
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(render)
	t.game.sound.play("find")

func _process(dt):
	elapsed += dt
	canvas.queue_redraw()
	if elapsed>=duration:
		travel.trip = null
		queue_free()

func render():
	var p = smoothstep(0.0,duration,elapsed)
	var c = canvas.size/2
	var accent = Color("ff916f" if rescue else "78f5ca")
	canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),Color("0d202b"))
	for side in [-1,1]:
		for offset in [0.54,0.58,0.8]:
			var x = c.x*(1+side*offset)
			canvas.draw_line(Vector2(x,0),Vector2(x,c.y*2),Color("345363"),6)
			for j in range(-1,10):
				var y = (j+fposmod(p*8*sign(start_depth-end_depth),1.0))*c.y/4
				canvas.draw_rect(Rect2(x-4,y,8,24),accent)
	if rescue:
		canvas.draw_rect(Rect2(c.x-25,c.y-80,50,14),accent)
		canvas.draw_rect(Rect2(c.x-7,c.y-98,14,50),accent)
	var depth = lerpf(start_depth,end_depth,p)
	canvas.draw_string(ThemeDB.fallback_font,c+Vector2(-150,18),"%03d m" % roundi(depth),HORIZONTAL_ALIGNMENT_CENTER,300,45,accent)
	canvas.draw_rect(Rect2(c.x-130,c.y+55,260,6),Color("345363"))
	canvas.draw_rect(Rect2(c.x-130,c.y+55,260*p,6),accent)
