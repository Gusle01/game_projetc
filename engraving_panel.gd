extends RefCounted

const Loc = preload("res://locales.gd")

const COLORS = ["95e8ce","9cdaff","f8cc74","ffa184","a7b3ff","ffacc1"]
const _HELP = [
	"광물이 나오면 지층에 맞는 보너스 광물이 떨어져요. F로 주우세요.",
	"한 번에 캐낸 것 중 가장 비싼 광물을 하나 더 떨어뜨려요. F로 주우세요.",
	"발동하면 이번 채굴에 체력을 쓰지 않아요.",
	"폭약을 쓰지 않고 이번 채굴 범위를 넓혀요.",
	"더 멀리서도 F로 주울 수 있어요. 벽 너머의 물건은 주울 수 없어요.",
	"채굴 직후 최대 체력까지 회복할 수 있어요."
]
static var HELP:
	get: return Loc.group("engraving_panel.HELP", _HELP)

var book
var e
var selected = 0
var confirming = false
var result = ""
var cards = []
var action

func start(owner):
	book = owner
	e = book.g.engraving
	selected = maxi(0,e.options[book.index])
	confirming = false
	result = ""
	book.etching = true
	book.confirming = false
	book.refresh()

func select(id):
	selected = id
	confirming = false
	result = ""
	book.refresh()

func submit():
	var i = book.index
	if not e.reason(i,selected).is_empty(): return
	if not confirming:
		confirming = true
		book.refresh()
		return
	confirming = false
	if e.inscribe(i,selected):
		result = Loc.t("각인 완료   ·   %s   %s   /   %s") % [e.game.Catalog.LABELS[e.tiers[i]],e.title(i),e.NAMES[selected]]
		if not book.g.tool.reduced: book.view.flash = 1.0
	book.refresh()

func build():
	var i = book.index
	cards.clear()
	for id in 6:
		var b = book.button(Vector2(330+350*(id%2),172+90*(id/2)),Vector2(339,80),"",select.bind(id),"23665f" if selected==id else "204855")
		var style = b.get_theme_stylebox("normal")
		if selected==id:
			style.set_border_width_all(2)
			style.border_color = book.MINT
		var glyph = preload("res://sigil.gd").new()
		glyph.id = id
		glyph.tint = Color(COLORS[id])
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.position = Vector2(36,40)
		b.add_child(glyph)
		var heading = e.NAMES[id]
		if id==e.options[i]: heading += Loc.t("    ·    승급 시") if e.tiers[i]<3 else Loc.t("    ·    현재 각인")
		label(b,Vector2(70,9),heading,Color(COLORS[id]),19)
		label(b,Vector2(70,42),e.describe(id,mini(3,e.next_tier(i,id))),book.PAPER,16)
		cards.append(b)
	var reason = e.reason(i,selected)
	var text = Loc.t("첫 각인") if e.tiers[i]==0 else (Loc.t("등급 올리기") if selected==e.options[i] else Loc.t("옵션 교체"))
	if confirming: text = Loc.t("각인 확정")
	if not reason.is_empty(): text = reason
	book.button(Vector2(330,575),Vector2(238,50),Loc.t("취소   [Esc]") if confirming else Loc.t("강화 화면   [Esc]"),book.close_etching)
	action = book.button(Vector2(581,575),Vector2(438,50),text,submit,"9d5635" if confirming else "187260",not reason.is_empty())

func label(b,pos,text,tint,px):
	var l = Label.new()
	b.add_child(l)
	l.position = pos
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color",tint)
	l.add_theme_font_size_override("font_size",px)

func draw():
	var i = book.index
	var g = book.g
	var tier = e.tiers[i]
	var next = e.next_tier(i,selected)
	var current = e.NAMES[e.options[i]] if tier else Loc.t("미각인")
	book.words(330,53,Loc.t("장비 각인"),book.PAPER,26)
	book.words(548,51,Loc.t("각인석  %d개") % e.stones,book.MINT,19)
	book.draw_string(book.font,Vector2(721,51),Loc.t("소지금   ")+g.hud.money(g.cash),HORIZONTAL_ALIGNMENT_RIGHT,298,19,book.GOLD)
	book.rect(330,72,689,86,"0e2936")
	var tint = Color(g.Catalog.TINTS[tier])
	book.words(350,105,"%s   %s   +%d" % [g.Catalog.LABELS[tier],e.title(i),book.f.level(i)],tint,21)
	book.words(660,104,Loc.t("고유   ·   ")+e.INNATE[i] if tier else Loc.t("첫 각인 시 ")+e.TITLES[i]+Loc.t(" 획득"),book.GOLD,17)
	var detail = Loc.t("새 발굴품을 F로 8개 주우면 각인석 1개") if tier==0 else current+"   ·   "+e.describe(e.options[i],tier)
	book.words(350,137,detail,book.PAPER,16)
	book.words(862,137,Loc.t("수집   %d / %d") % [e.collected,e.EVERY],book.MINT,16)
	book.rect(330,447,689,115,"443832" if confirming else "0e2936")
	if next>3:
		book.words(350,482,Loc.t("전설 등급 달성   ·   다른 옵션으로 교체해도 등급은 유지됩니다."),book.GOLD,18)
	else:
		var label_text = "%s %s   →   %s %s" % [g.Catalog.LABELS[tier],current,g.Catalog.LABELS[next],e.NAMES[selected]]
		book.words(350,480,label_text,Color(g.Catalog.TINTS[next]),18)
		book.draw_string(book.font,Vector2(671,480),Loc.t("각인석 %d개  +  %s") % [e.required(i,selected),g.hud.money(e.price(i,selected))],HORIZONTAL_ALIGNMENT_RIGHT,327,18,book.GOLD)
	book.words(350,514,HELP[selected],book.PAPER,16)
	var note = Loc.t("내려놓은 물건은 수집에서 제외돼요.   ·   폭약에는 옵션이 발동하지 않아요.")
	if tier>0: note = Loc.t("현재 옵션을 선택해 등급을 올리세요. 다른 옵션 선택 시 기존 옵션이 교체돼요.")
	if not result.is_empty(): note = result
	if confirming: note = Loc.t("각인을 확정할까요?   ·   남은 각인석 %d개   /   잔액 %s") % [e.stones-e.required(i,selected),g.hud.money(g.cash-e.price(i,selected))]
	book.words(350,544,note,book.MINT if confirming or not result.is_empty() else book.DIM,16)
