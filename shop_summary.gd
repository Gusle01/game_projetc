extends Control

const Loc = preload("res://locales.gd")
const Palette = preload("res://ui_skin.gd")
var receipt = []
var preview = []
var hovered
var focused
var fallback = []
var font = ThemeDB.fallback_font

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(16,505)
	size = Vector2(348,91)

func reset(clear_receipt=false):
	hovered = null
	focused = null
	preview = []
	fallback = []
	if clear_receipt: receipt = []
	queue_redraw()

func bind_offer(button,title,detail,before,after,primary=false):
	var data = [title,detail,before,after]
	button.set_meta("shop_preview",data)
	if primary: fallback = data
	if not button.has_meta("shop_connected"):
		button.set_meta("shop_connected",true)
		button.gui_input.connect(track_pointer.bind(button))
		button.mouse_exited.connect(select.bind(button,true,false))
		button.focus_entered.connect(select.bind(button,false,true))
		button.focus_exited.connect(select.bind(button,false,false))
	queue_redraw()

# A rebuilt button under a stationary cursor must not replace a receipt.
func track_pointer(event,button):
	if event is InputEventMouseMotion and hovered!=button:
		select(button,true,true)

func select(button,mouse,on):
	if not is_visible_in_tree() or not button.is_inside_tree(): return
	if mouse:
		if on: hovered = button
		elif hovered==button: hovered = null
	else:
		if on: focused = button
		elif focused==button: focused = null
	var target = (hovered if mouse else focused) if on else (focused if mouse else hovered)
	preview = target.get_meta("shop_preview",[]) if is_instance_valid(target) else []
	queue_redraw()

func record(title,detail,before,after):
	receipt = [title,detail,before,after]
	preview = []
	hovered = null
	focused = null
	queue_redraw()

func line(x,y,w,s,c,px,align=HORIZONTAL_ALIGNMENT_LEFT):
	while px>11 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px -= 1
	draw_string(font,Vector2(x,y),s,align,w,px,Color(c))

func _draw():
	var npc = get_parent()
	var g = npc.game
	var data = preview if preview else (receipt if receipt else fallback)
	var recent = preview.is_empty() and not receipt.is_empty()
	var tint = npc.ACCENTS[npc.current]
	draw_style_box(npc.box(Palette.INSET,Palette.RADIUS),Rect2(Vector2.ZERO,size))
	if data.is_empty():
		line(14,33,320,Loc.t("거래 안내"),tint,17)
		line(14,66,320,Loc.t("상품을 가리키면 잔액 변화를 볼 수 있어요."),Palette.MUTED,16)
		return
	var delta = data[3]-data[2]
	if g.menu.shop==0 and not recent and data==fallback:
		line(14,25,320,Loc.t("판매 후 소지금"),Palette.MUTED,16)
		line(14,56,320,g.hud.money(data[3]),Palette.MINT,24)
		line(14,80,320,data[1],Palette.MUTED,15)
		return
	var sign_text = "−" if delta<0 else "+"
	var shortfall = data[3]<0
	line(14,24,188,Loc.t("최근 거래" if recent else "거래 미리보기"),Palette.MINT if recent else tint,16)
	line(198,24,136,sign_text+g.hud.money(absi(delta)),Palette.ALERT if shortfall else (Palette.GOLD if delta<0 else Palette.MINT),17,HORIZONTAL_ALIGNMENT_RIGHT)
	var description = data[0]+("   ·   "+data[1] if data[1]!="" else "")
	if font.get_string_size(description,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>320:
		description = data[1] if data[1]!="" else data[0]
	line(14,52,320,description,"f5fcff",18)
	var balance = g.hud.money(data[2])+"   →   "+g.hud.money(data[3]) if not shortfall else g.hud.money(-data[3])+Loc.t(" 부족")
	line(14,78,320,balance,Palette.ALERT if shortfall else Palette.MUTED,16)
