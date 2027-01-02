extends Control

const Loc = preload("res://locales.gd")
const Palette = preload("res://ui_skin.gd")
const IDS = [KEY_TAB,KEY_K,KEY_U, KEY_M,KEY_V,KEY_I, KEY_J,KEY_N,KEY_P]
const NAMES = ["가방","장비 도감","공방","지하 지도","탐험 준비","탐험 수첩","발견 도감","주민","마을 관리"]
const TINTS = ["79ebc6","8cd6ff","ffcf79"]

var index
var cap
var detail
var warning
var chip = StyleBoxFlat.new()

static func build(m):
	var g = m.game
	m.title.text = Loc.t("빠른 메뉴")
	m.balance.text = Loc.t("체력")+"  %d / %d"%[g.stamina,g.maximum]+"     ·     "+Loc.t("소지금  ")+g.hud.money(g.cash)
	var grid = GridContainer.new()
	grid.name = "Destinations"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	m.options.add_child(grid)
	var durability = g.forge.service.durability(g.equipped)
	var stones = g.travel.stones+g.travel.swift
	var w = g.workshop
	var freight = Loc.t("창고   %d / %d")%[w.cargo.size(),w.CAPACITY[w.freight]] if w.freight else Loc.t("운송기 설치")+"  "+g.hud.money(w.FREIGHT[0])
	var details = [
		Loc.t("가방 가득 참") if g.bag.size()>=g.capacity else Loc.t("남은 공간 %d칸")%(g.capacity-g.bag.size()),
		Loc.t("내구도 %d%%")%durability,
		freight,
		Loc.t("최고 %.1fm")%g.progress.record,
		Loc.t("사다리 %d")%g.travel.stock+"   ·   "+Loc.t("귀환석 %d")%stones,
		Loc.t("위험 구역 조사 %d / %d")%[g.risk.paid.size(),g.risk.rooms.size()],
		Loc.t("발견 %d / %d")%[g.discovered.size(),g.LOOT.size()],
		Loc.t("오늘 선물 %d / %d")%[g.social.gifted.count(true),g.social.gifted.size()],
		Loc.t("시설 건설   %d / 3")%g.town.built.count(true)]
	for i in IDS.size():
		var id = IDS[i]
		var b = m.choice("",g.open_field.bind(id),grid)
		b.custom_minimum_size = Vector2(292,103)
		b.tooltip_text = Loc.t(NAMES[i])+"   ["+g.keys.key(id)+"]"
		var face = new()
		face.index = i
		face.cap = g.keys.key(id)
		face.detail = details[i]
		face.warning = (id==KEY_TAB and g.bag.size()>=g.capacity) or (id==KEY_K and durability<=20)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(face)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func stroke(points,tint):
	draw_polyline(PackedVector2Array(points),tint,2.3,true)

func icon(c):
	draw_set_transform(Vector2(17,32))
	match IDS[index]:
		KEY_TAB:
			draw_arc(Vector2(18,11),7,PI,TAU,16,c,2,true)
			draw_rect(Rect2(5,11,26,23),c,false,2,true)
			stroke([Vector2(5,21),Vector2(31,21)],c)
			draw_rect(Rect2(16,18,4,7),c)
		KEY_K:
			draw_arc(Vector2(3,34),28,-1.48,-0.1,20,c,4,true)
			stroke([Vector2(3,34),Vector2(25,12)],c)
		KEY_U:
			stroke([Vector2(4,6),Vector2(32,6),Vector2(32,16),Vector2(4,16),Vector2(4,6)],c)
			draw_rect(Rect2(15,16,6,18),c)
		KEY_M:
			stroke([Vector2(2,9),Vector2(13,4),Vector2(24,9),Vector2(35,4),Vector2(35,29),Vector2(24,34),Vector2(13,29),Vector2(2,34),Vector2(2,9)],c)
			for x in [13,24]: draw_line(Vector2(x,8),Vector2(x,30),c,2)
		KEY_V:
			for x in [8,28]: draw_line(Vector2(x,3),Vector2(x,35),c,3)
			for y in [9,19,29]: draw_line(Vector2(8,y),Vector2(28,y),c,2)
		KEY_I:
			draw_rect(Rect2(7,4,24,30),c,false,2)
			for y in [10,18,26]: draw_line(Vector2(3,y),Vector2(11,y),c,2)
			draw_line(Vector2(16,13),Vector2(26,13),c,2)
		KEY_J:
			stroke([Vector2(2,14),Vector2(10,5),Vector2(26,5),Vector2(34,14),Vector2(18,34),Vector2(2,14),Vector2(34,14)],c)
			stroke([Vector2(10,5),Vector2(18,34),Vector2(26,5)],c)
		KEY_N:
			draw_circle(Vector2(18,11),8,c,false,2,true)
			draw_arc(Vector2(18,35),14,PI,TAU,22,c,2,true)
		KEY_P:
			stroke([Vector2(1,18),Vector2(18,4),Vector2(35,18)],c)
			stroke([Vector2(6,14),Vector2(6,33),Vector2(30,33),Vector2(30,14)],c)
			draw_rect(Rect2(15,22,6,11),c)
	draw_set_transform(Vector2.ZERO)

func _draw():
	var font = get_theme_font("font")
	var tint = Color(Palette.ALERT if warning else TINTS[index/3])
	icon(tint)
	var w = clampf(font.get_string_size(cap,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+16,36,76)
	chip.set_corner_radius_all(6)
	chip.bg_color = tint
	draw_style_box(chip,Rect2(size.x-w-14,15,w,27))
	label(font,Rect2(size.x-w-12,34,w-4,0),cap,16,Color(Palette.PANEL),HORIZONTAL_ALIGNMENT_CENTER)
	label(font,Rect2(68,45,size.x-w-87,0),Loc.t(NAMES[index]),21,Color.WHITE)
	label(font,Rect2(68,75,size.x-80,0),detail,17,tint)

func label(font,area,value,px,color,align=HORIZONTAL_ALIGNMENT_LEFT):
	while px>11 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>area.size.x: px -= 1
	draw_string(font,area.position,value,align,area.size.x,px,color)

const TIPS = [
	"판매할 광물과 남겨 둘 재료를 구분하세요.",
	"강화 재료를 추적하고 다음 단계의 외형을 비교하세요.",
	"도구를 수리하거나 광석을 가공하고 창고를 관리하세요.",
	"탐험한 갱도와 승강기 위치를 확인하세요.",
	"사다리 제작, 승강기 노선과 구조 비용을 확인하세요.",
	"위험 구역별 보호 장비와 조사 보상을 확인하세요.",
	"아직 찾지 못한 광물의 발견 단서를 확인하세요.",
	"주민별 호감도와 오늘 줄 수 있는 선물을 확인하세요.",
	"마을 시설을 관리하거나 광산 사무실을 여세요."
]

static func summary(g,i):
	var note = Loc.t(TIPS[i])
	match IDS[i]:
		KEY_TAB:
			if not g.bag.is_empty():
				note = Loc.t("판매 %d개   ·   보관 %d개   ·   매입소 실수령 %s")%[g.bag.size()-g.reserved_count(),g.reserved_count(),g.hud.money(g.net_sale())]
		KEY_K,KEY_U:
			var cost = g.forge.service.price(g.equipped)
			if cost>0:
				note = Loc.t("%s 수리비 %s   ·   지상 공방에서 장비 정비 선택")%[g.engraving.title(g.equipped),g.hud.money(cost)]
		KEY_V:
			if g.travel.underground():
				note = Loc.t("현재 구조 비용 %s   ·   탐험 준비에서 요청 전 비용 확인")%g.hud.money(g.travel.fee())
	return Loc.t(NAMES[i])+"   ·   "+note

static func navigation(m):
	var grid = m.options.get_node("Destinations")
	var hint = Label.new()
	hint.name = "FieldHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",17)
	hint.add_theme_color_override("font_color",Color(Palette.MINT))
	m.options.add_child(hint)
	for i in IDS.size():
		var b = grid.get_child(i)
		var note = summary(m.game,i)
		b.focus_entered.connect(func():
			m.field_index = i
			hint.text = note)
		b.mouse_entered.connect(func(): hint.text = note)
		b.mouse_exited.connect(func():
			hint.text = summary(m.game,m.field_index))
	# Keep arrow-key navigation on the last visited cell.
	grid.get_child(m.field_index).grab_focus()
