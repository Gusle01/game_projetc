extends CanvasLayer

var shop = -1
var panel = VBoxContainer.new()
var game
var express = Button.new()
var action = Button.new()
var rows = []
var balance = Label.new()
var title = Label.new()
var info = Label.new()

func style(color, radius=12):
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(color)
	bg.set_corner_radius_all(radius)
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

func _ready():
	game = get_parent()
	var shade = ColorRect.new()
	shade.color = Color("09172999")
	shade.size = Vector2(1280,720)
	add_child(shade)
	var card = PanelContainer.new()
	card.position = Vector2(355,85)
	card.custom_minimum_size = Vector2(570,550)
	card.add_theme_stylebox_override("panel",style("13283d",24))
	add_child(card)
	card.add_child(panel)
	panel.add_theme_constant_override("separation",10)
	line(title,32,"fff5d6")
	line(balance,19,"9fe6d9")
	for color in game.deposits.COLORS:
		var row = Label.new()
		rows.append(row)
		line(row,20,color)
		row.add_theme_stylebox_override("normal",style("203b52"))
	line(info,18,"ffffff")
	panel.add_child(action)
	action.add_theme_font_size_override("font_size",21)
	for state in ["normal","hover","pressed","disabled"]:
		action.add_theme_stylebox_override(state,style({"normal":"248070","hover":"319b86","pressed":"236256","disabled":"36495a"}[state]))
	action.pressed.connect(confirm)
	panel.add_child(express)
	express.pressed.connect(use_express)
	var close = Button.new()
	close.text = "돌아가기   [Esc]"
	close.flat = true
	close.pressed.connect(dismiss)
	panel.add_child(close)
	hide()

func show_page(index):
	shop = index
	game.notice.hide()
	game.hint.hide()
	game.hud.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	refresh()

func refresh():
	title.text = game.SHOPS[shop] if shop>=0 else "탐험 가방"
	balance.text = "소지금  %d원     /     가방  %d / %d" % [game.cash,game.bag.size(),game.capacity]
	for i in rows.size():
		var n = game.bag.count(i)
		rows[i].text = "%s     × %d       %d원" % [game.LOOT[i],n,n*game.VALUES[i]]
	info.text = "체력 %d / %d     빵 %d개     합계 %d원" % [game.stamina,game.maximum,game.bread,game.total()]
	express.visible = shop==4 and game.lift
	express.text = "가장 깊은 귀환 지점으로 이동" if game.express else "급행 확장  ·  최심부 귀환 지점 보관  600원"
	action.text = game.offer(shop) if shop>=0 else "빵 먹기   ·   체력 +60"
	action.disabled = (shop == 0 and game.bag.is_empty()) or (shop==-1 and (game.bread==0 or game.stamina>=game.maximum)) or (shop==1 and game.capacity>=20)

func confirm():
	if action.disabled: return
	if shop==-1:
		game.eat()
	else:
		game.trade(shop)
		if shop == 4 and game.nearby()!=4:
			dismiss()
			return
	refresh()
	info.text = game.notice.text

func use_express():
	game.express_lift()
	if game.nearby()!=4:
		dismiss()
	else:
		refresh()
		info.text = game.notice.text

func dismiss():
	game.notice.show()
	game.hint.show()
	game.hud.show()
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.cooldown = max(game.cooldown,0.25)
