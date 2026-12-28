extends Control

const Loc = preload("res://locales.gd")

# The book never changes the first-person rig or the player's real upgrade.
var rig = preload("res://equipment.gd").new()
var viewport = SubViewport.new()
var texture = TextureRect.new()
var spin = Node3D.new()
var dragging = false
var resting = 0.0
var angle = 0.0
var large = false
var current = 0
var rank = 0
var flash = 0.0

func _ready():
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	viewport.add_child(spin)
	rig.display_only = true
	spin.add_child(rig)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 2
	camera.size = 0.83
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("daecff")
	camera.environment.ambient_light_energy = 0.56
	viewport.add_child(camera)
	for side in [-1,1]:
		var light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-36,side*41,0)
		light.light_color = Color("ffefd8" if side<0 else "aedbff")
		light.light_energy = 0.62 if side<0 else 0.38
		viewport.add_child(light)
	add_child(texture)
	texture.texture = viewport.get_texture()
	texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func present(id,lv,actual,attachment,expanded,quiet,grade=0,head=0,part=0,centered=false):
	var reset = rig.kind!=id or not visible
	large = expanded
	position = Vector2(330,136) if large else Vector2(21,61)
	size = Vector2(689,330) if large else Vector2(258,139)
	if centered:
		position = Vector2(320,87)
		size = Vector2(286,218)
	viewport.size = Vector2i(size*1.5)
	current = actual
	rank = lv
	rig.reduced = quiet
	if reset or rig.rank!=lv:
		flash = 0.0
	if reset:
		angle = 0.3 if id<2 else 1.12
		resting = 0
	dragging = false
	if rig.edge_part!=part or (id==1 and rig.head_tier!=head) or rig.grade!=grade or rig.kind!=id or rig.rank!=rank or rig.module!=attachment or rig.grip.get_child_count()==0:
		rig.equip(id,rank,attachment,grade,head,part)
	rig.position = Vector3(0,-0.19,0) if id<2 else Vector3(0,-0.11,0.19)
	orient()
	show()
	queue_redraw()

func _draw():
	var mid = size*0.5
	var radius = size.y*0.42
	for factor in [1.0,0.78]:
		draw_circle(mid,radius*factor,Color("32616a"),false,1,true)
	for j in 24:
		var d = Vector2.RIGHT.rotated(j*TAU/24)
		draw_line(mid+d*radius,mid+d*(radius+4),Color("51858b"),1)
	if flash>0:
		draw_circle(mid,radius+4+8*(1-flash),Color(1,0.83,0.47,flash),false,2,true)
	if large:
		var label = Loc.t("보유 단계") if rank==current else Loc.t("미리보기")
		draw_string(ThemeDB.fallback_font,Vector2(14,34),"%s   +%d   %s" % [label,rank,rig.FINISH[rank]],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("ffcf77"))

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		resting = 2.0
		accept_event()
	elif dragging and event is InputEventMouseMotion:
		angle += event.relative.x*0.015
		resting = 2.0
		accept_event()

func _notification(what):
	if what==NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
		if not is_visible_in_tree(): dragging = false

func _process(dt):
	if not is_visible_in_tree(): return
	if flash>0:
		flash = maxf(0,flash-dt*1.6)
		queue_redraw()
	resting = maxf(0,resting-dt)
	if not dragging and resting==0 and not rig.reduced and not large:
		angle += dt*0.4
	orient()
	rig.animate(dt,0,0)

func orient():
	# Roll the whole tool on screen without rotating the handle around the camera.
	spin.basis = Basis(Vector3.BACK,-0.93 if rig.kind<2 else 0.29)*Basis(Vector3.UP,angle)
