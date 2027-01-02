extends "res://specimen.gd"

const Cut = preload("res://gem_cut.gd")
var panel
var serial
var record
var style = 0
var path = PackedVector2Array()
var overlay
var tabs = []
var report
var quote
var confirm
var selling = false

func begin(p,details,c):
	panel = p
	serial = p.selected
	record = c
	var m = p.menu
	var g = m.game
	var done = c.has("gem")
	setup(g,c.kind,-1,c.grade,g.assay.source(c.tag),c if done else null)
	custom_minimum_size = Vector2.ONE*Cut.SIDE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vp.size = Vector2i.ONE*Cut.SIDE*2
	frame_stone()
	if done:
		pivot.rotation.x = 0.78
		refresh()
		p.label(details,Cut.name_of(c.gem.style),23,"ffda87")
	else:
		zoom = 1.12
		refresh()
		mouse_default_cursor_shape = Control.CURSOR_CROSS
		tooltip_text = ""
		overlay = Control.new()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(overlay)
		overlay.draw.connect(guides)
		var choices = p.row(details)
		for i in 2:
			var b = m.choice(Cut.name_of(i),reset_cut.bind(i),choices)
			b.add_theme_font_size_override("font_size",17)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tabs.append(b)
	report = p.label(details,"",18,"c4dee7")
	report.custom_minimum_size = Vector2(312,90)
	report.size = report.custom_minimum_size
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote = p.label(details,"",21,"87e5ca")
	confirm = m.choice("",apply,details)
	if done:
		describe(c.gem)
		if not c.gem.sold:
			m.info.text = Loc.t("매입소에서 진 박사에게 감정받고 경매에 출품할 수 있습니다.")
		elif c.gem.get("auction",{}).get("won",false):
			m.info.text = Loc.t("경매 낙찰   ·   %s")%Loc.t(preload("res://gem_auction.gd").BUYERS[c.gem.auction.rounds.back().leader])
		confirm.text = Loc.t("판매 완료" if c.gem.sold else "보석 판매")
		confirm.disabled = c.gem.sold
	else:
		reset_cut(0)

func reset_cut(index):
	style = index
	path.clear()
	dragging = false
	for i in 2: panel.menu.select_tab(tabs[i],i==style)
	confirm.disabled = true
	confirm.text = Loc.t("절단 확정 · 원석 1개 소모")
	report.text = Loc.t("무게를 더 남기는 컷" if style else "정밀할수록 높은 가치")
	report.text += "\n"+Loc.t("두 원을 잇는 선을 그리세요. 확정 전까지 다시 그릴 수 있습니다.")
	quote.text = "—"
	overlay.queue_redraw()

func describe(result):
	var g = panel.menu.game
	report.text = Loc.t("방향 일치 %d%%   ·   정밀도 %d%%")%[result.alignment,result.precision]
	report.text += "\n"+Loc.t("원석 %d g   →   보석 %d g")%[record.lot.x,result.grams]
	var amount = result.receipt if result.sold else Cut.price(g,record,result)
	quote.text = (Loc.t("판매액 %s") if result.sold else Loc.t("예상 판매가 %s"))%g.hud.money(amount)

func apply():
	var m = panel.menu
	var g = m.game
	if m.shop!=m.CUTTING or panel.selected!=serial or confirm.disabled: return
	if record.has("gem"):
		if not selling:
			selling = true
			var gross = Cut.price(g,record,record.gem)
			confirm.text = Loc.t("판매 확정")
			report.text = Loc.t("구조비 %s 차감 후 %s 수령")%[g.hud.money(mini(gross,g.travel.debt)),g.hud.money(maxi(0,gross-g.travel.debt))]
			return
		if not Cut.sell(g,serial): return
	elif not Cut.commit(g,serial,style,path): return
	confirm.disabled = true
	m.refresh()

func _gui_input(event):
	if record.has("gem"):
		super._gui_input(event)
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			reset_cut(style)
			dragging = true
			path.append(event.position)
		elif dragging:
			dragging = false
			path.append(event.position)
			var result = Cut.evaluate(record,style,path)
			if result.is_empty():
				report.text = Loc.t("양쪽 원에서 선을 시작하고 끝내세요.")
			else:
				describe(result)
				confirm.disabled = false
	elif dragging and event is InputEventMouseMotion:
		if path[-1].distance_to(event.position)>1: path.append(event.position)
	else: return
	overlay.queue_redraw()
	accept_event()

func guides():
	var d = Cut.axis(record,style)
	for i in range(-12,13):
		overlay.draw_line(Cut.CENTER+d*(i*10-3),Cut.CENTER+d*(i*10+3),Color("a0fff2"),2.5,true)
	for sign_value in [-1,1]:
		var center = Cut.CENTER+d*sign_value*Cut.HALF
		overlay.draw_circle(center,13,Color("123646"))
		overlay.draw_circle(center,13,Color("83ffe2"),false,2,true)
		overlay.draw_circle(center,3,Color.WHITE)
	if path.size()>1:
		overlay.draw_polyline(path,Color("422a1c"),5,true)
		overlay.draw_polyline(path,Color("ffd378"),2.5,true)
