extends Control

const Loc = preload("res://locales.gd")
const Palette = preload("res://ui_skin.gd")
var star: Button

var menu
var kind = -1
var icon
var item = Label.new()
var selling
var sale_caption
var price
var hold: Button
var drop: Button
var heading = false
var stripe = StyleBoxFlat.new()
var grade
var count
var slot
var mode: Button
var hovered = false
var grade_color = Color.WHITE
var socket = StyleBoxFlat.new()

func place(node,x,y,w,h):
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)

func label(node,px,right=false):
	add_child(node)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	node.add_theme_font_size_override("font_size",px)
	node.clip_text = true

func setup(owner,header=false):
	menu = owner
	heading = header
	size_flags_horizontal = SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0,35) if heading else Vector2(232,132)
	label(item,16 if heading else 18)
	if heading:
		item.add_theme_color_override("font_color",Color(Palette.MUTED))
		mode = menu.choice("",menu.toggle_common,self)
		mode.toggle_mode = true
		mode.add_theme_font_size_override("font_size",16)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var bg = menu.style(Palette.ROW if state=="normal" else (Palette.HOVER if state=="hover" else "176c62"))
			bg.content_margin_top = 2
			bg.content_margin_bottom = 2
			mode.add_theme_stylebox_override(state,bg)
		refresh_heading()
	else:
		icon = preload("res://loot_icon.gd").new()
		grade = Label.new()
		count = Label.new()
		slot = Control.new()
		selling = Label.new()
		sale_caption = Label.new()
		price = Label.new()
		stripe.set_corner_radius_all(Palette.RADIUS)
		socket.bg_color = Color(Palette.INSET)
		socket.set_corner_radius_all(4)
		add_child(slot)
		slot.mouse_filter = MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.scale = Vector2.ONE*1.32
		label(grade,14)
		label(count,17,true)
		label(sale_caption,15)
		sale_caption.add_theme_color_override("font_color",Color(Palette.MUTED))
		label(selling,15)
		label(price,16,true)
		star = menu.choice("",toggle_favorite,self)
		star.flat = true
		star.add_theme_font_size_override("font_size",21)
		for state in ["normal","hover","pressed"]:
			star.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		hold = menu.choice("",toggle_hold,self)
		drop = menu.choice("",drop_one,self)
		for b in [hold,drop]:
			b.add_theme_font_size_override("font_size",15)
			for state in ["normal","hover","pressed","disabled"]:
				var bg = menu.style({"normal":"354955","hover":"456577","pressed":"19665a","disabled":"1a2831"}[state],6)
				bg.set_content_margin_all(2)
				b.add_theme_stylebox_override(state,bg)
		item.mouse_filter = MOUSE_FILTER_STOP
		item.gui_input.connect(inspect_item)
		gui_input.connect(inspect_item)
		for area in [self,item]:
			area.mouse_entered.connect(highlight.bind(true))
			area.mouse_exited.connect(highlight.bind(false))
	resized.connect(arrange)

func highlight(on):
	hovered = on
	queue_redraw()

func arrange():
	if heading:
		custom_minimum_size.y = maxf(35,maxf(item.get_combined_minimum_size().y,mode.get_combined_minimum_size().y))
		place(item,4,0,size.x-(190 if mode.visible else 8),custom_minimum_size.y)
		place(mode,size.x-182,0,182,custom_minimum_size.y)
		return
	var top = maxf(28,item.get_combined_minimum_size().y)
	var meta = maxf(22,maxf(grade.get_combined_minimum_size().y,count.get_combined_minimum_size().y))
	var rule = 9+top+meta
	var line = maxf(24,maxf(selling.get_combined_minimum_size().y,price.get_combined_minimum_size().y))
	var button_y = rule+8+line
	var height = maxf(33,maxf(hold.get_combined_minimum_size().y,drop.get_combined_minimum_size().y))
	custom_minimum_size.y = button_y+height+8
	place(slot,-8,(rule-55)*0.5,78,42)
	place(item,66,6,size.x-101,top)
	place(star,size.x-34,4,30,30)
	place(grade,66,6+top,size.x-121,meta)
	place(count,size.x-64,6+top,52,meta)
	place(sale_caption,12,rule+2,36,line)
	place(selling,51,rule+2,60,line)
	place(price,size.x*0.48,rule+2,size.x*0.52-12,line)
	place(hold,8,button_y,size.x-(112 if drop.visible else 16),height)
	place(drop,size.x-98,button_y,90,height)

func _draw():
	if heading: return
	stripe.set_border_width_all(1)
	if kind>=0:
		stripe.border_color = Color(Palette.GOLD) if hovered else Color(Palette.LINE)
		stripe.bg_color = Color(Palette.HOVER if hovered else Palette.ROW).lerp(grade_color,0.04)
	draw_style_box(stripe,Rect2(Vector2.ZERO,size))
	if kind<0: return
	draw_rect(Rect2(0,8,4,price.position.y-14),grade_color)
	draw_style_box(socket,Rect2(9,7,51,price.position.y-16))
	if menu.game.held.has(kind):
		var lock = Color(Palette.GOLD)
		draw_circle(Vector2(15,15),11,Color(Palette.PANEL))
		draw_arc(Vector2(15,14),4,PI,TAU,12,lock,2,true)
		draw_rect(Rect2(9,14,12,8),lock)
		draw_circle(Vector2(15,18),1.6,Color(Palette.PANEL))
	draw_line(Vector2(12,price.position.y-2),Vector2(size.x-12,price.position.y-2),Color("ffffff25"),1)

func display(id):
	show()
	kind = id
	queue_redraw()
	if heading:
		refresh_heading()
		return
	for node in get_children(): node.visible = id>=0
	if id<0:
		stripe.bg_color = Color("102a35")
		stripe.border_color = Color("27434b")
		return
	var g = menu.game
	var n = g.bag.count(kind)
	var reserved = g.reserved(kind)
	var kept = g.sale_kept(kind,menu.common_mode())
	var locked = g.held.has(kind)
	var tier = g.Catalog.TIERS[kind]
	var tint = Color(g.Catalog.TINTS[tier])
	icon.set_kind(kind)
	var inspectable = menu.shop==-1
	star.text = "★" if g.favorites.has(kind) else "☆"
	star.add_theme_color_override("font_color",Color(Palette.GOLD if g.favorites.has(kind) else "91afba"))
	star.tooltip_text = Loc.t("즐겨찾기 해제") if g.favorites.has(kind) else Loc.t("즐겨찾기 · 기본 순서에서 먼저 표시")
	item.text = g.LOOT[kind]+("  ↗" if inspectable else "")
	item.tooltip_text = g.LOOT[kind]+(" · "+Loc.t("원석 살펴보기") if inspectable else "")
	var px = 18
	while px>11 and item.get_theme_font("font").get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>131: px -= 1
	item.add_theme_font_size_override("font_size",px)
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND if inspectable else CURSOR_ARROW
	mouse_default_cursor_shape = item.mouse_default_cursor_shape
	count.add_theme_font_size_override("font_size",17)
	count.text = "× %d"%n
	grade.text = g.Catalog.LABELS[tier]
	if g.quality.bag.has(kind):
		var q = g.quality.bag[kind].back()
		grade.text += "  ✦ "+g.quality.label(q)
		tint = Color(g.quality.COLORS[q])
	grade_color = tint
	var grade_px = 14
	while grade_px>10 and grade.get_theme_font("font").get_string_size(grade.text,HORIZONTAL_ALIGNMENT_LEFT,-1,grade_px).x>111: grade_px -= 1
	grade.add_theme_font_size_override("font_size",grade_px)
	grade.add_theme_color_override("font_color",tint)
	sale_caption.text = Loc.t("판매")
	selling.visible = n>kept
	sale_caption.visible = n>kept
	selling.text = Loc.t("%d개") % (n-kept)
	price.text = g.hud.money(g.sale_value(kind,n-kept,menu.common_mode())) if n>kept else Loc.t("전량 보관")
	var color = Color(Palette.GOLD if n==kept else Palette.MINT)
	price.add_theme_color_override("font_color",color)
	selling.add_theme_color_override("font_color",color)
	var automatic = Loc.t("예약") if g.orders.required(kind)>0 else Loc.t("재료")
	hold.text = Loc.t("잠금 해제") if locked else (Loc.t("%s %d개")%[automatic,reserved] if reserved==n else Loc.t("잠금"))
	if kept>0 and kept<n:
		count.text = "%d/%d"%[n-kept,n]
		count.add_theme_font_size_override("font_size",15)
		count.tooltip_text = Loc.t("판매 가능 / 보유량")
		count.mouse_filter = MOUSE_FILTER_PASS
		count.add_theme_color_override("font_color",Color(Palette.GOLD))
	else:
		count.mouse_filter = MOUSE_FILTER_IGNORE
		count.tooltip_text = ""
		count.remove_theme_color_override("font_color")
	hold.disabled = not locked and reserved==n
	hold.tooltip_text = Loc.t("수동 보관을 해제해도 제작·납품·강화에 필요한 수량은 남아요.") if locked else (Loc.t("목표에 필요한 수량을 자동으로 보관 중이에요.") if hold.disabled else Loc.t("이 품목을 모두 판매에서 제외합니다."))
	hold.add_theme_color_override("font_color",Color(Palette.GOLD) if locked else Color.WHITE)
	drop.visible = menu.shop==-1
	drop.disabled = kind in g.Catalog.CHESTS or kind==g.Catalog.SEALED or n==reserved
	drop.text = Loc.t("1개 놓기")
	drop.tooltip_text = Loc.t("상자 보물, 봉인된 유물, 보관분은 내려놓을 수 없어요.") if drop.disabled else g.keys.text(Loc.t("발밑에 하나 내려놓기 · F로 회수"))
	if not drop.disabled and g.quality.bag.has(kind): drop.tooltip_text += "   ·   "+g.quality.label(menu.drop_grade(kind))
	arrange()

func inspect_item(event):
	if kind<0 or not event is InputEventMouseButton or not event.pressed: return
	if event.button_index==MOUSE_BUTTON_LEFT: menu.examine(kind)
	elif event.button_index==MOUSE_BUTTON_RIGHT and not hold.disabled: toggle_hold()

func toggle_favorite():
	if kind<0: return
	var g = menu.game
	if g.favorites.has(kind): g.favorites.erase(kind)
	else: g.favorites[kind] = true
	g.SaveData.write(g)
	menu.refresh()

func toggle_hold():
	if kind<0: return
	var g = menu.game
	if g.held.has(kind): g.held.erase(kind)
	else: g.held[kind] = true
	g.SaveData.write(g)
	menu.refresh()

func drop_one():
	menu.discard_one(kind)

func refresh_heading():
	item.text = Loc.t("품목  ×  보유량")+"    ·    "+Loc.t("판매 수량")+" / "+Loc.t("시세 반영 금액")+"    ·    "+Loc.t("우클릭으로 잠금")
	mode.visible = menu.shop==0
	mode.set_pressed_no_signal(menu.common_only)
	mode.text = ("✓  " if menu.common_only else "")+Loc.t("일반만 판매")
	mode.tooltip_text = Loc.t("희귀 이상 품목과 고급 이상 광석을 판매에서 제외합니다.")
	arrange()
