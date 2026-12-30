extends RefCounted

const Loc = preload("res://locales.gd")

# The default key identifies an action. Negative codes represent mouse buttons.
const DIG = -MOUSE_BUTTON_LEFT
const CANCEL = -MOUSE_BUTTON_RIGHT
const _GROUPS = [
	{KEY_W:"앞으로 / 오르기",KEY_S:"뒤로 / 내리기",KEY_A:"왼쪽",KEY_D:"오른쪽",KEY_SPACE:"점프",DIG:"채굴 / 발파",CANCEL:"감정 / 집광 / 발파 취소",KEY_SHIFT:"망치와 정",KEY_X:"폭약",KEY_F:"줍기",KEY_E:"상호작용",KEY_B:"빵 먹기",KEY_L:"랜턴",KEY_O:"손수레 싣기 / 내리기",KEY_F8:"광차 탑승 / 하차"},
	{KEY_Z:"사다리",KEY_V:"탐험 준비 / 구조",KEY_R:"귀환석 / 집 나가기",KEY_T:"탐지기",KEY_C:"루미",KEY_G:"건설 / 전시 교체",KEY_1:"장비 1",KEY_2:"장비 2",KEY_3:"장비 3",KEY_4:"장비 4",KEY_H:"목표 표시",KEY_F6:"소리",KEY_F2:"손수레 밀기 / 주차",KEY_F7:"선로 전환 / 복구"},
	{KEY_TAB:"가방",KEY_J:"발견 도감",KEY_K:"장비 도감",KEY_I:"탐험 수첩",KEY_Y:"정산",KEY_Q:"의뢰",KEY_U:"공방",KEY_P:"마을",KEY_N:"주민",KEY_F1:"빠른 메뉴",KEY_F5:"저장",KEY_M:"지하 지도",KEY_F3:"레일 설치 / 광차",KEY_F4:"레일 회수"}
]
static var GROUPS:
	get: return Loc.group("bindings.GROUPS", _GROUPS)

const SHORT = {KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_BACKSPACE:"⌫",KEY_DELETE:"Del",KEY_PAGEUP:"PgUp",KEY_PAGEDOWN:"PgDn",KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_SPACE:"Space"}
const _MOUSE = {-1:"좌클릭",-2:"우클릭",-3:"중클릭",-8:"측면1",-9:"측면2"}
static var MOUSE:
	get: return Loc.group("bindings.MOUSE", _MOUSE)

var custom = {}
var actions = {}
var page = 0
var waiting = 0
var conflict = 0
var candidate = 0
var menu
var pattern = RegEx.new()

func _init():
	for group in _GROUPS: actions.merge(group)
	pattern.compile("(?<![A-Za-z0-9])(WASD|Tab|Space|F[1-8]|좌클릭|우클릭|LMB|RMB|左クリック|右クリック|[A-Z])(?![A-Za-z0-9])")

func valid(code):
	return MOUSE.has(code) or (code>0 and code not in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_META] and not OS.get_keycode_string(code).is_empty())

func restore(data,legacy=false):
	custom = {}
	if not data is Dictionary: return
	if legacy:
		# Preserve custom mute bindings, including swaps with another action.
		data = data.duplicate()
		if data.has(KEY_M): data[KEY_F6] = data[KEY_M]
		data.erase(KEY_M)
		if KEY_M in data.values(): data[KEY_M] = KEY_F6
		elif KEY_F6 in data.values() and not data.has(KEY_F6):
			data[KEY_F6] = KEY_M
			var spare = KEY_F7
			while spare in data.values(): spare += 1
			data[KEY_M] = spare
	# Preserve an older action assigned to O before the handcart existed.
	data = data.duplicate()
	for added in [KEY_O,KEY_F2,KEY_F3,KEY_F4,KEY_F7,KEY_F8,KEY_SHIFT]:
		if added not in data.values() or data.has(added): continue
		var spare = KEY_F7
		while spare in data.values() or actions.has(spare): spare += 1
		data[added] = spare
	var used = {}
	for id in actions:
		var code = data.get(id,id)
		if typeof(code)!=TYPE_INT or not valid(code) or used.has(code): return
		used[code] = true
	custom = data.duplicate()

func code_for(id):
	return custom.get(id,id)

func down(id):
	var code = code_for(id)
	return Input.is_mouse_button_pressed(-code) if code<0 else Input.is_key_pressed(code)

func action(code):
	if code==0: return 0
	for id in custom:
		if custom[id]==code: return id
	return 0 if custom.has(code) else code

func name_of(code):
	if code<0: return MOUSE.get(code,"?")
	return SHORT.get(code,OS.get_keycode_string(code))

func key(id):
	return name_of(code_for(id))

func text(s):
	if custom.is_empty(): return s
	var result = ""
	var start = 0
	for hit in pattern.search_all(s):
		var word = hit.get_string()
		# English prose also contains the words A and I. These keys are
		# shown in brackets or as part of WASD in localized instructions.
		if Loc.language=="en" and word in ["A","I"] and s.length()>1:
			if hit.get_start()==0 or s[hit.get_start()-1]!="[": continue
		var id = MOUSE.find_key(word) if word in MOUSE.values() else OS.find_keycode_from_string(word)
		result += s.substr(start,hit.get_start()-start)
		if word=="WASD": result += key(KEY_W)+key(KEY_A)+key(KEY_S)+key(KEY_D)
		else: result += key(id) if actions.has(id) else word
		start = hit.get_end()
	return result+s.substr(start)

func open(m):
	menu = m
	page = 0
	waiting = 0
	menu.show_page(menu.KEYS)

func select(id):
	waiting = id
	conflict = 0
	menu.refresh()

func change_tab(i):
	page = i
	select(0)

func save():
	select(0)
	if not menu.game.Preferences.save_local(menu.game):
		menu.info.text = Loc.t("키 설정 저장 실패")
	elif menu.game.started: menu.game.SaveData.write(menu.game)
	menu.game.hud.slots.queue_redraw()
	menu.game.hud.discovery.queue_redraw()
	if menu.game.social.celebrating: menu.game.social.banner.text = text(menu.game.social.FESTIVALS[menu.game.social.host()]+"   [N]")
	for sign_node in menu.get_tree().get_nodes_in_group("binding_sign"):
		if menu.game.is_ancestor_of(sign_node): sign_node.text = text(sign_node.get_meta("original"))

func defaults():
	custom.clear()
	save()

func bind_code(id,code):
	if id==code: custom.erase(id)
	else: custom[id] = code

func accept():
	if not waiting: return
	if conflict: bind_code(conflict,code_for(waiting))
	bind_code(waiting,candidate)
	save()

func capture(code):
	if code==KEY_ESCAPE:
		select(0)
		return
	if conflict:
		if code==KEY_ENTER: accept()
		return
	if not valid(code):
		menu.info.text = Loc.t("다른 키를 선택하세요   ·   Esc 취소")
		return
	candidate = code
	var other = action(code)
	if other!=waiting and actions.has(other):
		conflict = other
		menu.refresh()
	else: accept()

func draw(m):
	m.title.text = Loc.t("조작키 설정")
	m.balance.text = Loc.t("변경 즉시 저장   ·   메뉴 선택은 마우스와 Enter   ·   Esc 돌아가기")
	m.info.text = Loc.t("동작을 선택하고 키보드 또는 마우스 버튼을 누르세요")
	var tabs = HBoxContainer.new()
	m.options.add_child(tabs)
	for i in 3:
		var b = m.choice(headings()[i],change_tab.bind(i),tabs)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.select_tab(b,i==page)
		if waiting: b.disabled = true
	var grid = GridContainer.new()
	grid.columns = 2
	m.options.add_child(grid)
	for id in GROUPS[page]:
		var b = m.choice(Loc.t(actions[id]),select.bind(id),grid)
		b.custom_minimum_size = Vector2(345,41)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = waiting!=0
		var cap = Label.new()
		b.add_child(cap)
		cap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cap.offset_right = -18
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cap.add_theme_color_override("font_color",Color("ffdb82"))
		cap.text = Loc.t("입력 대기") if waiting==id else key(id)
	if conflict:
		m.info.text = Loc.t("%s 사용 중   ·   %s ↔ %s") % [name_of(candidate),Loc.t(actions[waiting]),Loc.t(actions[conflict])]
		m.choice(Loc.t("두 키 맞바꾸기   [Enter]"),accept)
	elif waiting:
		m.info.text = Loc.t(actions[waiting])+Loc.t("   ·   새 키를 누르세요   /   Esc 취소")
	else:
		m.choice(Loc.t("전체 기본값 복원"),defaults)
	m.close.text = Loc.t("취소   [Esc]") if waiting else Loc.t("환경 설정   [Esc]")

# Use the same action IDs as the remap screen, including mouse and number keys.
func help(m):
	m.info.text = m.game.guide.return_tip() if m.game.travel.underground() else Loc.t("광물을 조준하고 F로 줍기   ·   매입소에서 E로 대화 후 판매")
	if m.controls_only:
		control_table(m)
	else:
		preload("res://field_menu.gd").build(m)
	var bar = HBoxContainer.new()
	m.options.add_child(bar)
	if m.game.started and not m.help_from_settings:
		var toggle = m.choice(Loc.t("빠른 메뉴" if m.controls_only else "전체 조작표"),m.toggle_controls,bar)
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.choice(Loc.t("조작키 설정"),open.bind(m),bar).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not m.controls_only:
		preload("res://field_menu.gd").navigation(m)

func control_table(m):
	m.title.text = Loc.t("탐험 조작법")
	m.balance.text = Loc.t("마우스로 둘러보기   ·   Esc 설정   ·   노란색은 변경한 키입니다")
	var columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation",12)
	m.options.add_child(columns)
	for i in GROUPS.size():
		var card = PanelContainer.new()
		card.add_theme_stylebox_override("panel",m.style("0b2530"))
		card.custom_minimum_size.x = 306
		columns.add_child(card)
		var list = VBoxContainer.new()
		list.add_theme_constant_override("separation",6)
		card.add_child(list)
		var title = Label.new()
		title.text = headings()[i]
		title.add_theme_font_size_override("font_size",20)
		title.add_theme_color_override("font_color",Color("ffda87"))
		list.add_child(title)
		var grid = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",16)
		grid.add_theme_constant_override("v_separation",5)
		list.add_child(grid)
		for id in GROUPS[i]:
			var cap = Label.new()
			cap.text = key(id)
			cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cap.custom_minimum_size.x = 58
			var changed = code_for(id)!=id
			var bg = m.style("ffcf76" if changed else "21505b",6)
			bg.content_margin_top = 3
			bg.content_margin_bottom = 3
			bg.content_margin_left = 8
			bg.content_margin_right = 8
			cap.add_theme_stylebox_override("normal",bg)
			cap.add_theme_color_override("font_color",Color("132d35" if changed else "83f6d4"))
			grid.add_child(cap)
			var label = Label.new()
			label.text = GROUPS[i][id]
			label.add_theme_font_size_override("font_size",17)
			grid.add_child(label)


func headings():
	return [Loc.t("이동과 채굴"),Loc.t("탐험과 도구"),Loc.t("메뉴와 기록")]
