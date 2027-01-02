extends Control

const Loc = preload("res://locales.gd")
const Assay = preload("res://assay.gd")
var game
var key
var rig
var pivot
var zoom = 1.0
var lot = Vector2i.ZERO
var previous = []
var yaw = 0.0
var pitch = 0.0
var lens = ColorRect.new()
var brush
var brushing = false
var sweep = 0.0
var radius = 0.0
var faces = PackedVector3Array()
var tip = Vector2.ZERO

func make_brush(tool):
	brush = Node3D.new()
	rig.add_child(brush)
	brush.hide()
	tool.tube(brush,Vector3(0,-0.455,0),0.88,0.019,0.025,"754227")
	for y in [-0.065,-0.076,-0.26]:
		tool.tube(brush,Vector3(0,y,0),0.006,0.023,0.023,"b78d49")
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
			part.set_instance_shader_parameter("damage",[0.35,1.0,0.0][item.cut])
			part.set_instance_shader_parameter("brushed",item.brushed)
	brush.visible = brushing and item.brushed<1.0


func _ready():
	game = get_parent()
	lens.size = Vector2(210,210)
	lens.position = Vector2(640,347)-lens.size*0.5
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.material = ShaderMaterial.new()
	lens.material.shader = preload("res://specimen_lens.gdshader")
	add_child(lens)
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
	lot = Assay.sample(game.deposits.world_seed,item.kind,item.grade,item.origin_cell)
	previous.clear()
	for node in [item,game.tool,game.lower_body,game.hud,game.hint,game.notice]:
		if node.visible:
			previous.append(node)
			node.hide()
	game.strike.cancel(game)
	get_tree().paused = true
	rig = Node3D.new()
	game.camera.add_child(rig)
	# Separate the sample from a busy mine wall without changing the stone’s lighting.
	var shade = MeshInstance3D.new()
	shade.mesh = QuadMesh.new()
	shade.mesh.size = Vector2(8,5)
	shade.position.z = -1.24
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.016,0.036,0.055,0.80)
	shade.material_override = mat
	rig.add_child(shade)
	pivot = Node3D.new()
	rig.add_child(pivot)
	var stone = game.deposits.graded(item.kind,item.grade,item.origin_cell)
	pivot.add_child(stone)
	var bounds = stone.transform*stone.get_aabb()
	for child in stone.get_children():
		bounds = bounds.merge(stone.transform*child.transform*child.get_aabb())
	for part in [stone]+stone.get_children():
		part.layers = 2
		part.visibility_range_begin = 0.0
		part.visibility_range_begin_margin = 0.0
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Rotate about the actual specimen bounds. A fixed tool grip cannot fit
	# every crystal silhouette or keep contact as the player turns it.
	var center = bounds.get_center()
	var reach = 0.0
	for part in [stone]+stone.get_children():
		var pose_in_pivot = stone.transform if part==stone else stone.transform*part.transform
		for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			reach = maxf(reach,center.distance_to(pose_in_pivot*v))
	radius = 0.19*item.size_factor()
	var factor = radius/maxf(reach,0.001)
	stone.position = (stone.position-center)*factor
	stone.scale *= factor
	faces = stone.transform*stone.mesh.get_faces()
	for child in stone.get_children():
		faces.append_array((stone.transform*child.transform)*child.mesh.get_faces())
	var tool = game.tool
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

# Project the bristles onto the visible face. At a silhouette, slide
# inwards until they catch the stone instead of sweeping through the air.
func contact():
	var turn = pivot.basis.orthonormalized()
	var ray = turn.inverse()*Vector3.FORWARD
	for step in 5:
		var start = turn.inverse()*Vector3(tip.x,tip.y,radius*1.2)
		var nearest = INF
		for i in range(0,faces.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(start,ray,faces[i],faces[i+1],faces[i+2])
			if hit!=null: nearest = minf(nearest,start.distance_to(hit))
		if nearest<INF:
			var point = turn*(start+ray*nearest)
			# A deep notch can hide the handle behind a neighbouring crystal.
			# Keep the ferrule clear of the front half of the sample.
			if point.z<0 and step<3:
				tip *= 0.73
				continue
			return point
		tip *= 0.56
	return Vector3(0,0,radius*0.5)

func pose():
	lens.visible = zoom>=1.15 and not brush.visible
	rig.scale = Vector3.ONE*0.25
	# Size the model in screen space so zoom does not push it through
	# the near plane. Leave the name and controls clear at maximum zoom.
	var half_fov = tan(deg_to_rad(game.camera.fov)*0.5)
	var frame = 0.69*half_fov
	var size_ratio = 0.36*zoom*radius/0.19
	var scale_factor = frame*size_ratio/sqrt(1.0+pow(half_fov*size_ratio,2))/radius
	pivot.position = Vector3(0,0.036*frame,-0.69)
	pivot.scale = Vector3.ONE*scale_factor
	pivot.rotation = Vector3(pitch,yaw,0)
	if brush.visible:
		brush.position = pivot.position+(contact()+Vector3(-0.033,-0.033,0.014))*scale_factor
		brush.rotation = Vector3(-0.35,0.25,-0.79+tip.x)
		brush.scale = Vector3.ONE*0.74*scale_factor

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
	var price = game.quality.assessed(item.kind,item.grade,item.appraisal(game.deposits.world_seed))
	var premium = Assay.premium(lot,item.cut)
	draw_style_box(game.hud.panel,Rect2(919,273,262,148))
	var font = ThemeDB.fallback_font
	var rows = [Loc.t("현장 감정가"),game.hud.money(game.quality.market(item.kind,price)),Loc.t("감정 완료  +%d%%" if item.brushed>=1 else "솔질 완료 시  +%d%%")%premium]
	for i in 3:
		draw_string(font,Vector2(930,309+i*42),rows[i],HORIZONTAL_ALIGNMENT_CENTER,240,[18,25,17][i],Color(["c1d3da","ffdc98","96e1c9"][i]))
	draw_style_box(game.hud.panel,Rect2(302,558,676,127))
	var label = Loc.t("표면 확인 완료") if item.brushed>=1 else Loc.t("흙 털기  ·  %d%%")%int(100*item.brushed)+"     "+game.keys.key(game.keys.DIG)+" "+Loc.t("누르고 쓸기")
	line(591,label,19,"ffdc98")
	draw_rect(Rect2(354,605,572,5),Color("32434b"))
	draw_rect(Rect2(354,605,572*item.brushed,5),Color("77dfc0"))
	line(654,Loc.t("마우스 회전  ·  휠 확대경")+"     "+game.keys.key(KEY_F)+"  "+Loc.t("가방에 넣기")+"     Esc  "+Loc.t("내려놓기"),18,"ffffff")
