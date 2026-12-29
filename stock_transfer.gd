extends PanelContainer

const Loc = preload("res://locales.gd")
const Palette = preload("res://ui_skin.gd")
const PER_PAGE = 5
var menu
var to_bag = false
var page = 0
var column = VBoxContainer.new()
var feedback = ""

func _ready():
	custom_minimum_size.x = 380
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(column)
	column.add_theme_constant_override("separation",9)

func reset():
	to_bag = false
	page = 0
	feedback = ""

func select(direction):
	to_bag = direction
	page = 0
	feedback = ""
	refresh(menu)

func turn(delta):
	page += delta
	refresh(menu)

func move_stock(kind,bulk):
	var g = menu.game
	var count = g.workshop.transfer(kind,to_bag,bulk)
	if count>0:
		feedback = g.LOOT[kind]+"   × "+str(count)+"   "+Loc.t("→ 가방" if to_bag else "→ 창고")
	menu.refresh()

func row():
	var box = HBoxContainer.new()
	column.add_child(box)
	box.add_theme_constant_override("separation",6)
	return box

func label(parent,text,px,tint):
	var line = Label.new()
	parent.add_child(line)
	line.text = text
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_theme_color_override("font_color",Color(tint))
	line.add_theme_font_size_override("font_size",px)
	return line

func button(parent,title,callback):
	var b = menu.choice(title,callback,parent)
	b.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed","disabled"]:
		var bg = b.get_theme_stylebox(state)
		bg.content_margin_left = 9
		bg.content_margin_right = 9
	return b

func refresh(m):
	menu = m
	var g = m.game
	var w = g.workshop
	for node in column.get_children():
		column.remove_child(node)
		node.queue_free()
	var frame = m.style("102632",14)
	frame.set_border_width_all(2)
	frame.border_color = Color("467d83")
	add_theme_stylebox_override("panel",frame)
	label(column,Loc.t("빠른 이동"),24,"f1fcff")
	var nav = row()
	for direction in [false,true]:
		var b = button(nav,Loc.t("창고 → 가방" if direction else "가방 → 창고"),select.bind(direction))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		m.select_tab(b,to_bag==direction)
	var source = w.cargo if to_bag else g.bag
	var kinds = []
	for k in source:
		if k not in kinds: kinds.append(k)
	var pages = maxi(1,ceili(float(kinds.size())/PER_PAGE))
	page = clampi(page,0,pages-1)
	var space = g.capacity-g.bag.size() if to_bag else w.CAPACITY[w.freight]-w.cargo.size()
	label(column,Loc.t("남은 공간 %d칸   ·   품목별 이동") % space,15,Palette.MUTED)
	if kinds.is_empty(): label(column,Loc.t("옮길 물건이 없어요."),17,Palette.GOLD)
	for k in kinds.slice(page*PER_PAGE,(page+1)*PER_PAGE):
		var line = row()
		var slot = Control.new()
		slot.custom_minimum_size = Vector2(48,52)
		line.add_child(slot)
		var icon = preload("res://loot_icon.gd").new()
		icon.position.x = -8
		slot.add_child(icon)
		icon.set_kind(k)
		var title = label(line,("★ " if g.favorites.has(k) else "")+g.LOOT[k]+" ×"+str(source.count(k)),16,g.Catalog.TINTS[g.Catalog.TIERS[k]])
		title.clip_text = true
		title.tooltip_text = title.text
		var n = w.transferable(k,to_bag)
		if n==0:
			label(line,Loc.t("공간 부족" if space<=0 else "보호 중"),15,Palette.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			button(line,"×1",move_stock.bind(k,false))
			if n>1: button(line,Loc.t("최대 %d") % n,move_stock.bind(k,true))
	if pages>1:
		var steps = row()
		button(steps,"◀",turn.bind(-1)).disabled = page==0
		label(steps,"%d / %d" % [page+1,pages],16,Palette.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button(steps,"▶",turn.bind(1)).disabled = page==pages-1
	label(column,feedback if feedback else Loc.t("보호 품목과 예약 재료는 가방에 남아요."),15,Palette.MINT)
	button(column,Loc.t("가방 열기"),m.show_page.bind(-1))
