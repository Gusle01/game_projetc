extends CanvasLayer

const PEOPLE = ["로이","단비","소미","진 박사","루카"]
const TALK = ["발굴한 물건을 모두 살게요. 도감 기록은 남아요.","강철 삽으로 체력을 아끼거나 드릴로 빠르게 파 보세요.","깊이 내려가기 전엔 빵을 챙겨요. B로 먹을 수 있어요.","지하에서 멈춘 시계를 봤다는군요. 조사해 주시겠어요?","지하에서 R로 돌아오면 출발 지점이 기록돼요."]
var close = Button.new()
var options = VBoxContainer.new()
var hour = 12
var minute = 30
var shop = -1
var title_scene = preload("res://title_art.gd").new()
var start = Button.new()
var center = CenterContainer.new()
var dialogue = preload("res://dialogue.gd").new()
var greeting = ""
var alternate = false
var shade = ColorRect.new()
var page = 0
const PAGE_SIZE = 6
var panel = VBoxContainer.new()
var game
var discard = Button.new()
var express = Button.new()
var action = Button.new()
var rows = []
var icons = []
var contact = -1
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
	add_child(title_scene)
	title_scene.size = Vector2(1280,720)
	for i in 3:
		var b = start if i==0 else Button.new()
		title_scene.add_child(b)
		b.position = Vector2(104,371+i*79)
		b.size = Vector2(419,64)
		b.text = ["탐험 시작","환경 설정","게임 종료"][i]
		b.add_theme_font_size_override("font_size",24 if i==0 else 21)
		b.add_theme_color_override("font_color",Color("1a3035") if i==0 else Color("fff5cd"))
		b.add_theme_color_override("font_hover_color",Color("18303b"))
		for state in ["normal","hover","pressed"]:
			var bg = style(("ffc054" if i==0 else "1b3b43") if state=="normal" else "fff0ae",18)
			bg.set_border_width_all(3)
			bg.border_color = Color("132730")
			bg.shadow_color = Color("192333")
			bg.shadow_size = 1
			bg.shadow_offset = Vector2(0,5)
			b.add_theme_stylebox_override(state,bg)
		b.pressed.connect([confirm,show_page.bind(-4),exit_game][i])
	shade.color = Color("09172999")
	shade.size = Vector2(1280,720)
	add_child(shade)
	var card = PanelContainer.new()

	center.size = shade.size
	add_child(center)
	card.custom_minimum_size = Vector2(570,0)
	var frame = style("112f39",22)
	frame.set_border_width_all(2)
	frame.border_color = Color("d7af73")
	frame.shadow_size = 14
	frame.shadow_color = Color("061b2777")
	card.add_theme_stylebox_override("panel",frame)
	var layout = HBoxContainer.new()
	layout.add_theme_constant_override("separation",24)
	center.add_child(layout)
	layout.add_child(dialogue)
	dialogue.hide()
	dialogue.more.pressed.connect(talk)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(card)
	card.add_child(panel)
	panel.add_theme_constant_override("separation",6)
	line(title,32,"fff5d6")
	line(balance,19,"9fe6d9")
	for i in PAGE_SIZE:
		var row = Label.new()
		rows.append(row)
		var icon = preload("res://loot_icon.gd").new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icons.append(icon)
		row.add_child(icon)
		line(row,18,"d9ebef")
		row.add_theme_stylebox_override("normal",style("1d424a"))
	line(info,18,"ffffff")
	panel.add_child(options)
	options.add_theme_constant_override("separation",10)
	panel.add_child(action)
	action.add_theme_font_size_override("font_size",21)
	for state in ["normal","hover","pressed","disabled"]:
		action.add_theme_stylebox_override(state,style({"normal":"197463","hover":"319b86","pressed":"236256","disabled":"36495a"}[state]))
	action.pressed.connect(confirm)
	panel.add_child(discard)
	discard.pressed.connect(discard_one)
	panel.add_child(express)
	express.pressed.connect(use_express)
	close.text = "돌아가기   [Esc]"
	close.flat = true
	close.pressed.connect(dismiss)
	panel.add_child(close)
	hide()

func show_page(index):
	page = 0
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

func discard_one():
	var kind = cheapest()
	if kind<0: return
	game.bag.erase(kind)
	game.deposits.drop(kind,game.player.position+Vector3.UP*0.88)
	game.SaveData.write(game)
	refresh()
	info.text = "%s 1개를 내려놓았습니다" % game.LOOT[kind]

func cheapest():
	var best = -1
	for kind in game.bag:
		if kind not in game.Catalog.CHESTS and kind!=game.Catalog.SEALED and (best<0 or game.VALUES[kind]<game.VALUES[best]): best = kind
	return best

func choice(text,callback):
	var b = Button.new()
	options.add_child(b)
	b.text = text
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_stylebox_override("normal",style("245361"))
	b.add_theme_stylebox_override("hover",style("347885"))
	b.pressed.connect(callback)
	return b

func change(key):
	match key:
		"fov": game.camera.fov = 65 if game.camera.fov>=95 else game.camera.fov+10
		"mouse": game.sensitivity = 0.5 if game.sensitivity>=2 else game.sensitivity+0.25
		"mute": game.sound.toggle()
		"hour": hour = hour%12+1
		"minute": minute = (minute+15)%60
	refresh()

func talk():
	var lines = ["상자 속 물건도 팔아도 돼요. 진 박사가 기록을 보관해요.","1부터 4까지 숫자 키로 가진 장비를 바꿔 보세요.","지하에서 2초간 R을 누르면 무료로 회복할 수 있어요.","26m 상자에서 시간을, 42m 상자에서 방향을 확인해요.","급행은 지금까지 귀환한 가장 깊은 지점으로 갑니다."]
	if shop==0 and not game.guide.sold: lines[0] = "첫 판매 후 오른쪽 철물점에 들러 보세요."
	alternate = not alternate
	dialogue.speech.text = dialogue.format_line(lines[shop] if alternate else greeting)
	dialogue.more.text = "처음 이야기로" if alternate else "다른 이야기 듣기"

func refresh():
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	for icon in icons: icon.set_kind(-1)
	for row in rows:
		row.hide()
		row.add_theme_color_override("font_color",Color("def1f3"))
	dialogue.visible = shop>=0 or shop==-8
	shade.color = Color("091729bb" if dialogue.visible else "09172999")
	alternate = false
	close.text = "대화 마치기   [Esc]" if dialogue.visible else "돌아가기   [Esc]"
	close.visible = shop!=-3
	action.disabled = false
	discard.hide()
	express.hide()
	action.show()
	info.text = ""
	balance.text = ""
	title.add_theme_color_override("font_color",Color("fff5d6"))
	title.add_theme_font_size_override("font_size",44 if shop==-3 else 32)
	title_scene.visible = shop==-3
	center.visible = shop!=-3
	shade.visible = shop!=-3
	if shop==-3:
		start.text = "이어서 탐험하기    [Enter]" if game.resumed else "탐험 시작    [Enter]"
		return
	if shop<=-9:
		house_page()
		return
	if shop==-4:
		title.text = "환경 설정"
		balance.text = "버튼을 누르면 다음 값으로 바뀝니다"
		choice("시야각     %d°" % game.camera.fov,change.bind("fov"))
		choice("마우스 감도     %.2f배" % game.sensitivity,change.bind("mouse"))
		choice("소리     "+("꺼짐" if game.sound.muted else "켜짐"),change.bind("mute"))
		if game.started: choice("저장 후 종료",exit_game)
		action.text = "적용하고 돌아가기"
		close.hide()
		return
	if shop==-5:
		title.text = "연구소 의뢰   /   멈춘 시계"
		balance.text = "진 박사    ·    보상  태양 드릴"
		var steps = ["26m 비취 동굴에서 황동 열쇠 찾기","42m 시계의 방에서 태양 나침반 찾기","시계 앞에서 E로 시간 맞추기","마을 연구소에서 보상 받기"]
		var done = [game.discovered.has(6),game.discovered.has(7),game.solved,game.rewarded]
		for i in 4:
			rows[i].show()
			rows[i].text = ("완료    " if done[i] else "진행    ")+steps[i]
		info.text = "열쇠의 각인    ·    세 시 정각에 문이 열린다" if done[0] else "상자의 물건은 팔아도 조사 기록이 남습니다."
		action.hide()
		return
	if shop==-8:
		action.hide()
		var guide = game.guide
		title.text = "발굴 의뢰"
		balance.text = game.expedition.NAMES[contact+2]
		var words = guide.REQUESTS[contact]
		if guide.completed.has(contact):
			words = "도와줘서 고마워! 다음 탐험도 조심해."
			title.text = "의뢰 완료"
			info.text = "받은 보상   ·   "+guide.completed[contact]
		elif not game.discovered.has(26+contact):
			info.text = "금빛 상자에서 %s 찾기" % game.LOOT[26+contact]
		else:
			words = guide.LINES[contact]
			title.text = "보상 선택"
			info.text = "둘 중 하나를 선택하세요"
			choice("발굴 수당   +%d원" % (400+250*contact),help_local.bind(false))
			choice("체력 완전 회복과 빵 4개",help_local.bind(true))
		dialogue.present(contact+5,guide.NAMES[contact],words)
		return
	if shop==-7:
		title.text = "탐험 사건    %d / 10" % game.progress.events.size()
		balance.text = "최고 깊이   %.1fm     ·     유물 감정   %d회" % [game.progress.record,game.progress.appraisals]
		for j in PAGE_SIZE:
			var i = page*PAGE_SIZE+j
			if i>=10: break
			rows[j].show()
			rows[j].text = "%dm    %s" % [game.progress.DEPTHS[i],game.progress.events.get(i,"미발견")]
		choice("다음 쪽    %d / 2    →" % (page+1),turn_page.bind(2))
		choice("발견 도감",show_page.bind(-2))
		action.hide()
		return
	if shop==-6:
		title.text = "멈춘 시계"
		balance.text = "시침과 분침을 조절하세요"
		var face = preload("res://clock_face.gd").new()
		face.hour = hour
		face.minute = minute
		face.custom_minimum_size.y = 196
		options.add_child(face)
		choice("시침     %02d시    +" % hour,change.bind("hour"))
		choice("분침     %02d분    +" % minute,change.bind("minute"))
		action.text = "시계 작동"
		info.text = "황동 열쇠의 각인을 떠올려 보세요."
		if game.solved:
			info.text = "시계가 다시 움직이고 있습니다."
			action.hide()
		return
	var kind = cheapest()
	discard.visible = shop==-1 and kind>=0
	if discard.visible: discard.text = "%s 1개 내려놓기  ·  F로 다시 줍기" % game.LOOT[kind]
	action.visible = shop!=-2
	express.visible = shop==4 and game.lift
	if shop==-2:
		title.text = "발견 도감    %d / %d" % [game.discovered.size(),game.LOOT.size()]
		balance.text = "동굴 깊이    26  ·  42  ·  72  ·  126  ·  184m"
		list_items(true)
		choice("탐험 사건과 최고 깊이",show_page.bind(-7))
		info.text = "동굴 %d / 5      상자 %d / 5      사건 %d / 10" % [game.expedition.visited.size(),game.expedition.opened.size(),game.progress.events.size()]
		return
	title.text = "탐험 가방"
	if shop>=0:
		title.text = game.SHOPS[shop]
		greeting = TALK[shop]
		if shop==3 and game.solved:
			greeting = "태양 드릴로 더 깊이 가 보세요." if game.rewarded else "시계가 움직여요! 약속한 태양 드릴을 드릴게요."
		dialogue.present(shop,PEOPLE[shop],greeting)
		if shop==1:
			rows[1].show()
			rows[1].text = "기본 간격   ·   강철 삽 0.36초   /   전동 드릴 0.24초"
		if shop==2:
			rows[1].show()
			rows[1].text = "소지한 빵 %d개     ·     체력 %d / %d" % [game.bread,game.stamina,game.maximum]
		if shop==4:
			rows[1].show()
			rows[1].text = "최근 귀환   %.1fm" % (0.5-game.checkpoint.y) if game.checkpoint!=null else "아직 기록된 지하 지점이 없어요"
		if shop==1 and not game.steel: choice("강철 삽   ·   220원     /     체력 소모 3",steel)
		if shop==3:
			choice("의뢰 기록 보기",show_page.bind(-5))
			if game.solved and not game.rewarded: choice("태양 드릴 받기",claim_reward)
	balance.text = "소지금  %d원     /     가방  %d / %d" % [game.cash,game.bag.size(),game.capacity]
	if shop in [0,-1]: list_items(false)
	if shop==0 and game.bag.has(game.Catalog.SEALED):
		choice("유물 1개 감정   ·   80원   /   가방에 결과 보관",appraise)
	if shop in [1,3]:
		var start = 0 if shop==1 else 3
		for i in range(start,start+3):
			var p = game.progress
			var level = p.levels[i]
			var cost = "%d원" % (p.COST[i]*(level+1)) if level<p.MAX_LEVEL else "최대"
			var b = choice("%s Lv.%d   ·   %s   ·   %s" % [p.LABELS[i],level,p.EFFECTS[i],cost],upgrade.bind(i))
			b.disabled = level>=p.MAX_LEVEL
	info.text = "체력 %d / %d     빵 %d개     합계 %d원" % [game.stamina,game.maximum,game.bread,game.total()]
	express.visible = shop==4 and game.lift
	express.text = "가장 깊은 귀환 지점으로 이동" if game.express else "급행 확장  ·  최심부 귀환 지점 보관  600원"
	if shop==0:
		info.text = "판매할 물건이 없습니다" if game.bag.is_empty() else "판매 예정 금액   %d원" % game.total()
		if game.bag.has(game.Catalog.SEALED):
			info.text = "전부 판매하면 미감정 유물도 개당 100원에 팔립니다."
	action.text = "[E]   "+game.offer(shop) if shop>=0 else "빵 먹기   ·   체력 +60"
	action.disabled = (shop == 0 and game.bag.is_empty()) or (shop==-1 and (game.bread==0 or game.stamina>=game.maximum)) or (shop==1 and game.capacity>=20)

func confirm():
	if not action.visible or action.disabled: return
	if shop==-3:
		game.started = true
		dismiss()
		return
	if shop==-4:
		dismiss()
		return
	if shop==-6:
		game.expedition.solve(hour,minute)
		refresh()
		info.text = game.notice.text
		return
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

func steel():
	game.buy_steel()
	refresh()
	info.text = game.notice.text

func claim_reward():
	game.claim()
	refresh()
	info.text = game.notice.text

func exit_game():
	game.notification(NOTIFICATION_WM_CLOSE_REQUEST)

func dismiss():
	if not game.started:
		show_page(-3)
		return
	if shop==-4: game.SaveData.write(game)
	for tag in game.guide.nameplates: tag.show()
	game.tool.visible = not game.lodge.inside
	game.notice.show()
	game.hint.show()
	game.hud.show()
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	game.cooldown = max(game.cooldown,0.25)

func list_items(journal):
	var ids = []
	for kind in game.LOOT.size():
		if journal or game.bag.has(kind): ids.append(kind)
	var pages = maxi(1,ceili(ids.size()/float(PAGE_SIZE)))
	page = mini(page,pages-1)
	for j in PAGE_SIZE:
		var offset = page*PAGE_SIZE+j
		if offset>=ids.size(): break
		var kind = ids[offset]
		var row = rows[j]
		row.show()
		if journal and not game.discovered.has(kind):
			row.text = "???     ·     "+game.Catalog.hint(kind)
			continue
		icons[j].set_kind(kind)
		var tier = game.Catalog.TIERS[kind]
		row.add_theme_color_override("font_color",Color(game.Catalog.TINTS[tier]))
		var n = game.bag.count(kind) if not journal else 1
		var count = " × %d" % n if not journal else ""
		row.text = "%s     %s%s     %d원" % [game.Catalog.LABELS[tier],game.LOOT[kind],count,game.VALUES[kind]*n]
	if pages>1:
		choice("다음 쪽    %d / %d    →" % [page+1,pages],turn_page.bind(pages))

func turn_page(pages):
	page = (page+1)%pages
	refresh()

func upgrade(i):
	game.progress.upgrade(i)
	refresh()
	info.text = game.notice.text

func appraise():
	game.progress.appraise()
	refresh()
	info.text = game.notice.text


func help_local(supplies):
	game.guide.choose(contact,supplies)
	refresh()

func house_page():
	var h = game.lodge
	action.hide()
	balance.text = "소지금 %d원     ·     비밀 상자 %d / 12" % [game.cash,h.opened.size()]
	match shop:
		-9:
			title.text = "내 집   ·   발굴 박물관"
			choice("두더지 토리   ·   "+("집에서 쉬기" if h.following else "함께 탐험하기"),house_do.bind(h.befriend))
			choice("제작대   ·   탐지기와 장갑",show_page.bind(-10))
			choice("집 꾸미기",show_page.bind(-11))
			choice("마을 상점 확장",show_page.bind(-12))
			choice("마당으로 나가기",leave_house)
			info.text = "발견물 %d / 33종   ·   G로 전시 교체" % game.discovered.size()
		-10:
			title.text = "제작대"
			info.text = "재료는 가방에서 소모돼요. 탐지기는 T로 전환하세요."
			for i in 3:
				var parts = []
				for k in h.RECIPES[i]:
					parts.append("%s %d/%d" % [game.LOOT[k],game.bag.count(k),h.RECIPES[i][k]])
				var detail = ["금속 9m","비밀 상자 18m","줍기 거리 +0.7m"][i]
				var text = "완성" if h.made.has(i) else "  ".join(parts)
				choice("%s (%s)   ·   %s" % [h.GOODS[i],detail,text],house_do.bind(h.craft.bind(i))).disabled = h.made.has(i)
		-11:
			title.text = "집 꾸미기"
			info.text = "한 번 구입하면 무료로 배치하거나 보관할 수 있어요."
			for i in 3:
				var text = "%d원" % h.PRICES[i]
				if h.decor.has(i): text = "보관" if h.decor[i] else "다시 배치"
				choice(h.DECOR[i]+"   ·   "+text,house_do.bind(h.furnish.bind(i)))
		-12:
			title.text = "마을 상점 확장"
			info.text = "상점에 2층이 생기고 혜택이 영구 적용돼요."
			for i in 5:
				var text = "완료" if h.expanded.has(i) else "%d원" % h.EXPENSE[i]
				choice("%s   ·   %s   ·   %s" % [game.SHOPS[i],h.BONUS[i],text],house_do.bind(h.expand.bind(i))).disabled = h.expanded.has(i)
	if shop!=-9: choice("집 관리로",show_page.bind(-9))

func house_do(callback):
	callback.call()
	refresh()
	info.text = game.notice.text

func leave_house():
	game.lodge.leave()
	dismiss()
