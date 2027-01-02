extends Control

const Loc = preload("res://locales.gd")

const Palette = preload("res://ui_skin.gd")
const GOLD = Color(Palette.GOLD)
const MINT = Color(Palette.MINT)
const PAPER = Color("fff5df")
const DIM = Color(Palette.MUTED)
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

func rect(x,y,w,h,c,r=6):
	var box = StyleBoxFlat.new()
	box.bg_color = Color(c)
	box.set_corner_radius_all(r)
	draw_style_box(box,Rect2(x,y,w,h))

func words(x,y,s,c=PAPER,px=18):
	draw_string(font,Vector2(x,y),g.keys.text(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func button(pos,dims,text,callback,bg="244957",disabled=false):
	var b = menu.choice(text,callback,self)
	b.position = pos
	var px = 17
	var max_width = dims.x-28
	if pos.x==22 and pos.y<580 and dims.x==255 and text.begins_with(" "): max_width -= 57
	while px>11 and font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>max_width: px -= 1
	b.add_theme_font_size_override("font_size",px)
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
	sample = f.level(index)
	refresh()

func refresh():
	menu.update_field_links()
	menu.tip.clear()
	ingredients.clear()
	feedback.clear()
	attempt_button = null
	for node in get_children():
		if node==view or node==feedback: continue
		remove_child(node)
		node.queue_free()
	if index<4:
		var actual = f.level(index)
		if not inspecting: sample = clampi(sample,actual,mini(actual+1,f.limit(index)))
		var lv = actual if etching else sample
		view.present(index,lv,f.level(index) if f.owned(index) else -1,g.workshop.selected[index] if lv>0 else 0,inspecting,g.tool.reduced,g.engraving.tiers[index],f.pick.tier,f.service.parts[index],not inspecting and not etching)
		view.rig.set_wear(f.service.wear[index]/float(f.service.MAX_WEAR))
		if not inspecting and not etching:
			tool_preview()
		elif etching:
			button(Vector2(22,201),Vector2(255,40),Loc.t("외형 비교   ·   +0 ~ +5"),inspect.bind(true),"25566a")
	else: view.hide()
	var compact_list = etching
	var row_size = Vector2(255,37 if compact_list else 50)
	for i in 8:
		var rank = "+%d" % f.level(i) if i!=7 else (Loc.t("착용") if f.charm else Loc.t("제작"))
		if not f.owned(i): rank = Loc.t("잠김")
		var top = 249+i*41 if compact_list else 88+i*59
		var b = button(Vector2(22,top),row_size,"         "+(Loc.t(f.pick.HEADS[f.pick.tier]) if i==1 and f.pick.tier>0 else f.label(i)),open.bind(i),"186a65" if i==index else "1e404c")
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
			b.tooltip_text = Loc.t("재료 추적 및 자동 보관 중")
	button(Vector2(22,580),Vector2(147,46),Loc.t("탐험 장비  [I]"),menu.show_page.bind(menu.RISK),"19665a")
	button(Vector2(176,580),Vector2(101,46),Loc.t("닫기  [K]"),menu.dismiss)
	if etching:
		etch.build()
		queue_redraw()
		return
	if inspecting:
		for n in 6:
			button(Vector2(330+n*116,478),Vector2(107,48),"+%d" % n,preview.bind(n),"187263" if sample==n else "244957")
		button(Vector2(330,574),Vector2(689,51),Loc.t("강화 화면으로 돌아가기"),inspect.bind(false))
		queue_redraw()
		return
	if index<4 and f.owned(index):
		if not confirming:
			var option = g.engraving.options[index]
			var title = Loc.t("각인   ·   %d개") % g.engraving.stones if option<0 else Loc.t("각인   ·   ")+g.engraving.NAMES[option]
			var tab = button(Vector2(554,29),Vector2(157,44),title,etch.start.bind(self),"22645d")
			tab.tooltip_text = Loc.t("특수 옵션 선택과 등급 상승   ·   새로 캐낸 원석 8개를 주우면 각인석 1개")
			button(Vector2(865,29),Vector2(154,44),Loc.t("장착 중") if index==g.equipped else Loc.t("이 장비 장착"),equip,"235775",index==g.equipped)
	var done = f.level(index)>=f.limit(index)
	if not done:
		var row = 0
		var pickup = f.from_storage(index)
		if pickup.size()>0:
			var full = g.capacity-g.bag.size()<pickup.size()
			var text = Loc.t("창고에서 %d개 꺼내기") % pickup.size()
			if full: text = Loc.t("가방 공간 부족")
			if not g.workshop.surface(): text = Loc.t("지상 창고 %d개") % pickup.size()
			button(Vector2(620,304) if index<4 else Vector2(803,246),Vector2(199,38) if index<4 else Vector2(202,34),text,withdraw,"235775",full or not g.workshop.surface())
		for k in f.recipe(index):
			var icon = preload("res://loot_icon.gd").new()
			var holder = Control.new()
			add_child(holder)
			holder.position = Vector2(610,266) if index<4 else Vector2(337,199+row*40)
			holder.size = Vector2(205 if index<4 else 425,34)
			ingredients.append(holder)
			holder.add_child(icon)
			icon.set_kind(k)
			row += 1
		if confirming:
			button(Vector2(330,574),Vector2(220,51),Loc.t("취소   [Esc]"),cancel)
		else:
			button(Vector2(330,574),Vector2(220,51),Loc.t("재료 추적 해제") if f.target==index else Loc.t("재료 추적 · 자동 보관"),track,"246561" if f.target==index else "244957")
		var reason = f.reason(index)
		var title = Loc.t("브로치 제작") if index==7 else Loc.t("강화 시도")
		if confirming: title = Loc.t("제작 확정") if index==7 else Loc.t("강화 확정")
		title += "    ·    "+g.hud.money(f.cost(index))
		attempt_button = button(Vector2(566,574),Vector2(453,51),title if reason=="" else reason,attempt,"a65832" if confirming else "187260",reason!="")
	if index<4 and f.level(index)>0 and not confirming:
		var w = g.workshop
		for j in [1,2]:
			var bought = w.upgrades[index] & (1<<j)
			var cost = 2*w.BASE[index]
			var tag = Loc.t("장착 중") if w.selected[index]==j else (Loc.t("무료 교체") if bought else g.hud.money(cost))
			if not bought and g.cash<cost: tag = g.hud.money(cost-g.cash)+Loc.t(" 부족")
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
	sample = f.level(index)+(1 if confirming and index<4 else 0)
	refresh()
	if committed:
		feedback.present(g,index,before,price)
	if index<4 and f.level(index)>before and not g.tool.reduced:
		view.flash = 1.0

func _draw():
	rect(0,0,1050,650,Palette.LINE,9)
	rect(2,2,1046,646,Palette.PANEL,8)
	rect(300,10,740,630,Palette.ROW,6)
	words(30,46,Loc.t("장비 도감"),GOLD,26)
	if index<4 and not inspecting and not etching:
		draw_tool()
		return
	if etching:
		rect(21,60,258,140,"123644")
		words(158,44,"+"+str(f.level(index))+" "+g.tool.FINISH[f.level(index)] if f.owned(index) else Loc.t("미획득"),MINT,15)
		etch.draw()
		return
	if index<4 and g.engraving.tiers[index]>0:
		words(330,57,g.engraving.title(index),Color(g.Catalog.TINTS[g.engraving.tiers[index]]),24)
	else: words(330,57,Loc.t(f.pick.HEADS[f.pick.tier]) if index==1 and f.pick.tier>0 else f.label(index),PAPER,22 if index==1 else 27)
	if inspecting:
		words(660,54,Loc.t("외형 비교   /   실제 장비는 유지됩니다"),MINT,17)
		words(330,103,Loc.t("드래그로 회전   ·   ← → 단계 비교   ·   Esc 돌아가기"),DIM,18)
		rect(330,136,689,330,Palette.PANEL)
		var conditions = g.Rules.description(index)
		if index==1 and f.pick.tier>0:
			conditions = Loc.t("현무암 채굴") if g.Rules.power(1,sample,f.pick.tier)==g.Rules.HARD else Loc.t("흑요석 채굴")
		words(345,441,conditions,MINT,15)
		words(330,556,[Loc.t("기본 장비"),Loc.t("황동으로 모서리를 보강합니다."),Loc.t("금속 보호판을 추가합니다."),Loc.t("장비 고유의 빛이 맥동합니다."),Loc.t("보랏빛으로 물들고 장식이 추가됩니다."),Loc.t("금빛 문장과 전용 채굴 효과가 나타납니다.")][sample],GOLD,17)
		return
	draw_string(font,Vector2(652,55),Loc.t("소지금   ")+g.hud.money(g.cash),HORIZONTAL_ALIGNMENT_RIGHT,191,17,GOLD)
	var lv = f.level(index)
	var done = lv==f.limit(index)
	var tag = Loc.t("최고 단계") if done else "+%d   →   +%d" % [lv,lv+1]
	if index==7: tag = Loc.t("착용 중") if done else Loc.t("확정 제작")
	rect(330,76,139,37,"205551",10)
	draw_string(font,Vector2(330,101),tag,HORIZONTAL_ALIGNMENT_CENTER,139,20,MINT)
	var effect = Loc.t("모든 장비 강화 성공률 +10%p   ·   영구 적용")
	if index<7:
		var label = Loc.t(["심층 지연 감소","속도 보너스","반경 보너스"][index-4])
		var next = mini(lv+1,f.limit(index))
		effect = label+"   "+passive_value(index,lv)
		if not done: effect += "   →   "+passive_value(index,next)
	text_fit(488,101,522,effect,PAPER,19)
	words(330,139,Loc.t("장비를 바꿔도 효과가 유지됩니다."),DIM,17)
	if not done:
		draw_recipe()
		draw_chances()
	else:
		rect(330,163,689,135,Palette.PANEL)
		words(352,202,Loc.t("브로치 제작 완료") if index==7 else Loc.t("모든 단계 강화 완료"),GOLD,22)
		words(352,240,Loc.t("현재 효과가 적용되어 있어요."),MINT,19)
		words(352,275,Loc.t("장신구로 받는 강화 성공률 보너스   +%d%%p") % f.bonus(),DIM,17)
	if confirming:
		draw_confirmation()
		return
	if index==7:
		for i in 3:
			var got = g.discovered.has(47+i)
			words(334,448+i*31,[Loc.t("%dm   물결 귀걸이   ·   성공 +5%%p") % g.expedition.depth(7),Loc.t("%dm   불꽃 팔찌   ·   하락 방지") % g.expedition.depth(8),Loc.t("%dm   왕의 반지   ·   성공 +5%%p") % g.expedition.depth(9)][i],MINT if got else DIM,17)
			words(925,448+i*31,Loc.t("적용 중") if got else Loc.t("미발견"),MINT if got else DIM,17)
	if feedback.visible: return
	if f.result!="":
		rect(330,518,689,45,"0b2834")
		words(348,547,f.result,RED if Loc.t("하락") in f.result else (MINT if Loc.t("성공") in f.result else GOLD),18)
	elif not done:
		words(332,549,Loc.t("유지·하락 시 다음 성공률 +10%p   ·   성공하면 초기화") if index!=7 else Loc.t("제작하면 자동으로 착용합니다."),DIM,17)

func draw_recipe():
	rect(330,156,444,132,Palette.INSET)
	rect(786,156,233,132,Palette.INSET)
	words(349,185,Loc.t("필요 재료"),GOLD,18)
	words(502,184,Loc.t("사용 가능 / 필요"),DIM,15)
	words(648,184,Loc.t("획득 위치"),DIM,15)
	var recipe = f.recipe(index)
	var row = 0
	for k in recipe:
		var y = 222+row*40
		var available = f.available(k)
		var needed = recipe[k]
		words(396,y,g.LOOT[k])
		words(524,y,"%d / %d" % [available,needed],MINT if available>=needed else RED,19)
		words(618,y,Loc.t("표층 0~48m") if k<4 else g.Catalog.hint(k,g.expedition),DIM,15)
		if recipe.size()==1:
			var note = Loc.t("준비 완료")
			if g.held.has(k): note = Loc.t("직접 보관 중   ·   Tab에서 보관 해제")
			elif available<needed:
				note = Loc.t("%s %d개 부족") % [g.LOOT[k],needed-available]
				if g.bag.count(k)>available: note += Loc.t("    ·    제작·납품분 제외")
			words(350,265,note,MINT if available>=needed else RED,16)
		row += 1
	var cost = f.cost(index)
	var enough = g.cash>=cost
	words(805,185,Loc.t("제작 비용") if index==7 else Loc.t("강화 비용"),GOLD,18)
	words(805,216,g.hud.money(cost),PAPER if enough else RED,22)
	words(805,239,Loc.t("잔액  ")+g.hud.money(g.cash-cost) if enough else g.hud.money(cost-g.cash)+Loc.t(" 부족"),MINT if enough else RED,16)

func draw_chances():
	rect(330,300,689,119,Palette.PANEL)
	if index==7:
		words(350,338,Loc.t("제작 성공률    100%"),MINT,21)
		words(350,375,Loc.t("브로치는 한 번만 제작하면 모든 강화에 적용됩니다."),PAPER,17)
		words(350,401,Loc.t("상자에서 획득한 장신구 효과와 합산됩니다."),DIM,16)
		return
	var odds = f.odds(index)
	var left = 350.0
	for j in 3:
		var tint = [MINT,GOLD,RED][j]
		words(350+j*228,332,[Loc.t("성공"),Loc.t("유지"),Loc.t("1단계 하락")][j]+"    %d%%" % odds[j],tint,20)
		var width = 6.49*odds[j]
		if width>0: draw_rect(Rect2(left,344,width,10),tint)
		left += width
	words(350,380,Loc.t("기본 %d%%   +   장신구 %d%%p   +   재도전 %d%%p    ·    최대 100%%") % [f.CHANCES[f.level(index)],f.bonus(),f.misses[index]*10],DIM,16)
	words(350,404,Loc.t("결과와 관계없이 재료와 돈이 소모됩니다. 장비는 파괴되지 않아요."),PAPER,16)

func draw_confirmation():
	rect(330,432,689,129,"423737")
	words(351,464,Loc.t("브로치를 제작할까요?") if index==7 else Loc.t("강화를 확정할까요?"),GOLD,21)
	var items = PackedStringArray()
	var recipe = f.recipe(index)
	for k in recipe: items.append(Loc.t("%s %d개") % [g.LOOT[k],recipe[k]])
	items.append(g.hud.money(f.cost(index)))
	words(351,501,Loc.t("소모    ")+",  ".join(items),PAPER,19)
	var note = Loc.t("제작 후 자동으로 착용합니다.")
	if index!=7:
		var odds = f.odds(index)
		note = Loc.t("유지되어도 재료와 돈이 소모됩니다.")
		if odds[0]==100: note = Loc.t("이번 강화는 성공이 확정됩니다.")
		elif odds[2]>0: note = Loc.t("유지되거나 하락해도 재료와 돈이 소모됩니다.")
	words(351,536,note,DIM,17)

func text_fit(x,y,w,value,tint,px=17,align=HORIZONTAL_ALIGNMENT_LEFT):
	while px>11 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px -= 1
	draw_string(font,Vector2(x,y),value,align,w,px,tint)

func passive_value(slot,rank):
	match slot:
		4: return "%d%%"%roundi(rank*g.progress.DEPTH_RELIEF*100)
		5: return "+%d%%"%roundi(rank*g.progress.SPEED_GAIN*100)
		6: return "+%.2f m"%(rank*g.progress.RADIUS_GAIN)
	return ""

func tool_stats(rank):
	var depth = maxf(0,-g.player.position.y)
	return [g.dig_interval(depth,index,rank),g.dig_radius(index,rank),g.workshop.stamina_cost(index,rank)]

# Report the change in the same units and precision as the displayed values.
func stat_change(row,before,after):
	var scale = [1000,100,1][row]
	var diff = roundi(after*scale)-roundi(before*scale)
	if diff==0: return "—"
	var value = float(abs(diff))/scale
	return ("+" if diff>0 else "−")+([Loc.t("%.3f초"),"%.2f m","%d"][row]%value)

func show_rank(rank):
	sample = rank
	refresh()

func tool_preview():
	var lv = f.level(index)
	var done = lv==f.limit(index)
	var width = 140 if done else 80
	for n in range(lv,lv+(1 if done else 2)):
		var b = button(Vector2(320+(n-lv)*85,307),Vector2(width,40),"+%d"%n,show_rank.bind(n),"197463" if n==sample else "244957")
		if n==sample: b.add_theme_color_override("font_color",GOLD)
	button(Vector2(490,307),Vector2(116,40),Loc.t("전체 외형"),inspect.bind(true))

func draw_tool():
	var lv = f.level(index)
	var done = lv==f.limit(index)
	text_fit(324,54,224,g.engraving.title(index),PAPER,24)
	text_fit(718,53,134,g.hud.money(g.cash),GOLD,18,HORIZONTAL_ALIGNMENT_RIGHT)
	rect(320,78,286,222,Palette.INSET)
	text_fit(332,104,137,Loc.t("보유 단계") if sample==lv and f.owned(index) else Loc.t("미리보기"),MINT if sample==lv else GOLD,15)
	text_fit(465,104,129,"+%d  "%sample+g.tool.FINISH[sample],GOLD,15,HORIZONTAL_ALIGNMENT_RIGHT)
	text_fit(330,289,266,Loc.t("드래그로 회전"),DIM,14,HORIZONTAL_ALIGNMENT_CENTER)
	rect(616,78,403,147,Palette.INSET)
	var current = tool_stats(lv)
	var future = tool_stats(mini(lv+1,f.limit(index)))
	text_fit(628,105,95,Loc.t("장비 성능"),PAPER,16)
	text_fit(726,105,85,Loc.t("현재 +%d")%lv,DIM,15,HORIZONTAL_ALIGNMENT_RIGHT)
	if done:
		text_fit(823,105,181,Loc.t("최고 단계"),GOLD,16,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		text_fit(818,105,91,Loc.t("성공 +%d")%(lv+1),PAPER,15,HORIZONTAL_ALIGNMENT_RIGHT)
		text_fit(917,105,88,Loc.t("변화량"),MINT,15,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(628,114),Vector2(1005,114),Color(Palette.LINE),1)
	for i in 3:
		var y = 140+i*33
		var fmt = [Loc.t("%.3f초"),"%.2f m","%d"][i]
		var diff = stat_change(i,current[i],future[i])
		var improved = future[i]>current[i] if i==1 else future[i]<current[i]
		var accent = MINT if improved else RED
		if diff!="—":
			rect(916,y-20,94,27,"174139" if improved else "482c2b",4)
		text_fit(628,y,95,Loc.t(["기준 간격","채굴 반경","소모 체력"][i]),DIM,16)
		text_fit(726,y,85,fmt%current[i],PAPER,17,HORIZONTAL_ALIGNMENT_RIGHT)
		if not done:
			text_fit(818,y,91,fmt%future[i],PAPER if diff!="—" else DIM,17,HORIZONTAL_ALIGNMENT_RIGHT)
			text_fit(920,y,85,diff,accent if diff!="—" else DIM,16,HORIZONTAL_ALIGNMENT_RIGHT)
	if done:
		rect(616,235,403,112,"123c40")
		words(635,274,Loc.t("모든 단계 강화 완료"),GOLD,21)
		text_fit(635,316,361,g.workshop.SKILLS[index],MINT,17)
		rect(320,358,699,88,Palette.PANEL)
		words(337,395,Loc.t("내구도 %d%%")%f.service.durability(index),MINT,19)
		text_fit(337,425,665,Loc.t("장신구로 받는 강화 성공률 보너스   +%d%%p")%f.bonus(),DIM)
	else:
		var recipe = f.recipe(index)
		var k = recipe.keys()[0]
		var amount = f.available(k)
		var need = recipe[k]
		var cost = f.cost(index)
		rect(616,235,208,112,Palette.INSET)
		rect(832,235,187,112,Palette.INSET)
		text_fit(628,259,180,Loc.t("필요 재료"),GOLD,16)
		text_fit(668,289,94,g.LOOT[k],PAPER,17)
		text_fit(759,289,54,"%d/%d"%[amount,need],MINT if amount>=need else RED,17,HORIZONTAL_ALIGNMENT_RIGHT)
		var hint = Loc.t("표층 0~48m") if k<4 else g.Catalog.hint(k,g.expedition)
		if g.held.has(k): hint = g.keys.text(Loc.t("직접 보관 중   ·   Tab에서 보관 해제"))
		elif amount>=need: hint = Loc.t("준비 완료")
		text_fit(628,330,184,hint,MINT if amount>=need else DIM,15)
		text_fit(846,259,158,Loc.t("강화 비용"),GOLD,16)
		text_fit(846,291,158,g.hud.money(cost),PAPER if g.cash>=cost else RED,22)
		text_fit(846,330,160,Loc.t("잔액  ")+g.hud.money(g.cash-cost) if g.cash>=cost else g.hud.money(cost-g.cash)+Loc.t(" 부족"),MINT if g.cash>=cost else RED,16)
		rect(320,358,699,88,Palette.PANEL)
		var odds = f.odds(index)
		var left = 336.0
		for j in 3:
			var hue = [MINT,GOLD,RED][j]
			var x = 336+j*227
			text_fit(x,387,118,Loc.t(["성공","유지","1단계 하락"][j]),hue,17)
			text_fit(x+122,388,88,"%d%%"%odds[j],hue,23,HORIZONTAL_ALIGNMENT_RIGHT)
			if odds[j]>0: draw_rect(Rect2(left,397,6.67*odds[j],7),hue)
			left += 6.67*odds[j]
		text_fit(336,430,378,Loc.t("기본 %d%%   ·   보너스 +%d%%p   ·   재도전 +%d%%p")%[f.CHANCES[lv],f.bonus(),f.misses[index]*10],DIM,15)
		text_fit(715,430,288,Loc.t("유지·하락 시 다음 성공률 +10%p"),DIM,15,HORIZONTAL_ALIGNMENT_RIGHT)
	if confirming:
		rect(320,451,699,112,"423737")
		text_fit(338,479,660,Loc.t("강화를 확정할까요?"),GOLD,20)
		var needs = f.recipe(index)
		var k = needs.keys()[0]
		text_fit(338,514,660,Loc.t("소모    ")+Loc.t("%s %d개")%[g.LOOT[k],needs[k]]+"    ·    "+g.hud.money(f.cost(index)),PAPER,18)
		text_fit(338,546,660,Loc.t("재료와 비용은 매번 소모됩니다. 장비는 파괴되지 않습니다."),DIM,16)
		return
	if lv==0:
		text_fit(330,486,685,g.workshop.SKILLS[index]+"    ·    "+Loc.t("+1 달성 시 고속 기어와 확장 날 구입 가능"),MINT,17)
	if feedback.visible: return
	var note = Loc.t("재료와 비용은 매번 소모됩니다. 장비는 파괴되지 않습니다.")
	if not f.owned(index): note = f.source(index)
	elif done: note = Loc.t("현재 효과가 적용되어 있어요.")
	elif lv>0 and index!=g.equipped: note = Loc.t("부품을 바꾸려면 먼저 이 장비를 장착하세요.")
	elif lv>0 and not g.workshop.surface(): note = Loc.t("부품은 지상에서 구입할 수 있어요. 보유한 부품은 교체할 수 있어요.")
	text_fit(330,545,680,f.result if f.result!="" else note,GOLD if f.result!="" else DIM,16)
