extends CanvasLayer

const Loc = preload("res://locales.gd")

const Goods = preload("res://shop_symbol.gd")
const Offer = preload("res://shop_offer.gd")
const _PEOPLE = ["로이","단비","소미","진 박사","루카"]
static var PEOPLE:
	get: return Loc.group("menu.PEOPLE", _PEOPLE)

const TownLines = preload("res://town_lines.gd")
var close = Button.new()
var options = VBoxContainer.new()
var hour = 12
var minute = 30
var shop = -1
var title_scene = preload("res://title_art.gd").new()
var start = Button.new()
var mine_buttons = []
var center = CenterContainer.new()
var tip = preload("res://item_tip.gd").new()
var dialogue = preload("res://dialogue.gd").new()
var greeting = ""
var alternate = false
var shade = ColorRect.new()
var backdrop = ShaderMaterial.new()
var transition: Tween
var exit_shade = ColorRect.new()
var page = 0
var batches = 1
const PAGE_SIZE = 6
const KEYS = -23
const MAP = -25
const OFFICE = -35
const CERTIFICATES = -36
const LAPIDARY = -37
const CUTTING = -38
const AUCTION = -39
var auction = preload("res://auction_panel.gd").new()
var certificates = preload("res://certificate_panel.gd").new()
const BUILD = -26
const FACILITY = -27
const TRAVEL = -24
const RISK = -22
const LIFE = -21
const REPORT = -20
const TOWN = -19
const SITE = -18
const HELP = -13
const ORDERS = -14
const ASSAY = -28
var assay_panel = preload("res://assay_panel.gd").new()
const DEEP = -15
const CAREER = -32
const ENDING = -33
const ACHIEVEMENTS = -34
var notebook = preload("res://career_panel.gd").new()
const BOOK = -17
var book = preload("res://equipment_book.gd").new()
var card = PanelContainer.new()
const WORKSHOP = -16
var workbench = preload("res://workshop_panel.gd").new()
var previous_page = -5
var help_from_settings = false
var controls_only = false
var field_index = 0
var field_link = Button.new()
var book_link = Button.new()
var book_panel = VBoxContainer.new()
var paused_here = false
var panel = VBoxContainer.new()
var game
var journey = preload("res://journey.gd").new()
var settings = preload("res://settings_panel.gd").new()
var plan = preload("res://crafting_plan.gd").new()
const Palette = preload("res://ui_skin.gd")
var sort_bar = HBoxContainer.new()
var sort_mode = 0
var sale_only = false
var common_only = false
var inventory_grid = GridContainer.new()
var sale_filter
const SORT_NAMES = ["기본 순서","판매액순","수량순","보관 우선"]
var inventory = []
var columns = preload("res://inventory_row.gd").new()
var page_count = 1
var filter_bar = HBoxContainer.new()
var journal_filter = 0
var list_space = Control.new()
var action = Button.new()
var rows = []
var icons = []
var contact = -1
var balance = Label.new()
var title = Label.new()
var info = Label.new()

func style(color, radius=5):
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(color)
	bg.set_corner_radius_all(radius)
	if color is String and color in [Palette.ROW,Palette.HOVER,"245361","347885","197463","319b86","36495a","1d424a","244955"]:
		bg.border_width_top = 1
		bg.border_color = bg.bg_color.lightened(0.23)
		bg.shadow_color = Color("080d10aa")
		bg.shadow_offset = Vector2(0,3)
		bg.shadow_size = 1
	bg.content_margin_left = 20
	bg.content_margin_right = 20
	bg.content_margin_top = 10
	bg.content_margin_bottom = 10
	return bg

func line(node, size, color):
	panel.add_child(node)
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",Color(color))
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

var title_languages

func language_buttons():
	var bar = HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation",6)
	for code in Loc.LANGUAGES:
		var b = Button.new()
		bar.add_child(b)
		b.name = code
		b.text = Loc.LANGUAGES[code]
		b.custom_minimum_size = Vector2(124,42)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size",18)
		b.add_theme_color_override("font_disabled_color",Color("102f39"))
		for state in ["normal","hover","pressed","disabled"]:
			var bg = style({"normal":"183d49","hover":"28606a","disabled":"7ae1c1","pressed":"36767b"}[state],12)
			bg.content_margin_top = 6
			bg.content_margin_bottom = 6
			bg.set_border_width_all(2)
			bg.border_color = Color("16333e" if state=="disabled" else "437580")
			b.add_theme_stylebox_override(state,bg)
		b.pressed.connect(change_language.bind(code))
		b.disabled = code==Loc.language
	return bar

func change_language(code):
	if code==Loc.language or not Loc.LANGUAGES.has(code): return
	Loc.select(code)
	for b in title_languages.get_children(): b.disabled = str(b.name)==code
	title_scene.get_child(1).text = Loc.t("환경 설정")
	title_scene.get_child(2).text = Loc.t("게임 종료")
	columns.refresh_heading()
	settings.setup(game)
	for sign_node in get_tree().get_nodes_in_group("localized_sign"):
		if game.is_ancestor_of(sign_node): sign_node.text = Loc.t(sign_node.get_meta("source"))
	game.lodge.refresh_gallery()
	game.atlas.setup(game)
	game.timer = 0
	game.notice.text = ""
	if game.social.celebrating:
		game.social.banner.text = game.keys.text(game.social.FESTIVALS[game.social.host()]+"   [N]")
	for entry in game.hud.feed.entries: game.hud.feed.refresh_entry(entry)
	game.engraving.remaining = 0
	game.forge.result = ""
	game.hud.slots.queue_redraw()
	game.hud.discovery.queue_redraw()
	refresh()
	if not game.Preferences.save_local(game):
		if shop==-3: show_page(-4)
		info.text = Loc.t("환경 설정을 저장하지 못했어요. 현재 실행 중에만 적용됩니다.")

func _ready():
	game = get_parent()
	var interface = Theme.new()
	interface.set_stylebox("focus","Button",Palette.focus_ring())
	title_scene.theme = interface
	center.theme = interface
	add_child(title_scene)
	title_scene.size = Vector2(1280,720)
	for i in 3:
		var b = start if i==0 else Button.new()
		title_scene.add_child(b)
		b.position = [Vector2(105,452),Vector2(105,535),Vector2(346,535)][i]
		b.size = Vector2(466,66) if i==0 else Vector2(225,65)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.text = [Loc.t("탐험 시작"),Loc.t("환경 설정"),Loc.t("게임 종료")][i]
		b.add_theme_font_size_override("font_size",24 if i==0 else 21)
		b.add_theme_color_override("font_color",Color("1a3035") if i==0 else Color("fff5cd"))
		b.add_theme_color_override("font_hover_color",Color("18303b"))
		b.add_theme_color_override("font_pressed_color",Color("18303b"))
		for state in ["normal","hover","pressed"]:
			var bg = style(("ffc054" if i==0 else "24505e") if state=="normal" else "fff0ae",18)
			bg.set_border_width_all(3)
			bg.border_color = Color("142934" if i==0 else "356371")
			bg.shadow_color = Color("192333")
			bg.shadow_size = 1
			bg.shadow_offset = Vector2(0,5)
			b.add_theme_stylebox_override(state,bg)
		b.pressed.connect([confirm,show_page.bind(-4),exit_game][i])
	title_languages = language_buttons()
	title_scene.add_child(title_languages)
	title_languages.position = Vector2(863,28)
	for i in game.Preferences.MINES.size():
		var slot = Button.new()
		title_scene.add_child(slot)
		mine_buttons.append(slot)
		slot.position = Vector2(175+137*i,637)
		slot.size = Vector2(132,62)
		slot.add_theme_font_size_override("font_size",15)
		slot.add_theme_stylebox_override("normal",style("183645"))
		slot.add_theme_stylebox_override("hover",style("316473"))
		slot.add_theme_stylebox_override("disabled",Palette.accent(style("165447"),Palette.MINT))
		slot.add_theme_color_override("font_disabled_color",Color("afffea"))
		slot.disabled = i==game.mine_index
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.pressed.connect(game.switch_mine.bind(i))
	backdrop.shader = preload("res://menu_backdrop.gdshader")
	shade.color = Color("09172999")
	shade.size = Vector2(1280,720)
	add_child(shade)


	center.minimum_size_changed.connect(fit_menu)
	add_child(center)
	card.custom_minimum_size = Vector2(570,0)
	var frame = style(Palette.PANEL,8)
	frame.set_border_width_all(1)
	frame.border_width_top = 3
	frame.border_color = Color(Palette.LINE)
	frame.shadow_size = 18
	frame.shadow_offset = Vector2(0,6)
	frame.shadow_color = Color("090c0ea0")
	card.add_theme_stylebox_override("panel",frame)
	var layout = HBoxContainer.new()
	layout.add_theme_constant_override("separation",24)
	center.add_child(layout)
	layout.add_child(book_panel)
	book_panel.add_child(book)
	book.setup(self)
	book_panel.add_child(book_link)
	book_panel.hide()
	layout.add_child(journey)
	journey.setup(self)
	journey.hide()
	layout.add_child(workbench.transfer)
	workbench.transfer.hide()
	layout.add_child(plan)
	plan.setup(self)
	plan.hide()
	dialogue.game = game
	layout.add_child(dialogue)
	dialogue.hide()
	dialogue.more.pressed.connect(talk)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(card)
	card.add_child(panel)
	panel.add_theme_constant_override("separation",6)
	line(title,32,"f5fcff")
	line(balance,19,Palette.MINT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(workbench.overview)
	panel.add_child(filter_bar)
	filter_bar.add_theme_constant_override("separation",8)
	for i in 3:
		var filter = choice("",filter_journal.bind(i),filter_bar)
		filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		filter.add_theme_font_size_override("font_size",17)
	panel.add_child(sort_bar)
	sort_bar.add_theme_constant_override("separation",6)
	for i in SORT_NAMES.size():
		var sort_button = choice("",sort_inventory.bind(i),sort_bar)
		sort_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sort_button.add_theme_font_size_override("font_size",16)
	sale_filter = choice("",filter_sale,sort_bar)
	sale_filter.add_theme_font_size_override("font_size",16)
	sale_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sale_filter.toggle_mode = true
	sale_filter.add_theme_stylebox_override("pressed",style("176c62"))
	panel.add_child(columns)
	columns.setup(self,true)
	inventory_grid.columns = 3
	inventory_grid.add_theme_constant_override("h_separation",9)
	inventory_grid.add_theme_constant_override("v_separation",9)
	panel.add_child(inventory_grid)
	for i in PAGE_SIZE:
		var row = preload("res://record_row.gd").new()
		rows.append(row)
		var icon = preload("res://loot_icon.gd").new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icons.append(icon)
		row.add_child(icon)
		line(row,18,"d9ebef")
		row.add_theme_stylebox_override("normal",style("1d424a"))
		var stack = preload("res://inventory_row.gd").new()
		inventory_grid.add_child(stack)
		stack.setup(self)
		inventory.append(stack)
	panel.add_child(list_space)
	panel.add_child(game.atlas)
	game.atlas.hide()
	panel.add_child(settings)
	settings.setup(game)
	line(info,18,Palette.MUTED)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(options)
	options.add_theme_constant_override("separation",10)
	panel.add_child(action)
	action.add_theme_font_size_override("font_size",21)
	action.add_theme_color_override("font_disabled_color",Color("c3d1d8"))
	for state in ["normal","hover","pressed","disabled"]:
		action.add_theme_stylebox_override(state,style({"normal":"197463","hover":"319b86","pressed":"236256","disabled":"36495a"}[state]))
	action.pressed.connect(confirm)
	close.text = Loc.t("돌아가기   [Esc]")
	close.flat = true
	close.add_theme_color_override("font_color",Color(Palette.MUTED))
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.pressed.connect(dismiss)
	var footer = HBoxContainer.new()
	panel.add_child(footer)
	footer.add_child(field_link)
	footer.add_child(close)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for link in [field_link,book_link]:
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.add_theme_color_override("font_color",Color(Palette.MINT))
		link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		link.pressed.connect(return_to_field)
	field_link.flat = true
	book_link.add_theme_stylebox_override("normal",style(Palette.ROW))
	book_link.add_theme_stylebox_override("hover",style(Palette.HOVER))
	add_child(tip)
	hide()

# Korean fallback fonts have different line heights on each platform.
func fit_menu():
	var extent = center.get_combined_minimum_size()
	if extent.x<=0 or extent.y<=0: return
	var factor = minf(1.0,minf(1240.0/extent.x,696.0/extent.y))
	center.size = extent
	center.scale = Vector2.ONE*factor
	center.position = ((shade.size-extent*factor)*0.5).round()

func _exit_tree():
	if paused_here and not game.closing: get_tree().paused = false

func reset_motion():
	if transition: transition.kill()
	exit_shade.hide()
	center.modulate.a = 1
	title_scene.modulate.a = 1
	shade.modulate.a = 1
	backdrop.set_shader_parameter("fade",1.0)

func enter_motion(opening):
	reset_motion()
	if game.tool.reduced: return
	var target = title_scene if shop==-3 else center
	transition = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	transition.tween_property(target,"modulate:a",1.0,0.15).from(0.22)
	if opening and shop!=-3:
		if shade.material:
			transition.tween_property(backdrop,"shader_parameter/fade",1.0,0.15).from(0.15)
		else: transition.tween_property(shade,"modulate:a",1.0,0.15).from(0.15)

func leave_motion():
	reset_motion()
	if game.tool.reduced: return
	# Unpause immediately and fade just the backdrop, without keeping any buttons live.
	exit_shade.material = shade.material
	exit_shade.modulate.a = 1
	exit_shade.show()
	transition = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if exit_shade.material:
		transition.tween_property(backdrop,"shader_parameter/fade",0.0,0.13)
	else: transition.tween_property(exit_shade,"modulate:a",0.0,0.13)
	transition.tween_callback(exit_shade.hide)

func show_page(index):
	dialogue.summary.reset(true)
	sale_only = false
	batches = 1
	game.blasting.cancel()
	game.building.cancel()
	var opening = not visible
	if not get_tree().paused:
		paused_here = true
		get_tree().paused = true
	game.recall = 0
	page = 0
	if index==-2 and shop!=-7: journal_filter = 0
	help_from_settings = index==HELP and visible and shop==-4
	if index==HELP: controls_only = help_from_settings or not game.started
	if index==ORDERS: previous_page = shop
	shop = index
	if index==-8: contact = game.guide.nearby()
	for tag in game.guide.nameplates: tag.visible = index!=-8
	game.pickup_target = null
	game.tool.hide()
	game.notice.hide()
	game.hint.hide()
	game.hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	refresh()
	enter_motion(opening)

# Same order as the nine cells in FieldMenu.IDS.
func field_destination():
	match shop:
		-1: return 0
		BOOK: return 1
		WORKSHOP: return 2
		MAP: return 3
		TRAVEL: return 4
		RISK: return 5
		-2: return 6
		LIFE: return 7 if game.social.panel.origin==-1 else -1
		TOWN,OFFICE: return 8
	return -1

func can_return_to_field():
	if not game.started or field_destination()<0: return false
	if shop==BOOK and (book.confirming or book.etching or book.inspecting): return false
	if shop==TRAVEL and game.travel.confirming: return false
	return true

func update_field_links():
	var available = can_return_to_field()
	field_link.visible = available and shop!=BOOK
	book_link.visible = available and shop==BOOK
	if shop==BOOK:
		# Reserve the footer during confirmation so the action buttons stay put.
		book_panel.custom_minimum_size.y = book.custom_minimum_size.y+book_panel.get_theme_constant("separation")+book_link.get_combined_minimum_size().y
	if available:
		var link = book_link if shop==BOOK else field_link
		link.text = Loc.t("빠른 메뉴")+"   ["+game.keys.key(KEY_F1)+"]"

func return_to_field():
	if not can_return_to_field(): return
	field_index = field_destination()
	show_page(HELP)

func toggle_controls():
	controls_only = not controls_only
	refresh()

func discard_one(kind=-1):
	if kind<0: kind = cheapest()
	if kind<0 or kind in game.Catalog.CHESTS or kind==game.Catalog.SEALED: return
	if game.bag.count(kind)<=game.reserved(kind): return
	var q = drop_grade(kind)
	var tag = game.quality.tag_at(kind,q)
	game.quality.pop_grade(kind,q)
	game.bag.erase(kind)
	var piece = game.deposits.drop(kind,game.player.position+Vector3.UP*0.88,q,tag%3,game.assay.source(tag))
	if tag%game.assay.STRIDE>=3: piece.clean_to(1.0)
	game.SaveData.write(game)
	refresh()
	info.text = Loc.t("%s 1개를 내려놓았습니다") % game.LOOT[kind]

func drop_grade(kind):
	return game.quality.lowest(kind,game.bag.count(kind)-game.reserved(kind))

func cheapest():
	var best = -1
	for kind in game.bag:
		if game.bag.count(kind)>game.reserved(kind) and kind not in game.Catalog.CHESTS and kind!=game.Catalog.SEALED and (best<0 or game.quality.value(kind,drop_grade(kind))<game.quality.value(best,drop_grade(best))): best = kind
	return best

func choice(text,callback,parent=null):
	var b = Button.new()
	(parent if parent!=null else options).add_child(b)
	b.text = text if shop==DEEP else game.keys.text(text)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_stylebox_override("normal",style(Palette.ROW))
	b.add_theme_stylebox_override("hover",style(Palette.HOVER))
	b.add_theme_stylebox_override("pressed",style("19665a"))
	b.add_theme_stylebox_override("disabled",style("192f3a"))
	b.add_theme_color_override("font_disabled_color",Color("adbec5"))
	b.pressed.connect(callback)
	return b

func select_tab(button,selected):
	button.disabled = selected
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if selected else Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("disabled",style(Palette.MINT))
	button.add_theme_color_override("font_disabled_color",Color(Palette.PANEL))

func change(key):
	match key:
		"hour": hour = hour%12+1
		"minute": minute = (minute+15)%60
	refresh()

func talk():
	if shop<0: return
	alternate = not alternate
	dialogue.say(TownLines.aside(game,shop) if alternate else greeting)
	dialogue.more.text = Loc.t("처음 이야기로") if alternate else Loc.t("다른 이야기 듣기")

func clear_options():
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()

func refresh():
	dialogue.summary.reset()
	if action.has_meta("shop_preview"): action.remove_meta("shop_preview")
	# A rapid page change can grow CenterContainer without changing its final minimum.
	fit_menu.call_deferred()
	refresh_content()
	update_field_links()
	if shop!=KEYS and shop!=DEEP:
		for row in rows:
			if row.visible and shop!=HELP: row.text = game.keys.text(row.text)
		for label in [info,balance,close,action]:
			label.text = game.keys.text(label.text)

var field_sample
var scale_panel

func clear_sample():
	if scale_panel:
		scale_panel.get_parent().remove_child(scale_panel)
		scale_panel.queue_free()
		scale_panel = null
	if field_sample:
		field_sample.get_parent().remove_child(field_sample)
		field_sample.queue_free()
		field_sample = null

func examine(kind):
	if shop!=-1 or not game.bag.has(kind): return
	tip.clear()
	clear_sample()
	plan.hide()
	field_sample = preload("res://field_sample.gd").new()
	var layout = plan.get_parent()
	layout.add_child(field_sample)
	layout.move_child(field_sample,plan.get_index()+1)
	field_sample.open(self,kind)

func refresh_content():
	clear_sample()
	tip.clear()
	clear_options()
	var offer = action.get_node_or_null("Offer")
	if offer:
		action.remove_child(offer)
		offer.queue_free()
	action.custom_minimum_size.y = 0
	action.disabled = false
	action.tooltip_text = ""
	action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	page_count = 1
	columns.hide()
	inventory_grid.visible = shop in [-1,0] and not game.bag.is_empty()
	sort_bar.visible = shop in [-1,0] and not game.bag.is_empty()
	if sort_bar.visible:
		sale_filter.set_pressed_no_signal(sale_only)
		sale_filter.text = Loc.t("전체 보기") if sale_only else Loc.t("판매 가능만")
		for i in SORT_NAMES.size():
			var sort_button = sort_bar.get_child(i)
			sort_button.text = Loc.t(SORT_NAMES[i])
			select_tab(sort_button,sort_mode==i)
	list_space.hide()
	filter_bar.visible = shop==-2
	workbench.transfer.visible = shop==WORKSHOP and workbench.tab==2 and game.workshop.surface() and game.workshop.freight>0
	workbench.overview.visible = shop==WORKSHOP and workbench.tab==0
	card.custom_minimum_size.x = 728 if shop==-1 else (640 if shop>=0 else 570)
	if shop in [-2,-7,-5,ORDERS]: card.custom_minimum_size.x = 690
	if shop in [WORKSHOP,TOWN,REPORT,LIFE,RISK,TRAVEL,KEYS,HELP,MAP,BUILD,FACILITY,OFFICE]: card.custom_minimum_size.x = 760
	panel.add_theme_constant_override("separation",4 if shop in [0,-2] else 6)
	options.add_theme_constant_override("separation",6 if shop in [0,-2,WORKSHOP] else 10)
	card.visible = shop!=BOOK
	book_panel.visible = shop==BOOK
	book.visible = shop==BOOK
	for icon in icons: icon.set_kind(-1)
	for row in rows:
		row.hide()
		row.reset()
		row.add_theme_color_override("font_color",Color("def1f3"))
	dialogue.visible = shop>=0 or shop in [-8,ORDERS]
	shade.material = backdrop if dialogue.visible or shop in [-1,-2,-4,-5,-7,BOOK,WORKSHOP,SITE,TOWN,REPORT,LIFE,RISK,TRAVEL,KEYS,HELP,MAP,BUILD,FACILITY,OFFICE] else null
	alternate = false
	close.text = Loc.t("대화 마치기   [Esc]") if dialogue.visible else Loc.t("돌아가기   [Esc]")
	close.visible = shop!=-3
	action.disabled = false
	for stack in inventory: stack.hide()
	journey.visible = shop in [-2,-7]
	if journey.visible: journey.refresh()
	game.atlas.visible = shop==MAP
	settings.visible = shop==-4
	plan.visible = shop==-1
	if plan.visible: plan.refresh()
	action.show()
	info.text = ""
	balance.text = ""
	title.add_theme_color_override("font_color",Color("f5fcff"))
	title.add_theme_font_size_override("font_size",44 if shop==-3 else 32)
	title_scene.visible = shop==-3
	var mill = game.refinery.art.showpiece
	center.visible = shop!=-3 and (not mill or mill.stage<0)
	shade.visible = center.visible
	if shop==-3:
		title_scene.present(game)
		for i in mine_buttons.size():
			var exists = (game.resumed or game.unreadable) if i==game.mine_index else game.SaveData.exists(game.Preferences.MINES[i])
			if i==0 and not exists:
				for version in range(2,8):
					if game.SaveData.exists("user://yard_v%d.save" % version): exists = true
			mine_buttons[i].text = ("●  " if exists else "○  ")+Loc.t("광산 %d") % (i+1)
			var description = Loc.t("저장됨") if exists else Loc.t("빈 슬롯")
			if i==game.mine_index:
				if game.unreadable: description = Loc.t("읽기 오류")
				elif game.resumed: description = "%.1f m"%game.progress.record
				else: description = Loc.t("새 탐험")
			mine_buttons[i].text += "\n"+description
			mine_buttons[i].tooltip_text = Loc.t("저장된 광산 불러오기") if exists else Loc.t("빈 광산에서 새 탐험 시작")
		start.disabled = game.unreadable
		start.text = Loc.t("이어서 탐험하기    [Enter]") if game.resumed else Loc.t("탐험 시작    [Enter]")
		return
	if shop in [CAREER,ENDING,ACHIEVEMENTS]:
		action.hide()
		card.custom_minimum_size.x = 760
		shade.material = backdrop
		notebook.draw(self)
		return
	if shop==BOOK:
		action.hide()
		book.refresh()
		return
	if shop==AUCTION:
		auction.draw(self)
		return
	if shop==ASSAY:
		card.custom_minimum_size.x = 820
		shade.material = backdrop
		assay_panel.draw(self)
		return
	if shop==WORKSHOP:
		workbench.draw()
		return
	if shop in [MAP,BUILD,FACILITY]:
		action.hide()
		if shop==MAP: game.atlas.panel(self)
		elif shop==BUILD: game.building.panel(self)
		else: game.building.manage(self)
		return
	if shop==KEYS:
		action.hide()
		game.keys.draw(self)
		return
	if shop==TRAVEL:
		action.hide()
		game.travel.panel(self)
		return
	if shop==RISK:
		action.hide()
		game.risk.panel(self)
		return
	if shop==LIFE:
		action.hide()
		game.social.panel.draw(self)
		return
	if shop==REPORT:
		action.hide()
		game.trail.report(self)
		return
	if shop==OFFICE:
		action.hide()
		game.office.panel(self)
		return
	if shop==TOWN:
		action.hide()
		game.town.panel(self)
		return
	if shop==SITE:
		game.sites.panel(self)
		return
	if shop==DEEP:
		action.hide()
		game.expedition.deep.panel(self)
		return
	if shop==ORDERS:
		order_board()
		return
	if shop==HELP:
		game.keys.help(self)
		action.hide()
		close.text = Loc.t("설정으로   [Esc]") if help_from_settings else Loc.t("탐험으로   [F1 / Esc]")
		return
	if shop<=-9:
		house_page()
		return
	if shop==-4:
		title.text = Loc.t("환경 설정")
		balance.text = Loc.t("3D 해상도와 프레임 제한은 즉시 적용됩니다.")
		settings.refresh()
		var links = HBoxContainer.new()
		links.add_theme_constant_override("separation",12)
		options.add_child(links)
		choice(Loc.t("키 설정"),game.keys.open.bind(self),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice(Loc.t("조작법   [F1]"),show_page.bind(HELP),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if game.started:
			var exit = choice(Loc.t("저장 후 종료"),exit_game,links)
			exit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			exit.add_theme_color_override("font_color",Color("ffd6bd"))
			exit.add_theme_stylebox_override("normal",style("513e40"))
			exit.add_theme_stylebox_override("hover",style("80504c"))
		action.text = Loc.t("돌아가기   [Esc]")
		close.hide()
		return
	if shop==-5:
		title.text = Loc.t("멈춘 시계")
		var steps = [Loc.t("%dm 비취 동굴에서 황동 열쇠 찾기") % game.expedition.depth(0),Loc.t("%dm 시계의 방에서 태양 나침반 찾기") % game.expedition.depth(1),Loc.t("%dm 멈춘 시계 앞에서 E로 시간 맞추기") % game.expedition.depth(1),Loc.t("마을 연구소에서 진 박사에게 보상 받기")]
		var done = [game.discovered.has(6),game.discovered.has(7),game.solved,game.rewarded]
		var current = done.find(false)
		balance.text = Loc.t("연구소 의뢰   %d / 4     ·     보상   태양 드릴") % done.count(true)
		for i in 4:
			var state = Loc.t("완료") if done[i] else (Loc.t("다음 목표") if current==i else Loc.t("남은 목표"))
			var color = "78e5c0" if done[i] else ("ffda83" if i==current else "b3cbd0")
			rows[i].present(steps[i],"",state,color,str(i+1),"quest")
		if game.rewarded: info.text = Loc.t("태양 드릴 획득 완료   ·   4번 키로 장착하세요.")
		elif game.solved: info.text = Loc.t("연구소에서 ‘태양 드릴 받기’를 누르세요.")
		elif done[0]: info.text = Loc.t("황동 열쇠의 각인    ·    세 시 정각에 문이 열린다")
		else: info.text = Loc.t("동굴의 금빛 상자를 여세요. 보물을 팔아도 기록은 남아요.")
		var o = game.orders
		var task = choice("",show_page.bind(ORDERS))
		var title_line = Loc.t("마을 납품 의뢰") if o.active<0 else o.JOBS[o.active][0]
		var description = Loc.t("주문 두 건 중 하나를 선택하세요.") if o.active<0 else o.requirements(o.active)
		var reward = Loc.t("의뢰 보기  →") if o.active<0 else game.hud.money(o.price(o.active))
		var progress = Loc.t("완료 %d건") % o.completed if o.active<0 else (Loc.t("납품 준비 완료") if o.ready() else Loc.t("재료 수집 중"))
		Offer.new().summary(task,game,title_line,description,reward,progress)
		if game.sites.sites.has(game.sites.CABIN):
			var note = Loc.t("광부의 일기   ·   ")+game.sites.objective()
			if game.sites.done.has(game.sites.DIARY) and not game.sites.done.has(game.sites.SAFE):
				note += "\n"+game.sites.clue()
			var label = Label.new()
			options.add_child(label)
			label.text = note
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_color_override("font_color",Color("ffda83"))
			label.add_theme_font_size_override("font_size",17)
		action.hide()
		return
	if shop==-8:
		action.hide()
		var guide = game.guide
		title.text = Loc.t("발굴 의뢰")
		balance.text = game.expedition.NAMES[contact+2]
		var words = guide.REQUESTS[contact]
		if guide.completed.has(contact):
			words = Loc.t("도와줘서 고마워! 다음 탐험도 조심해.")
			title.text = Loc.t("의뢰 완료")
			info.text = Loc.t("받은 보상   ·   ")+guide.reward_text(contact)
		elif not game.discovered.has(26+contact):
			info.text = Loc.t("금빛 상자에서 %s 찾기") % game.LOOT[26+contact]
		else:
			words = guide.LINES[contact]
			title.text = Loc.t("보상 선택")
			info.text = Loc.t("둘 중 하나를 선택하세요")
			choice(Loc.t("발굴 수당   +%d원") % (400+250*contact),help_local.bind(false))
			choice(Loc.t("체력 완전 회복과 빵 4개"),help_local.bind(true))
		dialogue.present(contact+5,guide.NAMES[contact],words)
		return
	if shop==-7:
		title.text = Loc.t("탐험 사건    %d / 10") % game.progress.events.size()
		balance.text = Loc.t("최고 깊이   %.1fm     ·     유물 감정   %d회") % [game.progress.record,game.progress.appraisals]
		for j in PAGE_SIZE:
			var i = page*PAGE_SIZE+j
			if i>=10: break
			rows[j].show()
			rows[j].text = "%dm    %s" % [game.progress.DEPTHS[i],game.progress.event_text(i)]
		reserve_rows(PAGE_SIZE)
		pager(2)
		choice(Loc.t("발견 도감"),show_page.bind(-2))
		action.hide()
		return
	if shop==-6:
		title.text = Loc.t("멈춘 시계")
		balance.text = Loc.t("시침과 분침을 조절하세요")
		var face = preload("res://clock_face.gd").new()
		face.hour = hour
		face.minute = minute
		face.custom_minimum_size.y = 196
		options.add_child(face)
		choice(Loc.t("시침     %02d시    +") % hour,change.bind("hour"))
		choice(Loc.t("분침     %02d분    +") % minute,change.bind("minute"))
		action.text = Loc.t("시계 작동")
		info.text = Loc.t("황동 열쇠의 각인을 떠올려 보세요.")
		if game.solved:
			info.text = Loc.t("시계가 다시 움직이고 있습니다.")
			action.hide()
		return
	action.visible = shop!=-2
	if shop==-2:
		title.text = Loc.t("발견 도감")
		var found = game.discovered.size()
		var total = game.LOOT.size()
		balance.text = Loc.t("수집률 %d%%    ·    발견 기록은 판매 후에도 남아요") % roundi(100.0*found/total)
		var record = game.quality.record
		if not record.is_empty():
			var k = record[0]
			var q = record[1]
			balance.text = "%d / %d   ·   %s   %s %s   %s" % [found,total,Loc.t("최고가"),game.quality.label(q),game.LOOT[k],game.hud.money(game.quality.value(k,q))]
		for i in 3:
			var filter = filter_bar.get_child(i)
			filter.text = [Loc.t("전체"),Loc.t("발견"),Loc.t("미발견")][i]+"   "+str([total,found,total-found][i])
			select_tab(filter,i==journal_filter)
		list_items(true)
		var links = HBoxContainer.new()
		links.add_theme_constant_override("separation",8)
		options.add_child(links)
		choice(Loc.t("탐험 사건과 기록"),show_page.bind(-7),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice(Loc.t("장비 도감과 강화"),book.open.bind(game.equipped),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice(Loc.t("광부 수첩"),show_page.bind(CAREER),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = Loc.t("동굴 %d / 10      상자 %d / 10      사건 %d / 10") % [game.expedition.visited.size(),game.expedition.opened.size(),game.progress.events.size()]
		return
	title.text = Loc.t("탐험 가방")
	if shop>=0:
		title.text = game.SHOPS[shop]
		greeting = Loc.t("일반 품목만 매입할게. 좋은 광석은 남겨 둘게.") if common_mode() else TownLines.greeting(game,shop)
		dialogue.present(shop,PEOPLE[shop],greeting)
		if shop>0:
			shop_page()
			return
	var gross = 0
	if shop in [0,-1]:
		list_items(false)
		var kept = []
		gross = game.total(kept,common_mode())
		var reserved = kept.size()
		if shop==0 and gross>0:
			dialogue.summary.bind_offer(action,Loc.t("판매"),Loc.t("판매 %d개   ·   보관 %d개") % [game.bag.size()-reserved,reserved],game.cash,game.cash+maxi(0,gross-game.travel.debt),true)
		balance.text = Loc.t("소지금  %s     ·     가방  %d / %d     ·     판매 %d개     ·     보관 %d개") % [game.hud.money(game.cash),game.bag.size(),game.capacity,game.bag.size()-reserved,reserved]
		if not game.bag.is_empty(): columns.display(-1)
		if game.bag.is_empty():
			rows[0].show()
			rows[0].text = Loc.t("가방이 비었어요. 파낸 광물을 조준하고 F를 누르세요.")
	if shop==0:
		var actions = HBoxContainer.new()
		actions.add_theme_constant_override("separation",8)
		options.add_child(actions)
		choice(order_label(),show_page.bind(ORDERS),actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice(Loc.t("광석 감정 · 선별"),assay_panel.open.bind(self),actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if game.bag.has(game.Catalog.SEALED):
			var appraisal = choice(Loc.t("유물 1개 감정   ·   80원"),appraise,actions)
			appraisal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			appraisal.disabled = game.cash<80
			dialogue.summary.bind_offer(appraisal,appraisal.text,"",game.cash,game.cash-80)
		choice(Loc.t("보석 경매"),auction.open.bind(self),actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if shop==0 and not game.workshop.cargo.is_empty():
		choice(Loc.t("창고 물건 확인   ·   %d개   /   %d원") % [game.workshop.cargo.size(),game.workshop.quote()],workbench.open.bind(self,2))
	if shop==0:
		info.text = Loc.t("판매할 물건이 없습니다") if game.bag.is_empty() else ""
		if gross>0 and (game.travel.debt>0 or game.social.premium()>0):
			info.text = Loc.t("정산 내역")
		if gross==0 and not game.bag.is_empty():
			info.text = Loc.t("판매할 일반 품목이 없어요. 희귀 품목과 고품질 광석은 남겨 둡니다." if common_only else "모두 보관 중   ·   Tab 제작 목표   /   Q 납품 의뢰")
		if not common_only and game.bag.has(game.Catalog.SEALED) and not game.held.has(game.Catalog.SEALED):
			info.text = Loc.t("미감정 유물은 개당 100원에 팔립니다.")
	if shop==0 and not game.workshop.cargo.is_empty() and not game.bag.has(game.Catalog.SEALED):
		info.text = Loc.t("가방과 창고는 따로 판매해요.")
	if shop==-1:
		var links = HBoxContainer.new()
		options.add_child(links)
		choice(Loc.t("탐험 준비"),game.travel.open.bind(0,true),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice(Loc.t("창고 관리"),workbench.open.bind(self,2),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = Loc.t("체력 %d / %d     ·     빵 %d개     ·     실수령액 %s") % [game.stamina,game.maximum,game.bread,game.hud.money(maxi(0,gross-game.travel.debt))]
	if shop in [-1,0] and game.social.premium()>0 and gross>0:
		info.text += Loc.t("   ·   매입 보너스 %d%% 포함") % game.social.premium()
	if shop==0 and game.travel.debt>0:
		info.text += Loc.t("   ·   구조비 −%d원") % mini(gross,game.travel.debt)
	var sale_key = "[Enter]" if game.keys.code_for(KEY_E)<0 else "[E]"
	action.text = sale_key+"   "+game.sale_offer(common_mode()) if shop==0 else Loc.t("빵 먹기   ·   체력 +60")
	if shop==-1:
		if game.stamina>=game.maximum: action.text = Loc.t("체력이 가득 찼어요")
		elif game.bread==0: action.text = Loc.t("먹을 빵이 없어요   ·   빵집에서 구매")
	action.disabled = (shop == 0 and gross==0) or (shop==-1 and (game.bread==0 or game.stamina>=game.maximum))

func steel_shortcut():
	return shop==1 and not game.steel and not game.drill and game.cash>=game.guide.steel_price() and game.cash<game.social.price(1,game.PRICES.drill)

func shortcut():
	if steel_shortcut(): steel()
	else: confirm()

func select_quantity(n):
	if n not in game.SHOP_BATCHES: return
	batches = n
	refresh()

func quantity_row(label):
	var row = HBoxContainer.new()
	row.name = "Quantity"
	row.add_theme_constant_override("separation",8)
	options.add_child(row)
	var caption = Label.new()
	caption.text = label
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_theme_color_override("font_color",Color("a9d4d4"))
	row.add_child(caption)
	for n in game.SHOP_BATCHES:
		var b = choice("× %d" % n,select_quantity.bind(n),row)
		b.custom_minimum_size.x = 94
		select_tab(b,batches==n)

func transaction(label,callback):
	var before = game.cash
	callback.call()
	if before!=game.cash: dialogue.summary.record(label,"",before,game.cash)

func supply_button(row,label,owned,count,cost,callback,symbol):
	var detail = "%d → %d" % [owned,owned+count]
	var b = choice(label+"  "+detail+"\n"+game.hud.money(cost),transaction.bind(label+"  ×%d" % count,callback),row)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",15)
	for state in ["normal","hover","pressed","disabled"]:
		b.get_theme_stylebox(state).content_margin_left = 43
	Goods.attach(b,symbol,Vector2(23,30)).scale = Vector2.ONE*0.78
	dialogue.summary.bind_offer(b,label,detail,game.cash,game.cash-cost)
	b.disabled = game.cash<cost
	if b.disabled: b.add_theme_color_override("font_disabled_color",Color("ffb19f"))

func shop_page():
	var g = game
	var cash = g.hud.money(g.cash)
	balance.text = Loc.t("소지금  ")+cash
	if g.social.rank(shop)>0: balance.text += Loc.t("   ·   단골 할인 %d%%") % (g.social.rank(shop)*5)
	match shop:
		1:
			balance.text += Loc.t("     ·     사용 중  ")+g.engraving.title(g.equipped)
			var nav = HBoxContainer.new()
			nav.add_theme_constant_override("separation",10)
			options.add_child(nav)
			choice(Loc.t("장비 도감과 강화   [K]"),book.open.bind(g.equipped),nav).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice(Loc.t("공용 능력 강화"),book.open.bind(4),nav).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if not g.steel:
				var offer = choice("",steel)
				Offer.new().attach(offer,g,Loc.t("강철 곡괭이"),tool_stats(1),g.guide.steel_price(),1,steel_shortcut())
				if steel_shortcut(): offer.add_theme_stylebox_override("normal",style("197463"))
			Offer.new().attach(choice("",transaction.bind(Loc.t("폭약 %d개") % batches,g.blasting.buy.bind(batches))),g,Loc.t("폭약 %d개") % batches,Loc.t("폭약 %d → %d개   ·   X 범위 확인") % [g.blasting.stock,g.blasting.stock+batches],g.blasting.bundle_cost(batches),Goods.BLAST)
			var supplies = HBoxContainer.new()
			supplies.add_theme_constant_override("separation",8)
			options.add_child(supplies)
			supply_button(supplies,Loc.t("사다리"),g.travel.stock,batches,g.travel.supply_cost(false,batches),g.travel.buy.bind(false,batches),Goods.LADDER)
			supply_button(supplies,Loc.t("귀환석"),g.travel.stones,batches,g.travel.supply_cost(true,batches),g.travel.buy.bind(true,batches),Goods.STONE)
			supply_button(supplies,Loc.t("목재"),g.building.wood,5*batches,g.building.wood_cost(batches),g.building.buy.bind(batches),Goods.WOOD)
			var extra = g.travel.prep.row(self)
			supply_button(extra,Loc.t("강화 귀환석")+" 2s",g.travel.swift,batches,g.store_cost(1,800,batches),g.travel.purchase.bind(0,batches),Goods.SWIFT)
			var plan_cost = g.store_cost(1,5000,1)
			var plan_button = g.travel.prep.button(self,extra,Loc.t("귀환석 설계도")+"  ·  "+(Loc.t("완성") if g.travel.blueprint else g.hud.money(plan_cost)),transaction.bind(Loc.t("귀환석 설계도"),g.travel.purchase.bind(1)))
			Goods.attach(plan_button,Goods.PLAN,Vector2(23,30)).scale = Vector2.ONE*0.78
			if not g.travel.blueprint: dialogue.summary.bind_offer(plan_button,Loc.t("귀환석 설계도"),Loc.t("집에서 일반·강화 귀환석 제작"),g.cash,g.cash-plan_cost)
			plan_button.disabled = g.travel.blueprint or g.cash<plan_cost
			if g.travel.blueprint: plan_button.tooltip_text = Loc.t("집에서 일반·강화 귀환석 제작")
			quantity_row(Loc.t("소모품 구매 수량"))
			if not g.drill:
				Offer.new().attach(action,g,Loc.t("전동 드릴"),tool_stats(2),g.social.price(1,g.PRICES.drill),2,not steel_shortcut())
			elif g.capacity<20:
				Offer.new().attach(action,g,Loc.t("가방 확장"),Loc.t("용량  %d칸  →  %d칸") % [g.capacity,g.capacity+10],g.social.price(1,g.PRICES.bag),Goods.BAG,true)
			else:
				Offer.new().attach(action,g,Loc.t("가방 확장"),Loc.t("현재 용량  %d칸") % g.capacity,0,Goods.BAG,false,Loc.t("최대 용량"))
			info.text = Loc.t("도구를 구매하면 바로 장착합니다.") if not g.steel or not g.drill else Loc.t("도감에서 장비를 교체하거나 강화할 수 있어요.")
		2:
			balance.text += Loc.t("     ·     빵 %d개     ·     체력 %d / %d") % [g.bread,g.stamina,g.maximum]
			quantity_row(Loc.t("구매 수량"))
			var count = batches*(2 if g.lodge.expanded.has(2) else 1)
			Offer.new().attach(action,g,Loc.t("빵 %d개 구매") % count,Loc.t("빵 %d → %d개   ·   한 개당 체력 +60") % [g.bread,g.bread+count],g.store_cost(2,g.PRICES.bread,batches),Goods.BREAD,true)
			info.text = Loc.t("탐험 중 B를 누르면 빵을 하나 먹어요.")
		3:
			balance.text += Loc.t("     ·     최대 체력 %d") % g.maximum
			choice(Loc.t("의뢰 기록 보기"),show_page.bind(-5))
			if g.solved and not g.rewarded: choice(Loc.t("태양 드릴 받기"),claim_reward)
			var p = g.progress
			for i in range(3,6):
				var level = p.levels[i]
				var done = level>=p.MAX_LEVEL
				var label = p.LABELS[i]+"   Lv.%d" % level
				if not done: label += "  →  %d" % (level+1)
				Offer.new().attach(choice("",upgrade.bind(i)),g,label,p.EFFECTS[i],0 if done else g.social.price(3,p.COST[i]*(level+1)),Goods.LUCK+i-3,false,Loc.t("최고 단계") if done else "")
			var boost = 30 if g.lodge.expanded.has(3) else 20
			Offer.new().attach(action,g,Loc.t("최대 체력 +%d") % boost,Loc.t("체력 한도  %d  →  %d") % [g.maximum,g.maximum+boost],g.social.price(3,g.PRICES.stamina),Goods.HEALTH,true)
			info.text = Loc.t("연구소에서 올린 능력은 장비를 바꿔도 유지됩니다.")
		4: g.travel.prep.shop(g.travel,self)

func tool_stats(i):
	return game.Rules.description(i)

func confirm():
	if shop==ASSAY:
		assay_panel.confirm(self)
		return
	if not action.visible or action.disabled: return
	if shop==-3:
		if game.unreadable: return
		game.started = true
		if not game.tool.reduced:
			game.tool.draw_time = 0.54
			game.tool.animate(0,0,0)
		if game==get_tree().current_scene: game.steam.start(game.career)
		dismiss()
		return
	if shop==-4:
		dismiss()
		return
	if shop==SITE:
		game.sites.claim()
		return
	if shop==-6:
		game.expedition.solve(hour,minute)
		refresh()
		info.text = game.notice.text
		return
	if shop==-1:
		game.eat()
		refresh()
	else:
		var before = game.cash
		var items = game.bag.size()
		var offer = action.get_node_or_null("Offer")
		var label = offer.title if offer else Loc.t("판매")
		game.trade(shop,batches if shop==2 else 1,common_mode())
		if shop!=4: refresh()
		if shop==0 and items>game.bag.size():
			dialogue.summary.record(label,Loc.t("판매 %d개   ·   보관 %d개") % [items-game.bag.size(),game.bag.size()],before,game.cash)
		elif before!=game.cash:
			dialogue.summary.record(label,"",before,game.cash)
		if shop==4: return
	info.text = game.notice.text
	if shop==0 and game.guide.learning():
		var gap = game.guide.steel_price()-game.cash
		info.text += "   ·   "+(Loc.t("강철 곡괭이까지 %s") % game.hud.money(gap) if gap>0 else Loc.t("오른쪽 철물점에서 장비 구매 가능"))

func steel():
	transaction(Loc.t("강철 곡괭이"),game.buy_steel)
	refresh()
	info.text = game.notice.text

func claim_reward():
	game.claim()
	refresh()
	info.text = game.notice.text

func exit_game():
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)

func dismiss():
	if shop==AUCTION:
		show_page(0)
		return
	if shop in [LAPIDARY,CUTTING]:
		show_page(CERTIFICATES)
		return
	if shop==CERTIFICATES:
		show_page(-9)
		return
	if shop==ASSAY:
		if assay_panel.manual:
			assay_panel.set_manual(self,false)
			return
		show_page(0)
		return
	if shop==TRAVEL:
		if game.travel.confirming:
			game.travel.confirming = false
			refresh()
			return
		if game.travel.from_bag:
			game.travel.from_bag = false
			show_page(-1)
			return
	if shop==KEYS:
		if game.keys.waiting: game.keys.select(0)
		else: show_page(-4)
		return
	if shop==LIFE and game.social.panel.origin!=-1:
		show_page(game.social.panel.origin)
		return
	if shop==ORDERS:
		show_page(previous_page)
		return
	if shop==HELP and help_from_settings:
		show_page(-4)
		return
	if shop==-4 and not game.Preferences.save_local(game):
		info.text = Loc.t("환경 설정을 저장하지 못했어요. 현재 실행 중에만 적용됩니다.")
	if not game.started:
		show_page(-3)
		return
	if shop==-4: game.SaveData.write(game)
	for tag in game.guide.nameplates: tag.show()
	if paused_here:
		get_tree().paused = false
		paused_here = false
	clear_sample()
	game.block_mouse = game.keys.down(game.keys.DIG)
	game.recall_latched = game.keys.down(KEY_R)
	game.tool.visible = not game.lodge.inside and not game.rail.driver.line
	game.notice.show()
	game.hint.show()
	game.hud.show()
	tip.clear()
	hide()
	leave_motion()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.cooldown = max(game.cooldown,0.25)

func filter_journal(index):
	journal_filter = index
	page = 0
	refresh()

func common_mode():
	return shop==0 and common_only

func toggle_common():
	common_only = not common_only
	page = 0
	refresh()

func filter_sale():
	sale_only = not sale_only
	page = 0
	refresh()

func sort_inventory(mode):
	sort_mode = mode
	page = 0
	refresh()

func order_stacks(ids):
	# Sort the view only. Stacks may contain protected units of different grades.
	var scores = {}
	for k in ids:
		var count = game.bag.count(k)
		var reserved = game.sale_kept(k,common_mode())
		match sort_mode:
			1: scores[k] = game.sale_value(k,count-reserved,common_mode())
			2: scores[k] = count
			3: scores[k] = reserved
	ids.sort_custom(func(a,b): return scores[a]>scores[b] if scores[a]!=scores[b] else a<b)

func list_items(journal):
	var ids = []
	for kind in game.LOOT.size():
		if journal:
			if journal_filter==1 and not game.discovered.has(kind): continue
			if journal_filter==2 and game.discovered.has(kind): continue
			ids.append(kind)
		elif game.bag.has(kind):
			if sale_only and game.sale_kept(kind,common_mode())>=game.bag.count(kind): continue
			ids.append(kind)
	if sale_only and ids.is_empty() and not journal and not game.bag.is_empty():
		rows[0].show()
		rows[0].text = Loc.t("판매 가능한 품목이 없어요. 전체 보기에서 보관 상태를 확인하세요.")
	if not journal:
		if sort_mode: order_stacks(ids)
		elif not game.favorites.is_empty():
			ids = ids.filter(func(k): return game.favorites.has(k))+ids.filter(func(k): return not game.favorites.has(k))
	if journal and ids.is_empty():
		rows[0].show()
		rows[0].custom_minimum_size.y = 48
		rows[0].text = Loc.t("모든 발견물을 수집했어요!") if journal_filter==2 else Loc.t("광물을 조준하고 F로 주우면 도감에 등록됩니다.")
	var pages = maxi(1,ceili(ids.size()/float(PAGE_SIZE)))
	page = mini(page,pages-1)
	for j in PAGE_SIZE:
		var offset = page*PAGE_SIZE+j
		if offset>=ids.size():
			if not journal and pages>1: inventory[j].display(-1)
			continue
		var kind = ids[offset]
		if not journal:
			inventory[j].display(kind)
			continue
		var row = rows[j]
		row.show()
		if not game.discovered.has(kind):
			row.present(Loc.t("미발견"),game.Catalog.hint(kind,game.expedition),"#%02d" % (kind+1),"a8c2c8","?")
			continue
		icons[j].set_kind(kind)
		var tier = game.Catalog.TIERS[kind]
		if kind in game.quality.MINERALS and game.quality.best.has(kind):
			var q = game.quality.best[kind]
			row.present(game.LOOT[kind],game.Catalog.hint(kind,game.expedition),game.quality.label(q)+"   "+game.hud.money(game.quality.value(kind,q)),game.quality.COLORS[q])
		else:
			row.present(game.LOOT[kind],game.Catalog.hint(kind,game.expedition),game.Catalog.LABELS[tier]+"   "+game.hud.money(game.VALUES[kind]),game.Catalog.TINTS[tier])
	if journal: reserve_rows(PAGE_SIZE)
	if journal or pages>1: pager(pages)

# Keep page buttons in place when the final page contains fewer entries.
func reserve_rows(count):
	var shown = 0
	for row in rows:
		if row.visible: shown += 1
	if shown==0 or shown>=count: return
	var gap = panel.get_theme_constant("separation")
	list_space.custom_minimum_size.y = (count-shown)*(rows[0].get_combined_minimum_size().y+gap)-gap
	list_space.show()

func pager(pages):
	page_count = pages
	var nav = HBoxContainer.new()
	nav.add_theme_constant_override("separation",12)
	options.add_child(nav)
	for direction in [-1,1]:
		var b = choice(Loc.t("←   이전") if direction<0 else Loc.t("다음   →"),turn_page.bind(pages,direction),nav)
		b.disabled = pages==1
		b.tooltip_text = Loc.t("키보드 ← → 로도 페이지를 넘길 수 있어요.") if pages>1 else ""
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if direction<0:
			var count = Label.new()
			count.text = "  %d / %d  " % [page+1,pages]
			count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			nav.add_child(count)

func turn_page(pages,direction=1):
	page = posmod(page+direction,pages)
	refresh()

func upgrade(i):
	transaction(game.progress.LABELS[i]+"  Lv.%d" % (game.progress.levels[i]+1),game.progress.upgrade.bind(i))
	refresh()
	info.text = game.notice.text

func appraise():
	transaction(Loc.t("유물 1개 감정   ·   80원"),game.progress.appraise)
	refresh()
	info.text = game.notice.text


func help_local(supplies):
	game.guide.choose(contact,supplies)
	refresh()

func house_page():
	var h = game.lodge
	action.hide()
	balance.text = Loc.t("소지금 %d원     ·     비밀 상자 %d / 12") % [game.cash,h.opened.size()]
	match shop:
		-9:
			title.text = Loc.t("내 집   ·   발굴 박물관")
			choice(Loc.t("두더지 토리   ·   ")+(Loc.t("집에서 쉬기") if h.following else Loc.t("함께 탐험하기")),house_do.bind(h.befriend))
			choice(Loc.t("제작대   ·   탐지기와 장갑"),show_page.bind(-10))
			var rooms = HBoxContainer.new()
			options.add_child(rooms)
			choice(Loc.t("집 꾸미기"),show_page.bind(-11),rooms).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice(Loc.t("광석 가공실"),workbench.open.bind(self,3),rooms).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var town_links = HBoxContainer.new()
			options.add_child(town_links)
			choice(Loc.t("마을 상점 확장"),show_page.bind(-12),town_links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice(Loc.t("마을 관리   [P]"),game.town.open,town_links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var life_links = HBoxContainer.new()
			options.add_child(life_links)
			choice(Loc.t("공방과 창고   [U]"),workbench.open.bind(self),life_links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice(Loc.t("주민과 축제   [N]"),game.social.panel.open.bind(-1,-9),life_links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var museum = HBoxContainer.new()
			options.add_child(museum)
			choice(Loc.t("원석 감정서"),show_page.bind(CERTIFICATES),museum).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice(Loc.t("마당으로 나가기"),leave_house,museum).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.text = Loc.t("발견물 %d / 50종   ·   G로 전시 교체") % game.discovered.size()
		CUTTING:
			certificates.work(self,true)
			return
		LAPIDARY:
			certificates.work(self)
			return
		CERTIFICATES:
			certificates.render(self)
		-10:
			title.text = Loc.t("제작대")
			info.text = Loc.t("재료는 가방에서 소모돼요. 탐지기는 T로 전환하세요.")
			for i in 3:
				var detail = plan.EFFECTS[i]
				var text = Loc.t("완성") if h.made.has(i) else h.materials(i)
				choice("%s (%s)   ·   %s" % [h.GOODS[i],detail,text],house_do.bind(h.craft.bind(i))).disabled = h.made.has(i)
			choice(Loc.t("탐험 준비"),game.travel.open.bind(0))
		-11:
			title.text = Loc.t("집 꾸미기")
			info.text = Loc.t("한 번 구입하면 무료로 배치하거나 보관할 수 있어요.")
			for i in 3:
				var text = Loc.t("%d원") % h.PRICES[i]
				if h.decor.has(i): text = Loc.t("보관") if h.decor[i] else Loc.t("다시 배치")
				choice(h.DECOR[i]+"   ·   "+text,house_do.bind(h.furnish.bind(i)))
		-12:
			title.text = Loc.t("마을 상점 확장")
			info.text = Loc.t("상점에 2층이 생기고 혜택이 영구 적용돼요.")
			for i in 5:
				var text = Loc.t("완료") if h.expanded.has(i) else Loc.t("%d원") % h.EXPENSE[i]
				choice("%s   ·   %s   ·   %s" % [game.SHOPS[i],h.BONUS[i],text],house_do.bind(h.expand.bind(i))).disabled = h.expanded.has(i)
	if shop!=-9: choice(Loc.t("집 관리로"),show_page.bind(-9))

func house_do(callback):
	callback.call()
	refresh()
	info.text = game.notice.text

func leave_house():
	game.lodge.leave()
	dismiss()

func order_label():
	var o = game.orders
	if o.active<0: return Loc.t("마을 납품 의뢰")
	return Loc.t("납품 의뢰   ·   준비 완료") if o.ready() else Loc.t("납품 의뢰   ·   진행 중")

func order_board():
	var o = game.orders
	action.hide()
	close.text = (Loc.t("매입소로") if previous_page==0 else Loc.t("연구소 의뢰로"))+"   [Esc]"
	title.text = Loc.t("마을 납품 의뢰")
	balance.text = Loc.t("납품 %d건 완료   ·   소지금 %s") % [o.completed,game.hud.money(game.cash)]
	dialogue.present(0,PEOPLE[0],Loc.t("마을에서 주문이 왔어요. 한 건씩 골라서 가져다주세요!"))
	dialogue.more.hide()
	dialogue.custom_minimum_size.y = 395
	if o.active<0:
		info.text = Loc.t("수락하면 필요한 수량을 판매에서 제외합니다.")
		for id in o.offers():
			var offer = Offer.new()
			var b = choice("",accept_order.bind(id))
			offer.summary(b,game,o.JOBS[id][0],o.requirements(id),game.hud.money(o.price(id))+Loc.t("   ·   수락"),Loc.t("시세 대비 +%d%%") % o.premium(id))
			b.tooltip_text = o.JOBS[id][2]
		return
	var id = o.active
	dialogue.say(o.JOBS[id][2])
	title.text = o.JOBS[id][0]
	var index = 0
	for k in o.JOBS[id][1]:
		rows[index].show()
		icons[index].set_kind(k)
		var count = mini(o.available(k),o.required(k))
		var detail = Loc.t("품목 보관 중") if game.held.has(k) else game.Catalog.hint(k,game.expedition)
		if not game.held.has(k) and game.lodge.required(k)>0:
			detail = Loc.t("제작용 %d개 제외") % mini(game.bag.count(k),game.lodge.required(k))
		var target = o.required(k)
		rows[index].present(game.LOOT[k],detail,"%d / %d    %s" % [count,target,Loc.t("준비 완료") if count==target else Loc.t("%d개 부족") % (target-count)],"84edbe" if count==target else "ffda84")
		index += 1
	info.text = Loc.t("제작용과 직접 보관한 품목은 납품에 쓰지 않아요.")
	var at_store = game.nearby()==0 and not game.lodge.inside
	var label = Loc.t("납품하기") if at_store else Loc.t("매입소에서 납품")
	if o.ready() and not at_store: info.text = Loc.t("모두 모았어요. 매입소 앞에서 납품하세요.")
	var delivery = choice(Loc.t("%s   +%d원") % [label,o.price(id)],complete_order)
	delivery.disabled = not at_store or not o.ready()
	delivery.add_theme_stylebox_override("normal",style("197463"))
	delivery.add_theme_stylebox_override("disabled",style("203c46"))
	delivery.add_theme_color_override("font_disabled_color",Color("a8c0c6"))
	choice(Loc.t("의뢰 취소   ·   물건은 가방에 유지"),cancel_order)

func accept_order(id):
	game.orders.accept(id)
	refresh()

func cancel_order():
	game.orders.cancel()
	refresh()

func complete_order():
	var o = game.orders
	var id = o.active
	if not o.deliver(): return
	refresh()
	clear_options()
	title.text = Loc.t("납품 완료")
	dialogue.speech.text = dialogue.format_line(Loc.t("잘 받았어요! 다음 의뢰도 부탁드릴게요."))
	var index = 0
	for k in o.JOBS[id][1]:
		rows[index].show()
		icons[index].set_kind(k)
		var n = o.JOBS[id][1][k]
		rows[index].present(game.LOOT[k],Loc.t("%d개 납품") % n,game.hud.money(game.VALUES[k]*n),"84edbe")
		index += 1
	info.text = Loc.t("납품 보너스 %d%% 포함   ·   +%d원") % [o.premium(id),o.price(id)]
	choice(Loc.t("다음 의뢰 보기"),refresh)
