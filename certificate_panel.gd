extends RefCounted

const Loc = preload("res://locales.gd")
const Specimen = preload("res://specimen.gd")
const Cut = preload("res://gem_cut.gd")
var bench
var selected = 0
var menu
var view

func row(parent):
	var box = HBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	parent.add_child(box)
	return box

func label(parent,text,size_px,ink,expand=false):
	var node = Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size",size_px)
	node.add_theme_color_override("font_color",Color(ink))
	if expand: node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(node)
	return node

func choose(id):
	selected = id
	menu.refresh()

func pin():
	var g = menu.game
	var q = g.quality
	if not g.lodge.inside or not q.certificates.has(selected): return
	var kind = q.certificates[selected].kind
	if q.exhibits.get(kind)==selected:
		q.exhibits.erase(kind)
	else:
		q.exhibits[kind] = selected
	var ids = g.discovered.keys()
	ids.sort()
	g.lodge.page = maxi(0,int(ids.find(kind)/6))
	g.lodge.refresh_gallery()
	g.SaveData.write(g)
	menu.refresh()

func render(m):
	menu = m
	var g = m.game
	var q = g.quality
	var all = q.certificates
	m.card.custom_minimum_size.x = 802
	m.title.text = Loc.t("원석 감정서")
	m.balance.text = Loc.t("기록 %d개   ·   광물 %d종")%[all.size(),q.champions.size()]
	m.info.text = Loc.t("판매 후에도 감정서와 전시용 복제품이 남습니다.")
	if all.is_empty():
		m.info.text = Loc.t("직접 채굴한 원석을 주우면 감정서가 등록됩니다.")
		return
	if not all.has(selected): selected = all.keys().back()
	var cert = all[selected]
	var kind = cert.kind
	var types = q.champions.keys()
	var ids = []
	var gems = []
	for id in all:
		var entry = all[id]
		if entry.has("gem") and not entry.gem.sold or Cut.available(g,id): gems.append(id)
		if all[id].kind==kind: ids.append(id)
	var nav = row(m.options)
	var pos = types.find(kind)
	for delta in [-1,1]:
		if delta==1:
			var name_label = label(nav,g.LOOT[kind],25,"ffda87",true)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var next = types[posmod(pos+delta,types.size())]
		m.choice(Loc.t("◀ 이전 광물" if delta<0 else "다음 광물 ▶"),choose.bind(q.champions[next].grade),nav).disabled = types.size()==1
	if gems.size()>1 or (gems.size()==1 and selected!=gems[0]):
		var alternate = gems[(gems.find(selected)+1)%gems.size()]
		m.choice(Loc.t("다음 보석"),choose.bind(alternate),nav)
	var body = row(m.options)
	var cell = g.assay.source(cert.tag)
	view = Specimen.new()
	body.add_child(view)
	view.setup(g,kind,-1,cert.grade,cell)
	view.custom_minimum_size = Vector2(300,253)
	view.vp.size = Vector2i(600,506)
	view.frame_stone()
	view.set_finish(float(cert.lot.y)/cert.lot.x,1.0 if cert.get("finish",0) or cert.tag%g.assay.STRIDE>=3 else 0.0)
	var facts = VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation",9)
	body.add_child(facts)
	var heading = row(facts)
	label(heading,"#%05d"%selected,20,"89e1d2",true)
	label(heading,cert.date+"    ·    %d m"%maxi(0,-cell.y),17,"c3d9df")
	var form = [Loc.t("원석"),Loc.t("깨진 원석"),Loc.t("온전한 원석")][cert.tag%3]
	label(facts,q.label(cert.grade)+"   ·   "+form,21,q.COLORS[cert.grade])
	var premium = int((cert.tag%g.assay.STRIDE)/3)
	label(facts,Loc.t("감정 완료  +%d%%")%premium if premium else Loc.t("채굴 기록   ·   현장 감정 전"),16,"bbcfd7")
	var stats = row(facts)
	label(stats,"%d g"%cert.lot.x,32,"f7fcff",true)
	label(stats,Loc.t("순도 %.1f%%")%(100.0*cert.lot.y/cert.lot.x),30,"84ebcb")
	var bar = ProgressBar.new()
	bar.custom_minimum_size.y = 8
	bar.show_percentage = false
	bar.value = 100.0*cert.lot.y/cert.lot.x
	for key in ["background","fill"]:
		var style = m.style("244955" if key=="background" else "72dfbb",4)
		style.set_content_margin_all(0)
		bar.add_theme_stylebox_override(key,style)
	facts.add_child(bar)
	var browse = row(facts)
	var index = ids.find(selected)
	for delta in [-1,1]:
		if delta==1:
			var n = label(browse,"%d / %d"%[index+1,ids.size()],18,"cee2e9",true)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.choice("◀" if delta<0 else "▶",choose.bind(ids[posmod(index+delta,ids.size())]),browse).disabled = ids.size()==1
	var records = row(m.options)
	var winners = q.champions[kind]
	var heavy = all[winners.mass].lot
	var pure = all[winners.purity].lot
	var captions = [Loc.t("최대 중량")+"  %d g"%heavy.x,Loc.t("최고 순도")+"  %.1f%%"%(100.0*pure.y/pure.x),Loc.t("최고 등급")+"  "+q.label(all[winners.grade].grade)]
	for i in 3:
		var target = winners[["mass","purity","grade"][i]]
		var b = m.choice(captions[i],choose.bind(target),records)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",17)
		m.select_tab(b,target==selected)
	var actions = row(m.options)
	var stage = cert.get("finish",0)
	var caption = [Loc.t("세척 · 연마"),Loc.t("세척 완료 · 연마하기"),Loc.t("연마 완료")][stage]
	if stage<2 and not q.carrying(selected): caption = Loc.t("가방에 원석 필요")
	var cutting = stage==2 and kind in Cut.KINDS
	if cutting:
		if cert.has("gem"):
			caption = Cut.name_of(cert.gem.style)+"  %d g"%cert.gem.grams
			m.info.text = Loc.t("판매 완료" if cert.gem.sold else "보석 보관 중")+"   ·   "+Loc.t("아래 수치는 원석 기록입니다.")
		elif not q.carrying(selected): caption = Loc.t("가방에 원석 필요")
		elif not Cut.available(g,selected): caption = Loc.t("보관 중인 원석")
		else: caption = Loc.t("보석 세공")
	var start = m.choice(caption,m.show_page.bind(m.CUTTING if cutting else m.LAPIDARY),actions)
	start.disabled = not g.lodge.inside or (not cert.has("gem") and not Cut.available(g,selected) if cutting else stage==2 or not q.carrying(selected))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var other = q.next_unfinished(selected)
	if other:
		m.choice(Loc.t("다음 작업 원석"),choose.bind(other),actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.choice(Loc.t("전시 해제" if q.exhibits.get(kind)==selected else "박물관에 복제품 전시"),pin,actions).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func work(m,cutting=false):
	menu = m
	m.card.custom_minimum_size.x = 802
	var g = m.game
	m.title.text = Loc.t("원석 세척과 연마")
	m.info.text = Loc.t("단계를 마칠 때마다 저장됩니다. 중량과 순도는 유지됩니다.")
	m.choice(Loc.t("원석 감정서"),m.show_page.bind(m.CERTIFICATES))
	var saved = g.quality.certificates.get(selected,{})
	var allowed = (saved.has("gem") or Cut.available(g,selected)) if cutting else g.quality.carrying(selected)
	if not g.lodge.inside or not allowed:
		m.info.text = Loc.t("가방에 원석 필요")
		return
	var cert = g.quality.certificates[selected]
	m.balance.text = "%s    #%05d    ·    %d g    ·    %.1f%%"%[g.LOOT[cert.kind],selected,cert.lot.x,100.0*cert.lot.y/cert.lot.x]
	var body = row(m.options)
	m.options.move_child(body,0)
	if cutting:
		m.title.text = Loc.t("보석 세공")
		m.info.text = Loc.t("드래그로 회전 · 휠로 확대 · 더블 클릭으로 초기화") if saved.has("gem") else Loc.t("확정하면 원석은 보석으로 바뀌며 되돌릴 수 없습니다.")
		bench = preload("res://cutting_table.gd").new()
	else: bench = preload("res://lapidary.gd").new()
	body.add_child(bench)
	var details = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details.add_theme_constant_override("separation",16)
	body.add_child(details)
	bench.begin(self,details,cert)
