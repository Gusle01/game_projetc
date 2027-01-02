extends RefCounted

const Loc = preload("res://locales.gd")
const View = preload("res://gear_view.gd")
const BENEFITS = ["", "현무암 채굴", "흑요석 채굴", "흑요석 채굴"]
const SOURCES = ["폐광층 49~99m", "지열층 251~300m", "용암층 370~439m"]

func draw(w):
	var m = w.menu
	var g = m.game
	var p = g.forge.pick
	var i = p.tier
	var next = mini(i+1,3)
	var line = w.refinery_panel.line
	var cash = g.hud.money
	var path = HBoxContainer.new()
	m.options.add_child(path)
	for n in 4:
		var slot = PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_stylebox_override("panel",m.style("18584f" if n<=i else "27383f"))
		path.add_child(slot)
		line.call(slot,("✓ " if n<=i and g.steel else "")+Loc.t(p.HEADS[n]),"8ee4c6" if n<=i else ("ffdb93" if n==next else "adc0c7"),17)
	var card = PanelContainer.new()
	card.add_theme_stylebox_override("panel",m.style("101e25"))
	m.options.add_child(card)
	var row = HBoxContainer.new()
	card.add_child(row)
	var preview = View.new()
	row.add_child(preview)
	preview.custom_minimum_size = Vector2(258,198)
	preview.present(1,g.forge.ranks[1],g.forge.ranks[1],g.workshop.selected[1],false,g.tool.reduced,g.engraving.tiers[1],next,g.forge.service.parts[1])
	preview.viewport.size = Vector2i(516,396)
	var column = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",9)
	row.add_child(column)
	line.call(column,Loc.t(p.NAMES[next])+"  +%d"%g.forge.ranks[1],"ffda8c",23)
	line.call(column,Loc.t(BENEFITS[next])+"    ·    "+Loc.t("간격 −%d%%   반경 +%.2fm")%[roundi(100*(1-p.INTERVAL[next])),p.REACH[next]],"95e4cb",17)
	if i==3:
		line.call(column,Loc.t("재질 개량 완료"),"ffda8c",20)
		m.info.text = Loc.t("강화 단계와 각인, 장착 부품은 유지됩니다.")
		return
	line.call(column,Loc.t("주괴 유효 성분   %s   %d / %d g")%[g.LOOT[p.METALS[i]],p.deposited,p.GRAMS[i]],"8de9c2" if p.deposited==p.GRAMS[i] else "e0e6e8")
	line.call(column,"%s   %d / 2    ·    %s"%[g.LOOT[p.ITEMS[i]],p.available(g),Loc.t(SOURCES[i])],"8de9c2" if p.available(g)>=2 else "e0e6e8")
	line.call(column,Loc.t(p.SUPPLY[i])+"    ·    "+cash.call(p.FEES[i]),"dbc6a7",16)
	var grams = p.portion(g)
	var supply = g.LOOT[p.METALS[i]]
	if p.deposited<p.GRAMS[i]:
		var source = Loc.t("표층 0~48m") if i==1 else Loc.t("폐광층 49~99m")
		var note = Loc.t("주괴 원료   %s   ·   %s")%[supply,source]
		if not g.refinery.batch.is_empty():
			var lot = g.refinery.batch
			note += "     /     "+Loc.t("가공실")+"   "+g.LOOT[lot.kind]+"   "+[Loc.t("원석"),Loc.t("분쇄광"),Loc.t("정광"),Loc.t("주괴")][lot.stage]
		line.call(m.options,note,"b9cdd4",16)
	if grams>0:
		var lot = g.refinery.batch.duplicate()
		w.button(Loc.t("주괴에서 %d g 투입   ·   남는 유효 성분 %d g")%[grams,lot.metal-grams],p.deposit.bind(g,i,lot),not p.at_bench(g))
	elif p.deposited<p.GRAMS[i]:
		var link = Loc.t("가공실에서 %s 주괴 만들기")%supply if g.refinery.batch.is_empty() else Loc.t("광석 가공실")
		m.choice(link,w.open.bind(m,3))
	var material = p.SUPPLEMENTS[i]
	w.button(Loc.t("%s 1개 사용   ·   %s")%[g.LOOT[material],cash.call(p.fee(true))]+"    /    "+g.Catalog.hint(material),w.smith.bind(p.craft.bind(g,i,true)),not p.ready(g,true))
	var action = w.button(Loc.t("확정 개량   ·   %s")%cash.call(p.FEES[i]),w.smith.bind(p.craft.bind(g,i)),not p.ready(g))
	action.add_theme_stylebox_override("normal",m.style("197463"))
	if not g.steel: m.info.text = Loc.t("철물점에서 강철 곡괭이를 먼저 구입하세요.")
	elif not g.lodge.inside: m.info.text = Loc.t("집 안에서 주괴를 투입하고 개량할 수 있어요.")
	elif g.refinery.installed<4: m.info.text = Loc.t("광석 가공실에 용광로까지 설치하세요.")
	elif p.ready(g): m.info.text = Loc.t("강화 단계와 각인, 장착 부품은 유지됩니다.")
	else: m.info.text = Loc.t("주괴 투입은 취소할 수 없어요. 보관·예약한 광물은 제외됩니다.")
