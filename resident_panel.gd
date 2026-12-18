extends RefCounted

const Loc = preload("res://locales.gd")

const Offer = preload("res://shop_offer.gd")
const Icon = preload("res://loot_icon.gd")
var social
var tab = 0
var selected = -1
var origin = -1
var note = ""
var words = ""

func open(person=-1,source=-1):
	origin = source
	go(0,person)

func go(section,person=-1):
	tab = section
	selected = person
	note = ""
	words = ""
	var m = social.game.menu
	m.show_page(m.LIFE)

func row(m):
	var group = HBoxContainer.new()
	group.add_theme_constant_override("separation",8)
	m.options.add_child(group)
	return group

func button(m,parent,label,callback):
	var b = m.choice(label,callback,parent)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func decorate(b,kind):
	var icon = Icon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	icon.set_kind(kind)

func draw(m):
	var g = social.game
	var s = social
	var minutes = floori(g.day_time*1440)
	m.title.text = [Loc.t("마을 사람들"),s.FESTIVALS[s.host()],Loc.t("기념품 제작대")][tab]
	m.balance.text = Loc.t("%d일째    %02d시 %02d분     ·     축제 도장  %d개     ·     단짝  %d / 5") % [s.day,minutes/60,minutes%60,s.stamps,close_friends()]
	var nav = row(m)
	for i in 3:
		var b = button(m,nav,[Loc.t("주민 수첩"),Loc.t("축제 진행 중") if s.festival() else Loc.t("저녁 축제"),Loc.t("특별 제작")][i],go.bind(i))
		if i==tab:
			b.add_theme_stylebox_override("normal",m.style("86502a"))
			b.add_theme_color_override("font_color",Color("ffe4ab"))
	if tab==0 and selected<0: roster(m)
	elif tab==0: profile(m,selected)
	elif tab==1: party(m)
	else: crafts(m)
	if not note.is_empty(): m.info.text = note
	if origin>=0 or origin==-9:
		m.close.text = (Loc.t("집 관리") if origin==-9 else g.SHOPS[origin])+Loc.t("로 돌아가기   [Esc]")

func close_friends():
	var count = 0
	for i in 5:
		if social.rank(i)==3: count += 1
	return count

func benefit(i):
	return (Loc.t("매입가 +%d%%") if i==0 else Loc.t("구매 할인 %d%%")) % (social.rank(i)*5)

func roster(m):
	var s = social
	var g = s.game
	m.info.text = Loc.t("주민을 선택해서 선물과 부탁을 확인하세요.   ·   선물은 매일 한 번씩")
	for i in 5:
		var b = m.choice("",go.bind(0,i))
		var title = m.PEOPLE[i]+"    ·    "+g.SHOPS[i]
		var detail = Loc.t("좋아하는 선물   ")+g.LOOT[s.FAVORITES[i]]+Loc.t("     ·     이야기  %d / 2") % s.chapters[i]
		var status = benefit(i) if s.rank(i)>0 else Loc.t("호감도 20부터 혜택")
		if s.gifted[i]: status = Loc.t("오늘 선물 완료")
		Offer.new().summary(b,g,title,detail,"%s   %d / 100" % [s.RANKS[s.rank(i)],s.points[i]],status)
		b.get_node("Offer").inset = 59
		decorate(b,s.FAVORITES[i])

func materials(needs):
	var parts = []
	for k in needs: parts.append("%s %d/%d" % [social.game.LOOT[k],social.free_count(k),needs[k]])
	return "    ".join(parts)

func profile(m,i):
	var s = social
	var g = s.game
	var rank = s.rank(i)
	var chapter = s.chapters[i]
	var story = s.STORIES[i][mini(chapter,1)]
	var here = s.present(i)
	m.title.text = "%s    ·    %s   %d / 100" % [m.PEOPLE[i],s.RANKS[rank],s.points[i]]
	m.balance.text = benefit(i)+"     ·     "+(Loc.t("최고 단계") if rank==3 else Loc.t("다음 단계까지 %d") % (s.STEPS[rank+1]-s.points[i]))+Loc.t("     ·     도장 %d개") % s.stamps
	m.info.text = Loc.t("보관·제작·납품·강화 재료 제외   ·   선물은 하루 한 번") if here else g.SHOPS[i]+Loc.t(" 앞에서 선물과 부탁을 전달할 수 있어요.")
	var bar = ProgressBar.new()
	bar.custom_minimum_size.y = 10
	bar.show_percentage = false
	bar.value = s.points[i]
	for key in ["background","fill"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("315262" if key=="background" else m.dialogue.ACCENTS[i])
		style.set_corner_radius_all(6)
		bar.add_theme_stylebox_override(key,style)
	m.options.add_child(bar)
	var gifts = row(m)
	for k in [s.FAVORITES[i],0]:
		var gain = mini(100-s.points[i],25 if k else 12)
		var label = Loc.t("%s  1개 선물   +%d\n%s   ·   사용 가능 %d개") % [g.LOOT[k],gain,Loc.t("가장 좋아함") if k else Loc.t("일반 선물"),s.free_count(k)]
		if s.gifted[i] or gain==0: label = g.LOOT[k]+"\n"+(Loc.t("오늘 선물 완료") if s.gifted[i] else Loc.t("호감도 최대"))
		var b = button(m,gifts,label,s.gift.bind(i,k))
		decorate(b,k)
		b.disabled = not here or s.gifted[i] or gain<=0 or s.free_count(k)==0
	var line = story[3] if chapter==2 else story[1]
	m.dialogue.present(i,m.PEOPLE[i],words if words else line)
	m.dialogue.more.hide()
	m.dialogue.bond.hide()
	m.dialogue.custom_minimum_size.y = 395
	if chapter<2:
		var b = m.choice("",s.deliver.bind(i,chapter))
		var reason = Loc.t("전달하기")
		if rank<chapter+1: reason = Loc.t("호감도 %d 필요") % s.STEPS[chapter+1]
		elif not here: reason = g.SHOPS[i]+Loc.t(" 방문")
		elif not s.enough(story[2]): reason = Loc.t("재료 부족")
		var prize = Loc.t("도장 +1")
		if s.points[i]<100: prize = Loc.t("호감도 +%d   ·   ") % mini(25,100-s.points[i])+prize
		if i==2 and chapter==1: prize += Loc.t("   ·   빵 +1")
		Offer.new().summary(b,g,Loc.t("%d화    %s") % [chapter+1,story[0]],materials(story[2]),reason,prize)
		b.disabled = not s.can_deliver(i,chapter)
	if chapter>0 or not words.is_empty():
		var history = row(m)
		if chapter<2:
			button(m,history,Loc.t("현재 부탁 듣기"),m.dialogue.say.bind(story[1]))
		for j in chapter:
			button(m,history,Loc.t("%d화   %s   ✓") % [j+1,s.STORIES[i][j][0]],m.dialogue.say.bind(s.STORIES[i][j][3]))
	var actions = row(m)
	button(m,actions,Loc.t("주민 목록"),go.bind(0))
	if here: button(m,actions,g.SHOPS[i]+Loc.t(" 거래하기"),m.show_page.bind(i))

func party(m):
	var s = social
	var g = s.game
	m.info.text = Loc.t("매일 17~22시   ·   오늘의 주최자 ")+m.PEOPLE[s.host()]+Loc.t("   ·   하루 한 번")
	if s.won:
		m.choice(Loc.t("오늘의 짝 맞추기 완료   ·   특별 제작 보기"),go.bind(2))
		m.info.text = Loc.t("내일 열리는 축제   ·   ")+s.FESTIVALS[s.day%5]
		return
	if not s.can_play():
		var label = Loc.t("축제 시간에 마당에서 N을 누르세요.")
		if s.festival(): label = Loc.t("축제 진행 중   ·   마당에서 N으로 참여")
		elif g.day_time<17.0/24: label = Loc.t("집에서 저녁까지 쉬기   ·   생산 시간은 건너뜁니다")
		var b = m.choice("",s.rest)
		Offer.new().summary(b,g,Loc.t("광물 짝 맞추기"),label,Loc.t("축제 도장 +1"),m.PEOPLE[s.host()]+Loc.t(" 호감도 최대 +15"))
		b.disabled = not g.lodge.inside or g.day_time>=17.0/24
		return
	s.deal()
	m.info.text = Loc.t("광물 네 쌍을 찾으세요.   ·   ")+m.PEOPLE[s.host()]+Loc.t(" 호감도 최대 +15   ·   도장 +1")
	for j in 2:
		var group = row(m)
		for k in 4:
			var index = j*4+k
			var kind = s.cards[index]
			var face = index in s.flipped or index in s.matched
			var b = button(m,group,"    "+g.LOOT[kind] if face else "✦   %d" % (index+1),s.flip.bind(index))
			b.custom_minimum_size.y = 88
			if face:
				decorate(b,kind)
				b.add_theme_stylebox_override("normal",m.style("8a552c"))
			if index in s.matched:
				b.disabled = true
				b.add_theme_stylebox_override("disabled",m.style("15594f"))
				b.add_theme_color_override("font_disabled_color",Color("a5f1cc"))

func crafts(m):
	var s = social
	var g = s.game
	m.info.text = Loc.t("제작 즉시 영구 적용   ·   보관분 제외") if g.lodge.inside else Loc.t("도장은 주민 부탁과 축제에서 받아요. 집 안에서 제작하세요.")
	for i in 3:
		var item = s.CRAFTS[i]
		var b = m.choice("",s.craft.bind(i))
		var reason = Loc.t("제작하기")
		if s.crafted[i]: reason = Loc.t("적용 중")
		elif not g.lodge.inside: reason = Loc.t("집에서 제작")
		elif s.stamps<item[2]: reason = Loc.t("도장 부족")
		elif not s.enough(item[1]): reason = Loc.t("재료 부족")
		Offer.new().summary(b,g,item[0]+"    ·    "+item[3],materials(item[1]),reason,Loc.t("도장 %d개") % item[2] if not s.crafted[i] else Loc.t("완성"))
		b.disabled = not s.can_craft(i)
