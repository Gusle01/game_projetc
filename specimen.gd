extends Control

const Loc = preload("res://locales.gd")
var vp = SubViewport.new()
var pivot = Node3D.new()
var camera = Camera3D.new()
var finish
var dragging = false
var zoom = 1.0
var extent = 0.7
var quiet = false
var transition: Tween

func setup(g,kind,stage=-1,grade=0,source=null,gem_record=null):
	quiet = g.tool.reduced
	var compact = stage>=0
	custom_minimum_size = Vector2(148,118) if compact else Vector2(248,202)
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	tooltip_text = Loc.t("드래그로 회전 · 휠로 확대 · 더블 클릭으로 초기화")
	vp.own_world_3d = true
	vp.size = Vector2i(custom_minimum_size*2)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	vp.add_child(pivot)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 2
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("d5e4f2")
	camera.environment.ambient_light_energy = 0.56
	vp.add_child(camera)
	for side in [-1,1]:
		var light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-36,side*49,0)
		light.light_color = Color("ffe4c4" if side<0 else "99d9ff")
		light.light_energy = 1.35 if side<0 else 0.71
		vp.add_child(light)
	# Only the preview owns this finish. Selecting a quote must never
	# polish loose items or the next raw sample of the same mineral.
	var sample
	if gem_record: sample = preload("res://gem_cut.gd").model(g,gem_record)
	else: sample = g.deposits.graded(kind,grade,source) if source!=null else g.deposits.loot_model(kind)
	var original = sample.material_override
	finish = original.duplicate()
	sample.material_override = finish
	for shard in sample.get_children():
		if shard.material_override==original: shard.material_override = finish
	sample.rotation = Vector3.ZERO
	pivot.add_child(sample)
	extent = 0.97 if sample.mesh.get_aabb().size.y>0.55 else 0.71
	if stage==3:
		sample.mesh = g.deposits.ingot()
		finish.set_shader_parameter("rough_ore",false)
	elif stage in [1,2]:
		# Crushed chips share a mesh and a material. The collection of
		# fragments stays in place across the two wash methods.
		sample.scale = Vector3.ONE*0.45
		for i in 8:
			var chip = MeshInstance3D.new()
			chip.mesh = sample.mesh
			chip.material_override = finish
			chip.scale = Vector3.ONE*(0.19+0.048*(i%4))
			chip.position = Vector3(0.202*cos(i*PI/4),0.16*sin(i*PI/4),0.066*sin(i*2.3))
			chip.rotation = Vector3(i*0.51,i*1.31,i*2.4)
			pivot.add_child(chip)
		extent = 0.81
	var picture = TextureRect.new()
	picture.texture = vp.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reset()

func frame_stone():
	var stone = pivot.get_child(0)
	var bounds = stone.transform*stone.get_aabb()
	for child in stone.get_children():
		bounds = bounds.merge(stone.transform*child.transform*child.get_aabb())
	stone.position -= bounds.get_center()
	extent = maxf(bounds.size.length()*1.03,0.5)
	reset()

func reset():
	pivot.rotation = Vector3(0.38,-0.52,-0.13)
	zoom = 1.0
	refresh()

func refresh():
	camera.size = extent/zoom
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func set_finish(purity,washed,animate=false):
	if transition: transition.kill()
	if quiet or not animate:
		update_finish(1.0,purity,washed,purity,washed)
		return
	transition = create_tween().set_trans(Tween.TRANS_SINE)
	transition.tween_method(update_finish.bind(finish.get_shader_parameter("purity"),finish.get_shader_parameter("cleaned"),purity,washed),0.0,1.0,0.48)

func update_finish(t,start,clean,target,washed):
	finish.set_shader_parameter("purity",lerpf(start,target,t))
	finish.set_shader_parameter("cleaned",lerpf(clean,washed,t))
	finish.set_shader_parameter("water",sin(PI*t) if t<1.0 and washed>clean else 0.0)
	refresh()

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging = event.pressed and not event.double_click
			if event.double_click: reset()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12),0.75,2.4)
			refresh()
		else: return
		accept_event()
	elif dragging and event is InputEventMouseMotion:
		pivot.rotate_y(event.relative.x*0.014)
		pivot.rotate_x(event.relative.y*0.014)
		pivot.basis = pivot.basis.orthonormalized()
		refresh()
		accept_event()

func _draw():
	var r = size.y*0.455
	var center = size*0.5
	draw_circle(center,r,Color("0b202b"))
	draw_circle(center,r,Color("44717b"),false,1.3,true)
	for i in 48:
		var d = Vector2.RIGHT.rotated(i*TAU/48)
		draw_line(center+d*r,center+d*(r+(6 if i%4==0 else 3)),Color("66949a"),1.0,true)
