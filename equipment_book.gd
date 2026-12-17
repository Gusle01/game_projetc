extends Control

const GOLD = Color("ffcf77")
const MINT = Color("73e6c1")
const PAPER = Color("fff5df")
const DIM = Color("abc9cf")
const RED = Color("ff9784")
var menu
var g
var f
var index = 0
var confirming = false
var font = ThemeDB.fallback_font
var attempt_button
var view = preload("res://gear_view.gd").new()
var etching = false
var etch = preload("res://engraving_panel.gd").new()
var inspecting = false
var sample = 0
var ingredients = []
var feedback = preload("res://forge_feedback.gd").new()

func setup(m):
	menu = m
	g = m.game
	f = g.forge
	custom_minimum_size = Vector2(1050,650)
	add_child(view)
	add_child(feedback)
	hide()

func close_etching():
	if etch.confirming: etch.confirming = false
	else: etching = false
	refresh()

func open(i):
	etching = false
	index = i
	inspecting = false
	sample = f.level(i)
	f.result = ""
	confirming = false
	menu.show_page(menu.BOOK)

func rect(x,y,w,h,c,r=12):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(c)
	box.set_corner_radius_all(r)
	draw_style_box(box,Rect2(x,y,w,h))

func words(x,y,s,c=PAPER,px=18):
	draw_string(font,Vector2(x,y),g.keys.text(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func button(pos,dims,text,callback,bg="244957",disabled=false):
	var b = menu.choice(text,callback,self)
	b.position = pos
	b.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","disabled"]:
		var surface = menu.style({"normal":bg,"hover":"337889","pressed":"11675c","disabled":"213b46"}[state],9)
		surface.content_margin_top = 3
		surface.content_margin_bottom = 3
		surface.content_margin_left = 14
		surface.content_margin_right = 14
		b.add_theme_stylebox_override(state,surface)
	b.add_theme_color_override("font_disabled_color",DIM)
	b.size = dims
	b.disabled = disabled
	if disabled: b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	return b

func inspect(on):
	etching = false
	confirming = false
	inspecting = on
	sample = f.level(index)
	refresh()

func preview(level):
	sample = level
	refresh()

func cancel():
	confirming = false
	refresh()

func refresh():
	menu.tip.clear()
	ingredients.clear()
	feedback.clear()
	attempt_button = null
	for node in get_children():
		if node==view or node==feedback: continue
		remove_child(node)
		node.queue_free()
	if index<4:
		var lv = sample if inspecting else f.level(index)
		view.present(index,lv,f.level(index) if f.owned(index) else -1,g.workshop.selected[index] if lv>0 else 0,inspecting,g.tool.reduced,g.engraving.tiers[index])
		if not inspecting:
			button(Vector2(22,201),Vector2(255,40),"외형 비교   ·   +0 ~ +5",inspect.bind(true),"25566a")
	else: view.hide()
	var compact_list = index<4 and not inspecting
	var row_size = Vector2(255,37 if compact_list else 50)
	for i in 8:
		var rank = "+%d" % f.level(i) if i!=7 else ("착용" if f.charm else "제작")
		if not f.owned(i): rank = "잠김"
		var top = 249+i*41 if compact_list else 88+i*59
		var b = button(Vector2(22,top),row_size,"         "+f.label(i),open.bind(i),"186a65" if i==index else "1e404c")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var badge = Label.new()
		b.add_child(badge)
		badge.position = Vector2(189,(b.size.y-26)/2)
		badge.size = Vector2(54,26)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.text = rank
		badge.add_theme_color_override("font_color",MINT if f.owned(i) else DIM)
		var symbol = preload("res://gear_symbol.gd").new()
		b.add_child(symbol)
		symbol.kind = i
		symbol.position = Vector2(28,b.size.y/2)
		if i==index: b.add_theme_color_override("font_color",GOLD)
		if f.target==i:
			var mark = ColorRect.new()
			mark.color = GOLD
			mark.position = Vector2(3,8)
			mark.size = Vector2(4,b.size.y-16)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(mark)
			b.tooltip_text = "재료 추적 및 자동 보관 중"
	button(Vector2(22,580),Vector2(147,46),"탐험 장비  [I]",menu.show_page.bind(menu.RISK),"19665a")
	button(Vector2(176,580),Vector2(101,46),"닫기  [K]",menu.dismiss)
	if etching:
		etch.build()
		queue_redraw()
		return
	if inspecting:
		for n in 6:
			button(Vector2(330+n*116,478),Vector2(107,48),"+%d" % n,preview.bind(n),"187263" if sample==n else "244957")
		button(Vector2(330,574),Vector2(689,51),"강화 화면으로 돌아가기",inspect.bind(false))
		queue_redraw()
		return
	if index<4 and f.owned(index):
		if not confirming:
			var option = g.engraving.options[index]
			var title = "각인   ·   %d개" % g.engraving.stones if option<0 else "각인   ·   "+g.engraving.NAMES[option]
			var tab = button(Vector2(492,29),Vector2(157,44),title,etch.start.bind(self),"22645d")
			tab.tooltip_text = "특수 옵션 선택과 등급 상승   ·   새로 캐낸 원석 8개를 주우면 각인석 1개"
		button(Vector2(865,29),Vector2(154,44),"장착 중" if index==g.equipped else "이 장비 장착",equip,"235775",index==g.equipped)
	var done = f.level(index)>=f.limit(index)
	if not done:
		var row = 0
		var pickup = f.from_storage(index)
		if pickup.size()>0:
			var full = g.capacity-g.bag.size()<pickup.size()
			var text = "창고에서 %d개 꺼내기" % pickup.size()
			if full: text = "가방 공간 부족"
			if not g.workshop.surface(): text = "지상 창고 %d개" % pickup.size()
			button(Vector2(803,246),Vector2(202,34),text,withdraw,"235775",full or not g.workshop.surface())
		for k in f.recipe(index):
			var icon = preload("res://loot_icon.gd").new()
			var holder = Control.new()
			add_child(holder)
			holder.position = Vector2(337,199+row*40)
			holder.size = Vector2(425,34)
			ingredients.append(holder)
			holder.add_child(icon)
			icon.set_kind(k)
			row += 1
		if confirming:
			button(Vector2(330,574),Vector2(220,51),"취소   [Esc]",cancel)
		else:
			button(Vector2(330,574),Vector2(220,51),"재료 추적 해제" if f.target==index else "재료 추적 · 자동 보관",track,"246561" if f.target==index else "244957")
		var reason = f.reason(index)
		var title = "브로치 제작" if index==7 else "강화 시도"
		if confirming: title = "제작 확정" if index==7 else "강화 확정"
		title += "    ·    "+g.hud.money(f.cost(index))
		attempt_button = button(Vector2(566,574),Vector2(453,51),title if reason=="" else reason,attempt,"a65832" if confirming else "187260",reason!="")
	if index<4 and f.level(index)>0 and not confirming:
		var w = g.workshop
		for j in [1,2]:
			var bought = w.upgrades[index] & (1<<j)
			var cost = 2*w.BASE[index]
			var tag = "장착 중" if w.selected[index]==j else ("무료 교체" if bought else g.hud.money(cost))
			if not bought and g.cash<cost: tag = g.hud.money(cost-g.cash)+" 부족"
			var blocked = index!=g.equipped or w.selected[index]==j or (not bought and (not w.surface() or g.cash<cost))
			button(Vector2(330+(j-1)*350,460),Vector2(339,44),w.MODS[j]+"   "+tag,fit.bind(j),"235775",blocked)
	queue_redraw()

func withdraw():
	confirming = false
	f.withdraw(index)
	refresh()

func equip():
	g.equip(index)
	g.SaveData.write(g)
	open(index)

func fit(j):
	g.workshop.improve(j)
	open(index)

func track():
	f.track(index)
	confirming = false
	refresh()

func attempt():
	if not f.reason(index).is_empty(): return
	var before = f.level(index)
	var price = f.cost(index)
	var committed = confirming and f.attempt(index)
	confirming = not confirming
	refresh()
	if committed:
		feedback.present(g,index,before,price)
	if index<4 and f.level(index)>before and not g.tool.reduced:
		view.flash = 1.0

func _draw():
	rect(0,0,1050,650,"d7af73",24)
	rect(2,2,1046,646,"0e2632",22)
	rect(300,10,740,630,"163744",19)
	words(30,46,"장비 도감",GOLD,26)
	if index<4 and not inspecting:
		rect(21,60,258,140,"123644")
		words(158,44,"+"+str(f.level(index))+" "+g.tool.FINISH[f.level(index)] if f.owned(index) else "미획득",MINT,15)
	if etching:
		etch.draw()
		return
	if index<4 and g.engraving.tiers[index]>0:
		words(330,57,g.engraving.title(index),Color(g.Catalog.TINTS[g.engraving.tiers[index]]),24)
	else: words(330,57,f.label(index),PAPER,27)
	if inspecting:
		words(660,54,"외형 비교   /   실제 장비는 유지됩니다",MINT,17)
		words(330,103,"드래그로 회전   ·   ← → 단계 비교   ·   Esc 돌아가기",DIM,18)
		rect(330,136,689,330,"102c39")
		words(330,556,["기본 장비","황동으로 모서리를 보강합니다.","금속 보호판을 추가합니다.","장비 고유의 빛이 맥동합니다.","보랏빛으로 물들고 장식이 추가됩니다.","금빛 문장과 전용 채굴 효과가 나타납니다."][sample],GOLD,17)
		return
	draw_string(font,Vector2(652,55),"소지금   "+g.hud.money(g.cash),HORIZONTAL_ALIGNMENT_RIGHT,191,17,GOLD)
	var lv = f.level(index)
	var done = lv==f.limit(index)
	var tag = "최고 단계" if done else "+%d   →   +%d" % [lv,lv+1]
	if index==7: tag = "착용 중" if done else "확정 제작"
	rect(330,76,139,37,"205551",10)
	draw_string(font,Vector2(330,101),tag,HORIZONTAL_ALIGNMENT_CENTER,139,20,MINT)
	var effect = "모든 장비 강화 성공률 +10%p   ·   영구 적용"
	if index<4:
		effect = g.workshop.SKILLS[index] if lv==0 else "채굴 간격 −4%p    ·    반경 +0.05m"
		if done: effect = "채굴 간격 −16%    ·    반경 +0.20m"
	elif index<7: effect = g.progress.EFFECTS[index-4]
	words(488,101,effect,PAPER,19)
	if index<4:
		var stats = "기본 %.2f초   반경 %.2fm   체력 %d" % [g.DELAYS[index],g.RADII[index],g.COSTS[index]]
		if index==g.equipped:
			stats = "현재 %.3f초   반경 %.2fm   체력 %d" % [g.dig_interval(maxf(0,-g.player.position.y)),g.RADII[index]+g.workshop.radius_bonus()+0.15*g.progress.levels[2],g.workshop.stamina_cost()]
		words(330,139,(f.source(index) if not f.owned(index) else "장비 성능")+"    /    "+stats,DIM,16)
	else:
		words(330,139,"장비를 바꿔도 효과가 유지됩니다.",DIM,17)
	if not done:
		draw_recipe()
		draw_chances()
	else:
		rect(330,163,689,135,"102c39")
		words(352,202,"브로치 제작 완료" if index==7 else "모든 단계 강화 완료",GOLD,22)
		words(352,240,g.workshop.SKILLS[index] if index<4 else "현재 효과가 적용되어 있어요.",MINT,19)
		words(352,275,"장신구로 받는 강화 성공률 보너스   +%d%%p" % f.bonus(),DIM,17)
	if confirming:
		draw_confirmation()
		return
	if index==7:
		for i in 3:
			var got = g.discovered.has(47+i)
			words(334,448+i*31,["336m   물결 귀걸이   ·   성공 +5%p","402m   불꽃 팔찌   ·   하락 방지","472m   왕의 반지   ·   성공 +5%p"][i],MINT if got else DIM,17)
			words(925,448+i*31,"적용 중" if got else "미발견",MINT if got else DIM,17)
	elif index<4:
		var parts = "+1 달성 시 고속 기어와 확장 날 구입 가능"
		if lv>0:
			parts = "부품   ·   한 종류만 적용하며 구매한 부품은 무료로 교체할 수 있어요."
			if index!=g.equipped: parts = "부품을 바꾸려면 먼저 이 장비를 장착하세요."
			elif not g.workshop.surface(): parts = "부품은 지상에서 구입할 수 있어요. 보유한 부품은 교체할 수 있어요."
		words(332,447,parts,DIM,16)
	if feedback.visible: return
	if f.result!="":
		rect(330,518,689,45,"0b2834")
		words(348,547,f.result,RED if "하락" in f.result else (MINT if "성공" in f.result else GOLD),18)
	elif not done:
		words(332,549,"유지·하락 시 다음 성공률 +10%p   ·   성공하면 초기화" if index!=7 else "제작하면 자동으로 착용합니다.",DIM,17)

func draw_recipe():
	rect(330,156,444,132,"0d2935")
	rect(786,156,233,132,"0d2935")
	words(349,185,"필요 재료",GOLD,18)
	words(502,184,"사용 가능 / 필요",DIM,15)
	words(648,184,"획득 위치",DIM,15)
	var recipe = f.recipe(index)
	var row = 0
	for k in recipe:
		var y = 222+row*40
		var available = f.available(k)
		var needed = recipe[k]
		words(396,y,g.LOOT[k])
		words(524,y,"%d / %d" % [available,needed],MINT if available>=needed else RED,19)
		words(618,y,"표층 0~48m" if k<4 else g.Catalog.hint(k),DIM,15)
		if recipe.size()==1:
			var note = "준비 완료"
			if g.held.has(k): note = "직접 보관 중   ·   Tab에서 보관 해제"
			elif available<needed:
				note = "%s %d개 부족" % [g.LOOT[k],needed-available]
				if g.bag.count(k)>available: note += "    ·    제작·납품분 제외"
			words(350,265,note,MINT if available>=needed else RED,16)
		row += 1
	var cost = f.cost(index)
	var enough = g.cash>=cost
	words(805,185,"제작 비용" if index==7 else "강화 비용",GOLD,18)
	words(805,216,g.hud.money(cost),PAPER if enough else RED,22)
	words(805,239,"잔액  "+g.hud.money(g.cash-cost) if enough else g.hud.money(cost-g.cash)+" 부족",MINT if enough else RED,16)

func draw_chances():
	rect(330,300,689,119,"102c39")
	if index==7:
		words(350,338,"제작 성공률    100%",MINT,21)
		words(350,375,"브로치는 한 번만 제작하면 모든 강화에 적용됩니다.",PAPER,17)
		words(350,401,"상자에서 획득한 장신구 효과와 합산됩니다.",DIM,16)
		return
	var odds = f.odds(index)
	var left = 350.0
	for j in 3:
		var tint = [MINT,GOLD,RED][j]
		words(350+j*228,332,["성공","유지","1단계 하락"][j]+"    %d%%" % odds[j],tint,20)
		var width = 6.49*odds[j]
		if width>0: draw_rect(Rect2(left,344,width,10),tint)
		left += width
	words(350,380,"기본 %d%%   +   장신구 %d%%p   +   재도전 %d%%p    ·    최대 100%%" % [f.CHANCES[f.level(index)],f.bonus(),f.misses[index]*10],DIM,16)
	words(350,404,"결과와 관계없이 재료와 돈이 소모됩니다. 장비는 파괴되지 않아요.",PAPER,16)

func draw_confirmation():
	rect(330,432,689,129,"423737")
	words(351,464,"브로치를 제작할까요?" if index==7 else "강화를 확정할까요?",GOLD,21)
	var items = PackedStringArray()
	var recipe = f.recipe(index)
	for k in recipe: items.append("%s %d개" % [g.LOOT[k],recipe[k]])
	items.append(g.hud.money(f.cost(index)))
	words(351,501,"소모    "+",  ".join(items),PAPER,19)
	var note = "제작 후 자동으로 착용합니다."
	if index!=7:
		var odds = f.odds(index)
		note = "유지되어도 재료와 돈이 소모됩니다."
		if odds[0]==100: note = "이번 강화는 성공이 확정됩니다."
		elif odds[2]>0: note = "유지되거나 하락해도 재료와 돈이 소모됩니다."
	words(351,536,note,DIM,17)
