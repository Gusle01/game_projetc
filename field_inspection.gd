extends Control

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
var game
var key
var rig
var pivot
var hand
var sleeve
var cuff
var leather
var zoom = 1.0
var lot = Vector2i.ZERO
var previous = []
var yaw = 0.0
var pitch = 0.0
var brush
var brushing = false
var sweep = 0.0
var tip = Vector2.ZERO

func make_brush(tool):
	brush = Node3D.new()
	rig.add_child(brush)
	brush.hide()
	tool.tube(brush,Vector3(0,-0.165,0),0.31,0.019,0.025,"754227")
	for y in [-0.065,-0.076,-0.26]:
		tool.tube(brush,Vector3(0,y,0),0.006,0.023,0.023,"b78d49")
	var grip = Node3D.new()
	brush.add_child(grip)
	grip.position = Vector3(0,-0.193,0)
	grip.rotation = Vector3(-0.28,-1.06,0.03)
	grip.scale.x = -1
	var hide_mat = tool.workwear(true)
	var strap = tool.make_hand(grip,hide_mat)
	grip.get_child(0).mesh = tool.GRIPS[1]
	var arm = Node3D.new()
	brush.add_child(arm)
	tool.part(arm,Vector3.ZERO,tool.canvas_shape(),"34463e").material_override = tool.workwear(false)
	tool.bind_elbow(grip.transform,strap,hide_mat,arm,Vector3(0.20,-0.77,0.02))
	tool.block(brush,Vector3(0,-0.011,0),Vector3(0.079,0.043,0.027),"86745b")
	for i in 14:
		var x = (i-6.5)*0.0053
		var tuft = tool.block(brush,Vector3(x,0.036,0),Vector3(0.0055,0.056+0.003*(i%3),0.021),"cca06a" if i%3 else "967046")
		tuft.rotation.z = -x*3.8

func brush_sample(motion):
	var item = game.deposits.loose[key]
	if item.brushed>=1.0: return
	var amount = motion.length()
	if amount<=0: return
	sweep += amount
	tip = (tip+Vector2(motion.x,-motion.y)*0.0016).limit_length(0.107)
	var old = item.brushed
	item.clean_to(old+amount/720.0)
	if int(item.brushed*4)>int(old*4) and not game.sound.players.earth_fall.playing:
		game.sound.play("earth_fall")
	show_surface(item)
	queue_redraw()

func show_surface(item):
	var stone = pivot.get_child(0)
	for part in [stone]+stone.get_children():
		if part.material_override is ShaderMaterial:
			part.set_instance_shader_parameter("brushed",item.brushed)
	brush.visible = brushing and item.brushed<1.0


func _ready():
	game = get_parent()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func available(kind):
	return Assay.FEED.has(kind) and not game.rail.pushing and game.rail.start==null and game.building.selecting<0 and not game.blasting.armed and game.travel.climbing<0 and game.strike.duration<=0 and game.swing<=0

func examine():
	game.pickup_hint()
	if visible or not game.pickup_in_reach or get_tree().paused: return
	var item = game.deposits.loose.get(game.pickup_target)
	if not item or not available(item.kind): return
	key = item.pickup_key
	lot = Assay.sample(game.deposits.world_seed,item.kind,item.grade)
	previous.clear()
	for node in [item,game.tool,game.hud,game.hint,game.notice]:
		if node.visible:
			previous.append(node)
			node.hide()
	game.strike.cancel(game)
	get_tree().paused = true
	rig = Node3D.new()
	game.camera.add_child(rig)
	# Separate the sample from a busy mine wall without dimming the hand.
	var shade = MeshInstance3D.new()
	shade.mesh = QuadMesh.new()
	shade.mesh.size = Vector2(8,5)
	shade.position.z = -1.24
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.025,0.051,0.069,0.58)
	shade.material_override = mat
	rig.add_child(shade)
	pivot = Node3D.new()
	rig.add_child(pivot)
	var stone = game.deposits.graded(item.kind,item.grade)
	pivot.add_child(stone)
	var bounds = stone.transform*stone.get_aabb()
	for child in stone.get_children():
		bounds = bounds.merge(stone.transform*child.transform*child.get_aabb())
	for part in [stone]+stone.get_children():
		part.layers = 2
		part.visibility_range_begin = 0.0
		part.visibility_range_begin_margin = 0.0
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var factor = 0.46*item.size_factor()/maxf(bounds.size.length(),0.01)
	stone.position = (stone.position-bounds.get_center())*factor
	stone.scale *= factor
	var tool = game.tool
	hand = Node3D.new()
	rig.add_child(hand)
	leather = tool.workwear(true)
	cuff = tool.make_hand(hand,leather)
	hand.get_child(0).mesh = tool.GRIPS[1]
	sleeve = Node3D.new()
	rig.add_child(sleeve)
	tool.part(sleeve,Vector3.ZERO,tool.canvas_shape(),"34463e").material_override = tool.workwear(false)
	var light = OmniLight3D.new()
	light.light_cull_mask = 2
	light.omni_range = 0.62
	light.light_energy = 0.14
	light.position = Vector3(-0.56,0.62,-0.18)
	rig.add_child(light)
	make_brush(tool)
	brushing = false
	sweep = 0.0
	tip = Vector2.ZERO
	show_surface(item)
	zoom = 1.0
	pitch = 0.0
	yaw = 0.0
	pose()
	show()

func pose():
	rig.scale = Vector3.ONE*0.25
	pivot.position = Vector3(0,0.03,-0.69/zoom)
	pivot.rotation = Vector3(pitch,yaw,0)
	if brush.visible:
		brush.position = pivot.position+Vector3(tip.x-0.031,tip.y-0.035,0.102)
		brush.rotation = Vector3(-0.42,0.08,-0.79+tip.x)
		brush.scale = Vector3.ONE*0.80
	hand.position = pivot.position+Vector3(0.024,-0.105,0.038)
	hand.rotation = Vector3(0.64+pitch*0.09,0.64+sin(yaw)*0.14,0.09)
	game.tool.bind_elbow(hand.transform,cuff,leather,sleeve,Vector3(0.44,-0.61,-0.14))

func handle(event,code):
	if code in [KEY_ESCAPE,game.keys.CANCEL,KEY_F]:
		var take = code==KEY_F
		var selected = key
		close()
		if take and game.deposits.loose.has(selected): game.collect_item(selected)
		return
	if event is InputEventKey or event is InputEventMouseButton:
		var raw = event.keycode if event is InputEventKey else -event.button_index
		if game.keys.action(raw)==game.keys.DIG:
			brushing = event.pressed
			show_surface(game.deposits.loose[key])
			pose()
			return
	if event is InputEventMouseMotion:
		if brushing:
			brush_sample(event.relative)
		else:
			yaw += event.relative.x*0.009
			pitch = clampf(pitch+event.relative.y*0.009,-1.56,1.56)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom = minf(1.52,zoom+0.1)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom = maxf(0.75,zoom-0.1)
	pose()

func close():
	if not visible: return
	hide()
	rig.hide()
	rig.queue_free()
	for node in previous:
		if is_instance_valid(node): node.show()
	previous.clear()
	key = null
	game.block_mouse = true
	get_tree().paused = false
	game.hud.queue_redraw()

func _exit_tree():
	if visible and is_instance_valid(game) and not game.closing: get_tree().paused = false

func line(y,text,size_px,tint):
	var font = ThemeDB.fallback_font
	while size_px>13 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>650: size_px -= 1
	draw_string(font,Vector2(312,y),text,HORIZONTAL_ALIGNMENT_CENTER,656,size_px,Color(tint))

func _draw():
	if not visible or not game.deposits.loose.has(key): return
	var item = game.deposits.loose[key]
	draw_style_box(game.hud.panel,Rect2(367,42,546,93))
	var form = ""
	if item.cut!=item.NORMAL: form = "   ·   "+Loc.t("온전한 원석" if item.cut==item.INTACT else "깨진 원석")
	line(80,game.LOOT[item.kind]+"   ·   "+game.quality.label(item.grade)+form,23,"ffdc98")
	line(113,Loc.t("원석 %d g   ·   추정 순도 %.1f%%") % [lot.x,100.0*lot.y/lot.x],19,"96e1c9")
	draw_style_box(game.hud.panel,Rect2(302,558,676,127))
	var label = Loc.t("표면 확인 완료") if item.brushed>=1 else Loc.t("흙 털기  ·  %d%%")%int(100*item.brushed)+"     "+game.keys.key(game.keys.DIG)+" "+Loc.t("누르고 쓸기")
	line(591,label,19,"ffdc98")
	draw_rect(Rect2(354,605,572,5),Color("32434b"))
	draw_rect(Rect2(354,605,572*item.brushed,5),Color("77dfc0"))
	line(654,Loc.t("마우스 회전  ·  휠 확대")+"     "+game.keys.key(KEY_F)+"  "+Loc.t("가방에 넣기")+"     Esc  "+Loc.t("내려놓기"),18,"ffffff")
