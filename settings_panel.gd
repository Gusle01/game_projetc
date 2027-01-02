extends VBoxContainer

const Loc = preload("res://locales.gd")

var game
var sliders = {}
var switches = {}
var quality_buttons = []
var limit_buttons = []
var fps_button
var lamp_label

func setup(owner):
	game = owner
	for child in get_children():
		remove_child(child)
		child.queue_free()
	sliders.clear()
	switches.clear()
	add_child(game.menu.language_buttons())
	quality_buttons.clear()
	limit_buttons.clear()
	var graphics = HBoxContainer.new()
	graphics.add_theme_constant_override("separation",6)
	add_child(graphics)
	for i in game.graphics.SCALE.size():
		var label = Loc.t(game.graphics.LABELS[i])+"  %d%%"%roundi(100*game.graphics.SCALE[i])
		var button = setting_button(graphics,label,select_quality.bind(i))
		button.tooltip_text = Loc.t(["그림자와 안개 효과 최소화","근거리 그림자와 기본 안개","전체 그림자와 입체 안개"][i])
		quality_buttons.append(button)
	graphics.add_child(VSeparator.new())
	for fps in game.graphics.LIMITS:
		var label = "%d FPS"%fps if fps else Loc.t("제한 없음")
		limit_buttons.append(setting_button(graphics,label,select_cap.bind(fps)))
	fps_button = setting_button(graphics,"FPS",toggle_counter)
	fps_button.tooltip_text = Loc.t("화면에 초당 프레임 표시")
	add_theme_constant_override("separation",8)
	var groups = HBoxContainer.new()
	groups.add_theme_constant_override("separation",14)
	add_child(groups)
	var display = section(groups,Loc.t("시야와 조작"))
	var audio = section(groups,Loc.t("소리"))
	slider(display,"fov",Loc.t("시야각"),65,95,1)
	slider(display,"sensitivity",Loc.t("마우스 감도"),0.5,2.0,0.05)
	slider(display,"brightness",Loc.t("헤드랜턴 밝기   [L] 켜기 / 끄기"),40,160,5)
	slider(audio,"music",Loc.t("배경 음악"),0,100,5)
	slider(audio,"effects",Loc.t("효과음과 환경음"),0,100,5)
	slider(audio,"echo",Loc.t("동굴 울림"),0,100,5)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",9)
	add_child(grid)
	add_switch(grid,"compact",Loc.t("간결한 화면"),Loc.t("상태창을 줄이고 기본 조작 안내를 숨겨요."))
	add_switch(grid,"mute",Loc.t("전체 음소거"),Loc.t("음량 설정을 유지한 채 모든 소리를 꺼요."))
	add_switch(grid,"reduced",Loc.t("효과 줄이기"),Loc.t("채굴 동작과 파편, 빛의 변화를 줄여요."))
	add_switch(grid,"vsync",Loc.t("수직 동기화"),Loc.t("화면이 가로로 갈라지는 현상을 줄여요."))

func setting_button(row,label,fn):
	var button = game.menu.choice(label,fn,row)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed","disabled"]:
		var bg = game.menu.style({"normal":"23434e","hover":"376675","pressed":"19665a","disabled":"89e9c6"}[state])
		bg.content_margin_left = 9
		bg.content_margin_right = 9
		button.add_theme_stylebox_override(state,bg)
	button.add_theme_color_override("font_disabled_color",Color("102732"))
	return button

func select_quality(i):
	game.graphics.quality = i
	game.graphics.apply(game)
	refresh()

func select_cap(limit):
	game.graphics.limit = limit
	Engine.max_fps = limit
	refresh()

func toggle_counter():
	game.graphics.show_fps = not game.graphics.show_fps
	game.hud.queue_redraw()
	refresh()

func section(parent,title):
	var panel = PanelContainer.new()
	var bg = game.menu.style("0b2530",14)
	bg.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel",bg)
	panel.custom_minimum_size.x = 390
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation",6)
	panel.add_child(list)
	var heading = Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size",19)
	heading.add_theme_color_override("font_color",Color("ffda87"))
	list.add_child(heading)
	return list

func add_switch(parent,key,title,detail):
	var button = preload("res://settings_switch.gd").new()
	button.setup(title,detail)
	parent.add_child(button)
	button.toggled.connect(toggle.bind(key))
	switches[key] = button

func slider(parent,key,text,low,high,step):
	var row = HBoxContainer.new()
	parent.add_child(row)
	var name_label = Label.new()
	name_label.text = text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size",17)
	row.add_child(name_label)
	var bar = HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 26
	bar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(bar)
	for state in ["slider","grabber_area","grabber_area_highlight"]:
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color("345563" if state=="slider" else "65dcb4")
		bg.content_margin_top = 4
		bg.content_margin_bottom = 4
		bg.set_corner_radius_all(4)
		bar.add_theme_stylebox_override(state,bg)
	var result = Label.new()
	result.custom_minimum_size.x = 85
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	result.add_theme_font_size_override("font_size",18)
	result.add_theme_color_override("font_color",Color("79e2c4"))
	row.add_child(result)
	sliders[key] = [bar,result]
	bar.value_changed.connect(change.bind(key))
	if key=="brightness": lamp_label = name_label
	if key=="effects": bar.drag_ended.connect(preview)
	if key=="echo": bar.drag_ended.connect(preview_echo)

func preview_echo(changed):
	if changed and game.atmosphere.blend>0: game.sound.play("rock")

func preview(changed):
	if changed: game.sound.play("find")

func change(value,key):
	match key:
		"brightness":
			game.atmosphere.brightness = roundi(value)
			game.atmosphere.update(0)
		"echo":
			game.sound.echo_level = roundi(value)
			game.atmosphere.update(0)
		"fov": game.camera.fov = value
		"sensitivity": game.sensitivity = value
		"music": game.sound.set_mix(value,game.sound.effects)
		"effects": game.sound.set_mix(game.sound.music,value)
	show_value(key,value)

func show_value(key,value):
	var format = {"brightness":"%d%%","echo":"%d%%","fov":"%d°","sensitivity":Loc.t("%.2f배"),"music":"%d%%","effects":"%d%%"}
	sliders[key][1].text = format[key] % value

func toggle(on,key):
	match key:
		"mute":
			if on!=game.sound.muted: game.sound.toggle()
		"compact": game.hud.compact = on
		"reduced":
			game.tool.reduced = on
			game.hollows.reduce_motion(on)
			game.atmosphere.update(0)
			if on: game.menu.reset_motion()
		"vsync": game.set_vsync(on)
	refresh()

func refresh():
	for i in quality_buttons.size(): quality_buttons[i].disabled = i==game.graphics.quality
	for i in limit_buttons.size(): limit_buttons[i].disabled = game.graphics.LIMITS[i]==game.graphics.limit
	fps_button.text = "FPS  "+Loc.t("켜짐" if game.graphics.show_fps else "꺼짐")
	fps_button.add_theme_color_override("font_color",Color("89e9c6" if game.graphics.show_fps else "c1d2d8"))
	lamp_label.text = game.keys.text(Loc.t("헤드랜턴 밝기   [L] "))+(Loc.t("켜짐") if game.atmosphere.enabled else Loc.t("꺼짐"))
	var data = game.Preferences.capture(game)
	for key in sliders:
		sliders[key][0].set_value_no_signal(data[key])
		show_value(key,data[key])
	game.menu.info.text = Loc.t("전체 음소거 중   ·   음소거를 끄면 설정한 음량으로 재생됩니다.") if game.sound.muted else Loc.t("효과음 슬라이더를 놓으면 미리 들을 수 있어요.")
	for key in switches:
		var on = data["muted" if key=="mute" else key]
		switches[key].set_pressed_no_signal(on)
		switches[key].queue_redraw()
