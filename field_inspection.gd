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
	var factor = 0.46/maxf(bounds.size.length(),0.01)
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
	zoom = 1.0
	pitch = 0.0
	yaw = 0.0
	pose()
	show()

func pose():
	rig.scale = Vector3.ONE*0.25
	pivot.position = Vector3(0,0.03,-0.69/zoom)
	pivot.rotation = Vector3(pitch,yaw,0)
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
	if event is InputEventMouseMotion:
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
	line(80,game.LOOT[item.kind]+"   ·   "+game.quality.label(item.grade),25,"ffdc98")
	line(113,Loc.t("원석 %d g   ·   추정 순도 %.1f%%") % [lot.x,100.0*lot.y/lot.x],19,"96e1c9")
	draw_style_box(game.hud.panel,Rect2(302,616,676,61))
	line(654,Loc.t("마우스 회전  ·  휠 확대")+"     "+game.keys.key(KEY_F)+"  "+Loc.t("가방에 넣기")+"     Esc  "+Loc.t("내려놓기"),18,"ffffff")
