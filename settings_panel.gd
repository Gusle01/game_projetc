extends VBoxContainer

var game
var sliders = {}
var switches = {}

func setup(owner):
	game = owner
	add_theme_constant_override("separation",10)
	slider("fov","시야각",65,95,1)
	slider("sensitivity","마우스 감도",0.5,2.0,0.05)
	slider("music","배경 음악",0,100,5)
	slider("effects","효과음과 환경음",0,100,5)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",9)
	add_child(row)
	for key in ["mute","compact","vsync","reduced"]:
		var button = Button.new()
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(136,48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",17)
		button.toggled.connect(toggle.bind(key))
		for state in ["normal","hover","pressed","hover_pressed"]:
			var bg = StyleBoxFlat.new()
			bg.set_corner_radius_all(10)
			bg.bg_color = Color({"normal":"244752","hover":"346674","pressed":"197464","hover_pressed":"258677"}[state])
			button.add_theme_stylebox_override(state,bg)
		row.add_child(button)
		switches[key] = button

func slider(key,text,low,high,step):
	var row = HBoxContainer.new()
	row.custom_minimum_size.y = 42
	add_child(row)
	var name_label = Label.new()
	name_label.text = text
	name_label.custom_minimum_size.x = 155
	name_label.add_theme_font_size_override("font_size",18)
	row.add_child(name_label)
	var bar = HSlider.new()
	bar.min_value = low
	bar.max_value = high
	bar.step = step
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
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
	result.add_theme_color_override("font_color",Color("ffda87"))
	row.add_child(result)
	sliders[key] = [bar,result]
	bar.value_changed.connect(change.bind(key))
	if key=="effects": bar.drag_ended.connect(preview)

func preview(changed):
	if changed: game.sound.play("find")

func change(value,key):
	match key:
		"fov": game.camera.fov = value
		"sensitivity": game.sensitivity = value
		"music": game.sound.set_mix(value,game.sound.effects)
		"effects": game.sound.set_mix(game.sound.music,value)
	show_value(key,value)

func show_value(key,value):
	var format = {"fov":"%d°","sensitivity":"%.2f배","music":"%d%%","effects":"%d%%"}
	sliders[key][1].text = format[key] % value

func toggle(on,key):
	match key:
		"mute":
			if on!=game.sound.muted: game.sound.toggle()
		"compact": game.hud.compact = on
		"reduced": game.tool.reduced = on
		"vsync": game.set_vsync(on)
	refresh()

func refresh():
	var data = game.Preferences.capture(game)
	for key in sliders:
		sliders[key][0].set_value_no_signal(data[key])
		show_value(key,data[key])
	var labels = {"mute":"음소거","compact":"간결한 화면","vsync":"수직 동기화","reduced":"효과 줄이기"}
	for key in switches:
		var on = data["muted" if key=="mute" else key]
		switches[key].set_pressed_no_signal(on)
		switches[key].text = labels[key]+("  켬" if on else "  끔")
