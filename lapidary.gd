extends "res://specimen.gd"

const GRID = 64
const SIDE = 378
var panel
var serial
var stage
var mask = Image.create(GRID,GRID,false,Image.FORMAT_R8)
var texture_mask
var surface = PackedByteArray()
var pressure = PackedFloat32Array()
var area = 0
var covered = 0.0
var meter
var heading
var guide
var next
var cursor = Vector2.ZERO
var ring
var wet = 0.0
var ready_for_next = false
var last_sound = 0

func begin(owner_panel,details,cert):
	panel = owner_panel
	serial = panel.selected
	var m = panel.menu
	var g = m.game
	setup(g,cert.kind,-1,cert.grade,g.assay.source(cert.tag))
	custom_minimum_size = Vector2.ONE*SIDE
	vp.size = Vector2i.ONE*SIDE*2
	frame_stone()
	zoom = 1.19
	# Both the brush and projection use the same square, fixed orthographic view.
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring = Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ring)
	ring.draw.connect(draw_tool)
	heading = panel.label(details,"",24,"ffda87")
	meter = ProgressBar.new()
	meter.custom_minimum_size.y = 24
	meter.step = 0.1
	for key in ["background","fill"]:
		var style = m.style("254653" if key=="background" else "279e99",6)
		style.set_content_margin_all(0)
		meter.add_theme_stylebox_override(key,style)
	details.add_child(meter)
	guide = panel.label(details,"",18,"d9ecf1")
	guide.custom_minimum_size.x = 314
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next = m.choice(Loc.t("연마 시작"),start.bind(1),details)
	build_surface()
	texture_mask = ImageTexture.create_from_image(mask)
	finish.set_shader_parameter("strokes",texture_mask)
	start(cert.get("finish",0))

# Project mineral triangles only. Empty space and the surrounding host rock
# cannot earn progress, and occluded facets never count twice.
func build_surface():
	surface.resize(GRID*GRID)
	pressure.resize(GRID*GRID)
	var stone = pivot.get_child(0)
	for part in [stone]+stone.get_children():
		if part.material_override!=finish: continue
		var faces = (camera.global_transform.affine_inverse()*part.global_transform)*part.mesh.get_faces()
		var points = PackedVector2Array()
		for v in faces:
			points.append((Vector2(v.x,-v.y)*zoom/extent+Vector2.ONE*0.5)*GRID)
		for i in range(0,points.size(),3):
			var a = points[i]
			var b = points[i+1]
			var c = points[i+2]
			if absf((b-a).cross(c-a))<0.0001: continue
			for y in range(maxi(0,floori(minf(a.y,minf(b.y,c.y)))),mini(GRID,ceili(maxf(a.y,maxf(b.y,c.y))))):
				for x in range(maxi(0,floori(minf(a.x,minf(b.x,c.x)))),mini(GRID,ceili(maxf(a.x,maxf(b.x,c.x))))):
					var index = y*GRID+x
					if not surface[index] and Geometry2D.point_is_inside_triangle(Vector2(x+0.5,y+0.5),a,b,c):
						surface[index] = 1
						area += 1

func start(step):
	var q = panel.menu.game.quality
	if not q.carrying(serial) or q.surface(q.certificates[serial].tag)!=step: return
	stage = step
	ready_for_next = false
	dragging = false
	next.hide()
	pressure.fill(0)
	mask.fill(Color.BLACK)
	texture_mask.update(mask)
	covered = 0
	meter.value = 0
	wet = 0
	set_process(false)
	tooltip_text = ""
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	heading.text = [Loc.t("01   물 세척"),Loc.t("02   천 연마"),Loc.t("연마 완료")][stage]
	guide.text = Loc.t("왼쪽 버튼을 누른 채 원석을 쓸어 흙을 씻어내세요.") if stage==0 else Loc.t("왼쪽 버튼을 누른 채 같은 면을 여러 번 문질러 광택을 내세요.")
	var stone = pivot.get_child(0)
	for part in [stone]+stone.get_children():
		if part.material_override==finish:
			part.set_instance_shader_parameter("brushed",0.46 if panel.menu.game.quality.certificates[serial].tag%panel.menu.game.assay.STRIDE>=3 else 0.12)
	finish.set_shader_parameter("work_stage",stage if stage<2 else -1)
	finish.set_shader_parameter("water",0.0)
	finish.set_shader_parameter("cleaned",float(stage>0))
	finish.set_shader_parameter("polish",float(stage==2))
	refresh()
	if stage==2: reveal()

func reveal():
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	meter.value = 100
	guide.text = Loc.t("드래그로 회전 · 휠로 확대 · 더블 클릭으로 초기화")

func stroke(a,b):
	if ready_for_next or stage>=2 or area==0 or a.distance_to(b)<0.001: return
	var from = a*GRID/SIDE
	var to = b*GRID/SIDE
	var radius = 6.0 if stage==0 else 5.0
	var delta = to-from
	var direction = delta.normalized()
	var before = covered
	# Integrate the length inside a circular pad for each texel. Splitting a
	# stroke into more mouse events must not increase the amount of work.
	for y in range(maxi(0,floori(minf(from.y,to.y)-radius)),mini(GRID,ceili(maxf(from.y,to.y)+radius))):
		for x in range(maxi(0,floori(minf(from.x,to.x)-radius)),mini(GRID,ceili(maxf(from.x,to.x)+radius))):
			if not surface[y*GRID+x]: continue
			var point = Vector2(x+0.5,y+0.5)-from
			var cross_distance = absf(point.cross(direction))
			if cross_distance>=radius: continue
			var reach = sqrt(radius*radius-cross_distance*cross_distance)
			var center = point.dot(direction)
			var length = minf(delta.length(),center+reach)-maxf(0,center-reach)
			if length<=0: continue
			var old = pressure[y*GRID+x]
			var amount = minf(1,old+length/(8.0 if stage==0 else 17.0))
			mask.set_pixel(x,y,Color(amount,0,0))
			pressure[y*GRID+x] = amount
			covered += amount-old
	if covered<=before: return
	texture_mask.update(mask)
	meter.value = minf(100,100*covered/(area*0.84))
	if stage==0:
		wet = 1
		set_process(true)
		finish.set_shader_parameter("water",wet)
	if Time.get_ticks_msec()-last_sound>420:
		panel.menu.game.sound.play("drip" if stage==0 else "earth_fall")
		last_sound = Time.get_ticks_msec()
	refresh()
	if covered>=area*0.84: complete()

func _process(dt):
	wet = maxf(0,wet-dt*1.6)
	finish.set_shader_parameter("water",wet)
	refresh()
	if wet==0: set_process(false)

func complete():
	var m = panel.menu
	var g = m.game
	var q = g.quality
	if m.shop!=m.LAPIDARY or not g.lodge.inside or panel.selected!=serial or not q.carrying(serial): return
	var cert = q.certificates[serial]
	if cert.get("finish",0)!=stage: return
	cert.finish = stage+1
	dragging = false
	ring.queue_redraw()
	g.sound.play("ring")
	if q.exhibits.get(cert.kind)==serial: g.lodge.refresh_gallery()
	g.SaveData.write(g)
	if stage==1:
		start(2)
	else:
		ready_for_next = true
		finish.set_shader_parameter("work_stage",-1)
		finish.set_shader_parameter("cleaned",1.0)
		heading.text = Loc.t("세척 완료")
		guide.text = Loc.t("물기가 마르면 깨끗한 결정면을 확인하고 연마를 시작하세요.")
		next.show()
		refresh()

func _gui_input(event):
	if stage==2:
		super._gui_input(event)
		return
	if ready_for_next: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		cursor = event.position
	elif dragging and event is InputEventMouseMotion:
		var previous = cursor
		cursor = event.position
		stroke(previous,cursor)
	else: return
	ring.queue_redraw()
	accept_event()

func draw_tool():
	if not dragging or stage==2: return
	var radius = (6.0 if stage==0 else 5.0)*SIDE/GRID
	var color = Color("63dcff") if stage==0 else Color("ffdc90")
	ring.draw_circle(cursor,radius,Color(color,0.16))
	ring.draw_circle(cursor,radius,color,false,2,true)
	if not quiet and stage==0:
		for i in 7:
			var offset = Vector2(sin(i*14.2)*radius,10+fmod(i*13.4+covered,42))
			ring.draw_line(cursor+offset,cursor+offset+Vector2.DOWN*6,color,1.5,true)
