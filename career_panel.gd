extends RefCounted

const Loc = preload("res://locales.gd")
var ui = preload("res://refinery_panel.gd").new()

func route(g):
	var goals = []
	if not g.relic: goals.append([Loc.t("타임캡슐"),g.layout.capsule_depth()])
	for i in g.expedition.chests.size():
		if goals.size()==3: break
		if not g.expedition.opened.has(i):
			goals.append([g.expedition.NAMES[i],g.expedition.depth(i)])
	if goals.size()<3: goals.append([Loc.t("500m 도달"),500])
	return goals

func draw(m):
	var g = m.game
	var c = g.career
	c.sync(g)
	var p = m.options
	m.balance.text = Loc.t("최고 깊이 %.1fm   ·   발견 %d종   ·   조사 %d회") % [g.progress.record,g.discovered.size(),c.shifts]
	if m.shop==m.ENDING:
		m.title.text = Loc.t("반대편의 빛")
		var sky = preload("res://daybreak.gd").new()
		p.add_child(sky)
		sky.begin(g.tool.reduced)
		m.info.text = Loc.t("마지막 암벽 너머로 해가 뜹니다. 이제 심층 조사를 시작할 수 있어요.")
		m.choice(Loc.t("광부 수첩"),m.show_page.bind(m.CAREER))
		m.close.text = Loc.t("계속 탐험하기   [Esc]")
		return
	if m.shop==m.ACHIEVEMENTS:
		m.title.text = Loc.t("업적   %d / %d") % [c.unlocked.size(),c.IDS.size()]
		var grid = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",18)
		p.add_child(grid)
		var rows = c.tasks(g)
		for i in rows.size():
			var t = rows[i]
			var done = c.unlocked.has(c.IDS[i])
			var box = VBoxContainer.new()
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(box)
			ui.line(box,("★  " if done else "◇  ")+t[0],"ffcf6b" if done else "c0d8dd")
			ui.line(box,t[1]+"   %d / %d" % [t[3] if done else t[2],t[3]],"a7c4cd",15)
		m.choice(Loc.t("광부 수첩"),m.show_page.bind(m.CAREER))
		m.info.text = Loc.t("이 광산에 저장된 업적입니다.")
		return
	m.title.text = Loc.t("광부 수첩")
	var surface = not g.travel.underground()
	if not c.first:
		ui.line(p,Loc.t("첫 탐사"),"ffcf6b",23)
		var steps = [Loc.t("F로 주운 광물을 매입소에서 판매"),Loc.t("강철 곡괭이 또는 드릴 마련"),Loc.t("10m까지 계단식으로 채굴"),Loc.t("지상으로 복귀")]
		var done = [g.guide.sold,g.steel or g.drill,g.progress.record>=10,surface and c.trained(g)]
		for i in steps.size():
			ui.line(p,("✓  " if done[i] else "%d   " % (i+1))+g.keys.text(steps[i]),"70dfbf" if done[i] else "f5eed8")
		m.choice(Loc.t("사다리 1개 받기"),c.claim.bind(g,-1)).disabled = not done[3]
	elif not c.ended:
		ui.line(p,Loc.t("첫 탐사 완료   ·   사다리 지급 완료"),"70dfbf")
		ui.line(p,g.keys.text(Loc.t("Z로 사다리 설치   ·   W로 오르기")),"ffcf6b",22)
		var depth = 0 if g.lodge.inside else clampi(roundi(0.5-g.player.position.y),0,500)
		for goal in route(g):
			var diff = goal[1]-depth
			var direction = Loc.t("주변 탐색") if abs(diff)<=2 else ("↓ " if diff>0 else "↑ ")+str(abs(diff))+" m"
			ui.line(p,"%s   ·   %d m     %s" % [goal[0],goal[1],direction])
		var links = HBoxContainer.new()
		p.add_child(links)
		m.choice(Loc.t("지하 지도"),g.atlas.open,links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.choice(Loc.t("탐험 준비"),g.travel.open.bind(0),links).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.ended:
		ui.line(p,Loc.t("심층 조사 #%d   ·   보상 %d원") % [c.shifts+1,c.payout()],"ffcf6b",22)
		ui.line(p,g.keys.text(Loc.t("%dm 이상에서 새로 채굴한 광물을 F로 수집   %d / %d") % [c.depth(),c.samples,c.required()]))
		m.choice(Loc.t("지상에서 조사비 받기"),c.claim.bind(g,c.shifts)).disabled = not surface or c.samples<c.required()
		m.choice(Loc.t("엔딩 다시 보기"),m.show_page.bind(m.ENDING))
	m.choice(Loc.t("업적   %d / %d") % [c.unlocked.size(),c.IDS.size()],m.show_page.bind(m.ACHIEVEMENTS))
	m.info.text = Loc.t("조사한 광물은 그대로 보유합니다.") if c.ended else (g.guide.return_tip() if not surface else Loc.t("출발 전 사다리나 귀환석을 준비하세요."))
