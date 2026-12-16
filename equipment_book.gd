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
var inspecting = false
var sample = 0

func setup(m):
	menu = m
	g = m.game
	f = g.forge
	custom_minimum_size = Vector2(1050,650)
	add_child(view)
	hide()

func open(i):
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
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func button(pos,dims,text,callback,bg="244957",disabled=false):
	var b = menu.choice(text,callback,self)
	b.position = pos
	b.size = dims
	b.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","disabled"]:
		var surface = menu.style({"normal":bg,"hover":"337889","pressed":"11675c","disabled":"213b46"}[state],9)
		surface.content_margin_top = 3
		surface.content_margin_bottom = 3
		surface.content_margin_left = 14
		surface.content_margin_right = 14
		b.add_theme_stylebox_override(state,surface)
	b.add_theme_color_override("font_disabled_color",DIM)
	b.disabled = disabled
	return b

func inspect(on):
	confirming = false
	inspecting = on
	sample = f.level(index)
	refresh()

func preview(level):
	sample = level
	refresh()

func refresh():
	for node in get_children():
		if node==view: continue
		remove_child(node)
		node.queue_free()
	if index<4:
		var lv = sample if inspecting else f.level(index)
		view.present(index,lv,f.level(index) if f.owned(index) else -1,g.workshop.selected[index] if lv>0 else 0,inspecting,g.tool.reduced)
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
	button(Vector2(22,580),Vector2(255,46),"도감 닫기    [K]" if inspecting else "닫기    [Esc / K]",menu.dismiss)
	if inspecting:
		for n in 6:
			button(Vector2(330+n*116,478),Vector2(107,48),"+%d" % n,preview.bind(n),"187263" if sample==n else "244957")
		button(Vector2(330,574),Vector2(689,51),"강화 화면으로 돌아가기",inspect.bind(false))
		queue_redraw()
		return
	if index<4 and f.owned(index):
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
			button(Vector2(830,233),Vector2(177,41),text,withdraw,"235775",full or not g.workshop.surface())
		for k in f.recipe(index):
			var icon = preload("res://loot_icon.gd").new()
			var holder = Control.new()
			add_child(holder)
			holder.position = Vector2(333,213+row*35)
			holder.size = Vector2(52,34)
			holder.add_child(icon)
			icon.set_kind(k)
			row += 1
		button(Vector2(330,574),Vector2(220,51),"추적 해제" if f.target==index else "재료 추적 · 자동 보관",track)
		var reason = f.reason(index)
		var title = "브로치 제작" if index==7 else "강화 시도"
		if confirming: title = "확정   ·   %d원 소모" % f.cost(index)
		attempt_button = button(Vector2(566,574),Vector2(453,51),title if reason=="" else reason,attempt,"a65832" if confirming else "187260",reason!="")
	if index<4 and f.level(index)>0:
		var w = g.workshop
		for j in [1,2]:
			var bought = w.upgrades[index] & (1<<j)
			var cost = 2*w.BASE[index]
			var tag = "장착" if w.selected[index]==j else ("교체" if bought else "%d원" % cost)
			var blocked = index!=g.equipped or w.selected[index]==j or (not bought and (not w.surface() or g.cash<cost))
			button(Vector2(330+(j-1)*350,458),Vector2(339,44),w.MODS[j]+"   "+tag,fit.bind(j),"235775",blocked)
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
	var before = f.level(index)
	if confirming:
		f.attempt(index)
	confirming = not confirming
	refresh()
	if index<4 and f.level(index)>before and not g.tool.reduced:
		view.flash = 1.0

func _draw():
	rect(0,0,1050,650,"0e2632",24)
	rect(300,10,740,630,"163744",19)
	words(30,46,"장비 도감",GOLD,26)
	if index<4 and not inspecting:
		rect(21,60,258,140,"123644")
		words(158,44,"+"+str(f.level(index))+" "+g.tool.FINISH[f.level(index)] if f.owned(index) else "미획득",MINT,15)
	words(330,57,f.label(index),PAPER,27)
	if inspecting:
		words(660,54,"외형 비교   /   실제 장비는 유지됩니다",MINT,17)
		words(330,103,"드래그로 회전   ·   ← → 단계 비교   ·   Esc 돌아가기",DIM,18)
		rect(330,136,689,330,"102c39")
		words(330,556,["기본 장비","황동으로 모서리를 보강합니다.","금속 보호판을 추가합니다.","장비 고유의 빛이 맥동합니다.","보랏빛으로 물들고 장식이 추가됩니다.","금빛 문장과 전용 채굴 효과가 나타납니다."][sample],GOLD,17)
		return
	words(611,56,"소지금   %d원" % g.cash,GOLD,20)
	var lv = f.level(index)
	var done = lv==f.limit(index)
	var tag = "최고 단계" if done else "+%d   →   +%d" % [lv,lv+1]
	if index==7: tag = "착용 중" if done else "제작"
	words(330,103,tag,MINT,23)
	var effect = "모든 장비 강화 성공률 +10%p   ·   영구 적용"
	if index<4:
		effect = g.workshop.SKILLS[index] if lv==0 else "단계마다 간격 −4%p  ·  반경 +0.05m"
		if done: effect = "간격 −16%   ·   반경 +0.20m"
	elif index<7: effect = g.progress.EFFECTS[index-4]
	words(501,102,effect,PAPER,19)
	if index<4:
		var stats = "기본 %.2f초   반경 %.2fm   체력 %d" % [g.DELAYS[index],g.RADII[index],g.COSTS[index]]
		if index==g.equipped:
			stats = "현재 %.3f초   반경 %.2fm   체력 %d" % [g.dig_interval(maxf(0,-g.player.position.y)),g.RADII[index]+g.workshop.radius_bonus()+0.15*g.progress.levels[2],g.workshop.stamina_cost()]
		words(330,140,f.SOURCES[index]+"    /    "+stats,DIM,16)
	else:
		words(330,140,"장비를 바꿔도 효과가 유지됩니다.",DIM,17)
	if not done:
		rect(330,161,689,125,"102c39")
		words(352,195,"필요 재료    ·    사용 가능 / 필요",PAPER,18)
		words(800,195,"비용   %d원" % f.cost(index),GOLD if g.cash>=f.cost(index) else RED,19)
		var row = 0
		for k in f.recipe(index):
			var y = 236+row*35
			var n = f.recipe(index)[k]
			words(398,y,g.LOOT[k])
			words(551,y,"%d / %d" % [f.available(k),n],MINT if f.available(k)>=n else RED)
			words(635,y,"표층 0~48m" if k<4 else g.Catalog.hint(k),DIM,17)
			row += 1
		var odds = f.odds(index)
		var left = 330
		for j in 3:
			var tint = [MINT,GOLD,RED][j]
			words(330+j*233,323,["성공","유지","하락"][j]+"    %d%%" % odds[j],tint,20)
			draw_rect(Rect2(left,338,6.89*odds[j],11),tint)
			left += 6.89*odds[j]
		if index!=7:
			words(330,381,"기본 %d%%   +   장신구 %d%%p   +   재도전 %d%%p" % [f.CHANCES[lv],f.bonus(),f.misses[index]*10],DIM)
		words(330,411,"시도할 때마다 재료와 돈 소모   ·   장비 파괴 없음",PAPER,17)
	else:
		words(330,208,"장신구 효과" if index==7 else "강화 완료",GOLD,23)
		words(330,254,"현재 장신구 보너스   +%d%%p" % f.bonus(),MINT,21)
	if done:
		words(330,297,"상자 보물을 판매해도 발견한 장신구 효과는 유지됩니다." if index==7 else "현재 단계가 적용되었습니다.",DIM,17)
		if index<4: words(330,336,g.workshop.SKILLS[index],PAPER,18)
	if index==7:
		for i in 3:
			words(330,452+i*27,["336m   물결 귀걸이   ·   성공 +5%p","402m   불꽃 팔찌   ·   하락 방지","472m   왕의 반지   ·   성공 +5%p"][i]+"     "+("적용 중" if g.discovered.has(47+i) else "미발견"),MINT if g.discovered.has(47+i) else DIM,17)
	elif index<4:
		words(330,446,"장착한 장비의 부품  ·  한 종류만 적용, 교체 무료" if lv else "+1 달성 시 고속 기어와 확장 날 구입 가능",DIM,16)
	if confirming:
		words(330,549,"한 번 더 누르면 재료와 돈을 사용합니다.",GOLD,18)
	elif f.result!="": words(330,549,f.result,RED if "하락" in f.result else (MINT if "성공" in f.result else GOLD),18)
	elif not done: words(330,549,"유지·하락 시 다음 성공률 +10%p   ·   성공하면 초기화" if index!=7 else "제작하면 자동으로 착용합니다.",DIM,17)
