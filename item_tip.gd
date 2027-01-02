extends Control

const Loc = preload("res://locales.gd")

const WAIT = 0.22
const Catalog = preload("res://catalog.gd")
# Same persistent IDs as Catalog.NAMES.
const _FLAVOR = [
	"흙을 털어 내면 붉은 금속 빛이 드러나요.",
	"가운데 난 네모난 구멍에 흙이 꽉 차 있어요.",
	"투명한 결정 안에 작은 기포가 갇혀 있어요.",
	"손바닥에 올리면 보기보다 묵직해요.",
	"빛에 비추면 초록빛 결이 겹겹이 보여요.",
	"결정 끝으로 갈수록 보랏빛이 짙어져요.",
	"손잡이에 작은 시계 무늬가 새겨져 있어요.",
	"바늘 끝에 해 모양 장식이 달려 있어요.",
	"검은 돌을 쥐었던 손에 반짝이는 가루가 남아요.",
	"돌 틈으로 녹슨 듯한 붉은 줄이 보여요.",
	"거친 돌 사이로 은빛 알갱이가 반짝여요.",
	"금처럼 빛나는 작은 정육면체가 모여 있어요.",
	"뚜껑 안쪽에 누군가의 이름이 희미하게 남았어요.",
	"기울일 때마다 푸른 돌 위로 별빛이 흘러요.",
	"축축한 이끼 밑에 매끈한 돌이 숨어 있어요.",
	"손으로 빛을 가리면 작은 초록 점들이 보여요.",
	"오래전 숲을 날던 날벌레 한 마리가 들어 있어요.",
	"단단한 껍질 사이로 작은 싹이 고개를 내밀어요.",
	"얇은 꽃잎에 달빛 같은 광택이 돌아요.",
	"노란 잎맥이 심장처럼 천천히 빛나요.",
	"돌에 새겨진 조개껍데기의 주름이 선명해요.",
	"가장자리에 톱니처럼 작은 홈이 줄지어 있어요.",
	"돌돌 몸을 만 채로 돌이 된 바다 생물이에요.",
	"소용돌이 안쪽으로 작은 방들이 이어져요.",
	"껍데기 한쪽에 가느다란 금이 가 있어요.",
	"붉은 돌 한가운데 세로로 긴 그림자가 보여요.",
	"행선지는 지워지고 출발 시간만 남았어요.",
	"덩굴 사이에 금빛 잎사귀가 엮여 있어요.",
	"가느다란 뼈 옆에 깃털 자국까지 남아 있어요.",
	"낡은 봉인 아래에서 무언가 달그락거려요.",
	"푸른 녹 사이로 얼굴이 어렴풋이 비쳐요.",
	"바닥에 왕관 문양이 거꾸로 새겨져 있어요.",
	"검은 표면 틈새로 새하얀 빛이 새어 나와요.",
	"짙푸른 바탕에 금빛 점이 별처럼 흩어져 있어요.",
	"가볍게 두드리면 맑은 소리가 길게 맴돌아요.",
	"보는 각도에 따라 빛깔이 물결처럼 바뀌어요.",
	"작은 구멍마다 검은 모래가 끼어 있어요.",
	"돌 안에 불씨 같은 주황빛 무늬가 보여요.",
	"결정 한가운데 작은 해가 떠 있는 듯해요.",
	"두 갈래 끝에 별자리가 새겨져 있어요.",
	"두꺼운 금속 테 안에서 붉은 빛이 뛰어요.",
	"우윳빛 표면 위로 푸른 빛이 미끄러져요.",
	"희미한 분홍빛이 감도는 둥근 진주예요.",
	"깨진 면이 검은 유리처럼 매끄러워요.",
	"붉은 결정이 연꽃잎처럼 겹쳐 있어요.",
	"오랜 세월이 지나도 녹슨 흔적이 없어요.",
	"수정 속에서 작은 별무리가 소용돌이쳐요.",
	"작은 물방울 장식이 걸음마다 흔들려요.",
	"손목을 감싸는 불꽃 무늬가 따뜻해 보여요.",
	"금빛 테 안쪽에 오래된 맹세가 새겨져 있어요.",
	"연녹색 광맥 사이로 은빛 알갱이가 보여요.",
	"푸른 회색 결이 얇은 층을 이루고 있어요.",
	"무거운 갈색 결정에 검은 줄무늬가 있어요.",
	"팔면체 결정의 모서리가 빛을 잘게 나눠요."
]
static var FLAVOR:
	get: return Loc.group("item_tip.FLAVOR", _FLAVOR)

const _PURPOSE = {
	50:"공방에서 마모가 느린 니켈 부품을 제작합니다.",
	51:"공방에서 가벼운 티타늄 부품을 제작합니다.",
	52:"초경 부품 제작과 텅스텐 곡괭이 개량에 씁니다.",
	53:"다이아몬드 부품 제작과 곡괭이 코팅에 씁니다.",
	6:"%dm 상자에서 찾은 열쇠입니다. 시계 수리 단서가 새겨져 있어요.",
	7:"멈춘 시계를 수리하는 데 필요한 탐험 기록입니다.",
	26:"잊힌 폐광에서 모루에게 보상을 받을 수 있어요.",
	27:"지하 정글에서 이슬에게 보상을 받을 수 있어요.",
	28:"화석 지대에서 솔에게 보상을 받을 수 있어요.",
	29:"매입소에서 80원에 감정하면 세 유물 중 하나가 나와요.",
	39:"울림 수정 동굴에서 회수한 공명 퍼즐의 보물입니다.",
	40:"지열 발전소에서 압력을 조절해 얻은 보물입니다.",
	47:"발견하면 강화 성공률이 5%p 올라갑니다.",
	48:"발견하면 강화 단계가 하락하지 않습니다.",
	49:"발견하면 강화 성공률이 5%p 올라갑니다."
}
static var PURPOSE:
	get: return Loc.group("item_tip.PURPOSE", _PURPOSE)

var pointer = Vector2(-1,-1)
var menu
var kind = -1
var elapsed = 0.0
var details = []
var icon = preload("res://loot_icon.gd").new()
var frame = StyleBoxFlat.new()

func _ready():
	menu = get_parent()
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(440,222)
	frame.bg_color = Color("0b222efa")
	frame.set_corner_radius_all(15)
	frame.set_border_width_all(2)
	frame.shadow_color = Color("040f1c85")
	frame.shadow_size = 10
	frame.shadow_offset = Vector2(0,5)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(icon)
	hide()

func _input(event):
	if not menu.visible: return
	if event is InputEventMouseMotion:
		pointer = event.position
	elif event.is_pressed():
		clear()

func clear():
	pointer = Vector2(-1,-1)
	kind = -1
	elapsed = 0
	hide()

func item_at(point):
	if menu.book.visible:
		for part in menu.book.ingredients:
			if part.get_global_rect().has_point(point): return part.get_child(0).kind
		return -1
	if menu.shop in [-1,0]:
		for row in menu.inventory:
			if not row.visible or row.kind<0: continue
			if row.star.get_global_rect().has_point(point): return -1
			if row.get_global_rect().has_point(point) and point.y<row.hold.global_position.y: return row.kind
	else:
		for i in menu.rows.size():
			var row = menu.rows[i]
			if row.visible and row.get_global_rect().has_point(point): return menu.icons[i].kind
	return -1

func _process(dt):
	if not menu.visible or pointer.x<0: return
	var point = pointer
	var id = item_at(point)
	if id!=kind:
		hide()
		elapsed = 0
		kind = id
	if kind<0: return
	elapsed += dt
	if elapsed<WAIT: return
	if not visible:
		details = describe(menu.game,kind)
		size.y = 222+26*(details[0].size()-1)
		icon.position = Vector2(4,33-size.y*0.5)
		icon.set_kind(kind)
		frame.border_color = Color(Catalog.TINTS[Catalog.TIERS[kind]])
		show()
		queue_redraw()
	var x = 14 if point.x>size.x+38 else point.x+24
	var y = clampf(point.y-60,14,706-size.y)
	position = Vector2(x,y).round()

func describe(g,id):
	var uses = PackedStringArray()
	if PURPOSE.has(id):
		uses.append(PURPOSE[id] % g.expedition.depth(0) if id==6 else PURPOSE[id])
	else:
		var tools = PackedStringArray()
		for i in g.forge.MATERIALS.size():
			if id in g.forge.MATERIALS[i]: tools.append(g.forge.label(i))
		if not tools.is_empty(): uses.append(Loc.t("강화   ")+", ".join(tools))
		var recipes = PackedStringArray()
		for i in g.lodge.RECIPES.size():
			if g.lodge.RECIPES[i].has(id): recipes.append(g.lodge.GOODS[i])
		if id in [3,5]: recipes.append(Loc.t("행운의 브로치"))
		if not recipes.is_empty(): uses.append(Loc.t("제작   ")+", ".join(recipes))
		for job in g.orders.JOBS:
			if job[1].has(id):
				uses.append(Loc.t("마을 납품"))
				break
		if uses.is_empty(): uses.append(Loc.t("판매 후에도 집 전시실에서 복제품을 볼 수 있어요."))
	var count = g.bag.count(id)
	if menu.shop in [-1,0] and count>0:
		var sellable = count-g.sale_kept(id,menu.common_mode())
		var value = g.sale_value(id,sellable,menu.common_mode())
		uses.append(Loc.t("거래 전 금액 %s   ·   보너스와 구조비 별도")%g.hud.money(value))
	for grade in range(4,-1,-1):
		var tag = g.quality.tag_at(id,grade)%g.assay.STRIDE
		if tag>=3:
			uses.append(g.quality.label(grade)+"   ·   "+Loc.t("감정 완료  +%d%%")%floori(tag/3.0))
	if g.quality.bag.has(id): uses.append_array(g.quality.breakdown(id,count))
	if g.quality.first.has(id):
		var first = g.quality.first[id]
		uses.append(Loc.t("첫 발견   ·   %s   ·   %dm") % first)
		if id in g.quality.MINERALS:
			var best = g.quality.best[id]
			uses.append(Loc.t("최고 품질   ·   %s   ·   %s") % [g.quality.label(best),g.hud.money(g.quality.value(id,best))])
	var kept = g.sale_kept(id,menu.common_mode())
	var status = Loc.t("가방 %d개   ·   판매 가능 %d개   ·   보관 %d개") % [count,count-kept,kept]
	if g.workshop.cargo.has(id): status += Loc.t("   ·   창고 %d개") % g.workshop.cargo.count(id)
	var note = Loc.t("판매해도 발견 기록은 남아요.")
	if g.held.has(id): note = Loc.t("직접 보관 중   ·   가방에서 보관을 해제할 수 있어요.")
	elif kept>g.reserved(id): note = Loc.t("일반 판매 보호")
	elif kept>0: note = Loc.t("제작·납품·강화에 필요한 수량을 자동 보관 중이에요.")
	elif id in Catalog.CHESTS: note = Loc.t("판매해도 의뢰 기록과 장신구 효과가 남아요.")
	return [uses,status,note]

func line_at(x,y,value,c,px,pad=14):
	var font = ThemeDB.fallback_font
	while px>12 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>size.x-x-pad: px -= 1
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(c))

func _draw():
	if kind<0: return
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	var tier = Catalog.TIERS[kind]
	line_at(65,39,Catalog.NAMES[kind]+"    "+Catalog.LABELS[tier],Catalog.TINTS[tier],21,161)
	draw_string(ThemeDB.fallback_font,Vector2(size.x-163,39),Loc.t("기본가")+" "+menu.game.hud.money(Catalog.VALUES[kind]),HORIZONTAL_ALIGNMENT_RIGHT,143,17,Color("ffdc90"))
	line_at(20,71,FLAVOR[kind],"dfebee",17)
	var location = Loc.t("획득   ")+Catalog.hint(kind,menu.game.expedition)
	var level = menu.game.Rules.ore_level(kind)
	if level>=menu.game.Rules.HARD:
		location += "   ·   "+menu.game.Rules.advice(menu.game,level)
	line_at(20,100,location,"acd7dc",17)
	for i in details[0].size():
		line_at(20,127+26*i,details[0][i],"fff1d6",17)
	draw_line(Vector2(20,size.y-79),Vector2(size.x-20,size.y-79),Color("3b626b"),1)
	line_at(20,size.y-51,details[1],"8ce6ce",17)
	line_at(20,size.y-22,details[2],"bad1d7",15)
