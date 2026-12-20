extends Control

const Loc = preload("res://locales.gd")

# The speaker and their words stay separate from prices, inventory and quest actions.
var speaker = Label.new()
var speech = Label.new()
var more = Button.new()
var bond = Button.new()
var portrait = SubViewport.new()
var actor
var game
var current = -1
const ACCENTS = ["ffc764","73dfce","ff9f93","d4b0ff","96caff","ffbc72","93e995","ffc580"]

func _ready():
	custom_minimum_size = Vector2(380,458)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var display = SubViewportContainer.new()
	display.position = Vector2(65,8)
	add_child(display)
	portrait.size = Vector2i(250,207)
	portrait.transparent_bg = true
	portrait.own_world_3d = true
	portrait.msaa_3d = Viewport.MSAA_4X
	display.add_child(portrait)
	var camera = Camera3D.new()
	portrait.add_child(camera)
	camera.position = Vector3(0,1.563,1.22)
	camera.fov = 25
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff3df")
	camera.environment.ambient_light_energy = 0.43
	var light = DirectionalLight3D.new()
	portrait.add_child(light)
	light.rotation_degrees = Vector3(-36,-28,0)
	light.light_energy = 0.82
	var rim = DirectionalLight3D.new()
	portrait.add_child(rim)
	rim.rotation_degrees = Vector3(-21,136,0)
	rim.light_color = Color("b2d3ff")
	rim.light_energy = 0.68
	for label in [speaker,speech]:
		add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",Color("17343a"))
		label.add_theme_font_size_override("font_size",23 if label==speaker else 21)
	speaker.position = Vector2(103,191)
	speaker.size = Vector2(174,45)
	speaker.add_theme_stylebox_override("normal",box("ffca63",20))
	speech.position = Vector2(38,244)
	speech.size = Vector2(304,122)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_constant_override("line_spacing",6)
	add_child(more)
	more.position = Vector2(36,389)
	more.size = Vector2(308,48)
	more.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed"]:
		more.add_theme_stylebox_override(state,box("24545c" if state=="normal" else "337568",12))

	add_child(bond)
	bond.position = Vector2(36,444)
	bond.size = Vector2(308,48)
	bond.add_theme_font_size_override("font_size",18)
	for state in ["normal","hover","pressed"]:
		bond.add_theme_stylebox_override(state,box("8a5032" if state=="normal" else "aa6037",12))
	bond.pressed.connect(open_bond)

func open_bond():
	if current>=0 and current<5: game.social.panel.open(current,current)

func present(id,who,words):
	show()
	speaker.text = who
	more.visible = id<5
	more.text = Loc.t("다른 이야기 듣기")
	bond.visible = game.menu.shop>=0 and id<5
	if bond.visible:
		bond.text = game.keys.text(Loc.t("선물과 부탁  [N]    ·    %s  %d")) % [game.social.RANKS[game.social.rank(id)],game.social.points[id]]
	custom_minimum_size.y = 510 if bond.visible else (458 if more.visible else 395)
	if current!=id:
		current = id
		if actor: actor.queue_free()
		actor = preload("res://character.gd").new()
		portrait.add_child(actor)
		actor.build(id)
		speaker.add_theme_stylebox_override("normal",box(ACCENTS[id],20))
		queue_redraw()
	say(words)

func say(words):
	speech.text = format_line(game.keys.text(words))
	actor.quiet = game.tool.reduced
	actor.speak(0 if actor.quiet else minf(2.8,words.length()*0.06))

func format_line(words):
	if Loc.language!="ko": return words
	# Keep Korean particles attached to the word before them.
	var lines = PackedStringArray()
	var line = ""
	var font = speech.get_theme_font("font")
	for word in words.split(" "):
		var candidate = word if line.is_empty() else line+" "+word
		if line.ends_with(".") or line.ends_with("!") or font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>302:
			lines.append(line)
			line = word
		else:
			line = candidate
	lines.append(line)
	return "\n".join(lines)

func box(tint,radius):
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(tint)
	bg.set_corner_radius_all(radius)
	return bg

func _draw():
	var bg = box("102f39",26)
	bg.set_border_width_all(2)
	bg.border_color = Color(ACCENTS[current]) if current>=0 else Color("65bbac")
	draw_style_box(bg,Rect2(Vector2.ZERO,size))
	draw_circle(Vector2(190,123),103,Color("21545a"))
	draw_circle(Vector2(190,123),85,Color("32736c"))
	var cream = Color("fff4d8")
	draw_colored_polygon(PackedVector2Array([Vector2(80,228),Vector2(74,191),Vector2(117,228)]),cream)
	draw_style_box(box("fff4d8",18),Rect2(16,215,348,160))
