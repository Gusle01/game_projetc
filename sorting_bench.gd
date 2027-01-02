extends HBoxContainer

const Loc = preload("res://locales.gd")
var menu
var game
var kind
var lot
var view
var action
var lens
var scale_label
var readout
var summary
var hint
var rows = []
var guide
var stage = 0
var mask = 15
var offer = {}
var busy = false
var raised = 0.0
var holding = false
var measured = false
var sieve_button

func setup(m,id):
	menu = m
	game = m.game
	kind = id
	lot = game.assay.split(game,kind)
	var panel = m.assay_panel
	m.title.text = Loc.t("수작업대")+"   ·   "+game.LOOT[kind]
	m.balance.text = Loc.t("최고 등급 한 개   ·   %s   ·   원석 %d g   ·   순도 %.1f%%") % [game.quality.label(lot.grade),lot.raw.x,100.0*lot.raw.y/lot.raw.x]
	m.close.text = Loc.t("일괄 감정으로")+"   [Esc]"
	m.info.text = Loc.t("판매 확정 전에는 원석이 소모되지 않습니다.")
	add_theme_constant_override("separation",20)
	var left = VBoxContainer.new()
	add_child(left)
	view = preload("res://bench_view.gd").new()
	left.add_child(view)
	view.prepare(game,kind,lot)
	view.piece_chosen.connect(toggle_piece)
	view.placed.connect(on_placed)
	view.set_finish(float(lot.raw.y)/lot.raw.x,0)
	var controls = HBoxContainer.new()
	left.add_child(controls)
	lens = m.choice(Loc.t("확대경")+"   ×2.4",toggle_lens,controls)
	lens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sieve_button = m.choice("",sift,controls)
	sieve_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sieve_button.hide()
	lens.toggle_mode = true
	lens.add_theme_stylebox_override("pressed",m.style("94652b"))
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel",m.style("112e38"))
	add_child(card)
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation",8)
	card.add_child(right)
	scale_label = panel.label(right,Loc.t("정밀 저울"),16,"90b9c8")
	readout = panel.label(right,"",28,"85ebca")
	summary = panel.label(right,"",17,"ffdc98")
	hint = panel.label(right,"",17,"deeff2")
	action = m.choice("",advance,right)
	action.button_down.connect(raise_hammer)
	action.button_up.connect(release_hammer)
	set_process(false)
	guide = panel.label(right,"",16,"acced2")
	for i in 4:
		var b = m.choice("",toggle_piece.bind(i),right)
		b.mouse_entered.connect(focus_piece.bind(i))
		b.mouse_exited.connect(focus_piece.bind(-1))
		b.focus_entered.connect(focus_piece.bind(i))
		b.focus_exited.connect(focus_piece.bind(-1))
		b.add_theme_font_size_override("font_size",17)
		b.hide()
		rows.append(b)
	update_scale()

func on_placed():
	game.sound.play("thud")
	update_scale()

func toggle_lens():
	view.lens.set_shader_parameter("active",lens.button_pressed)
	view.refresh()

func raise_hammer():
	if busy or stage not in [1,2] or view.quiet: return
	holding = true
	view.begin_motion()
	set_process(true)

func _process(dt):
	raised = minf(0.32,raised+dt*0.87)
	view.strike_pose(raised)
	if raised>=0.32: set_process(false)

func release_hammer():
	if not holding: return
	holding = false
	set_process(false)
	# A release outside the button cancels the stroke.
	cancel_raise.call_deferred()

func cancel_raise():
	if busy or holding or not is_inside_tree(): return
	raised = 0.0
	view.strike_pose(1.0)
	view.moving = false

func advance():
	if busy or stage>=3 or not is_inside_tree(): return
	set_process(false)
	holding = false
	busy = true
	action.disabled = true
	view.begin_motion()
	if stage==0:
		if not view.seated: view.place()
		if view.quiet:
			wash_finish()
			finish_action()
		else:
			var wash = create_tween()
			wash.tween_method(view.rinse,0.0,0.22,0.84)
			wash.tween_callback(wash_finish)
			wash.tween_method(wash_motion,0.22,0.66,2.04)
			wash.tween_method(view.rinse,0.66,1.0,1.22)
			wash.tween_callback(finish_action)
	elif view.quiet:
		impact()
		finish_action()
	else:
		var swing = create_tween()
		swing.tween_method(view.strike_pose,raised,0.61,0.56-raised)
		swing.tween_callback(impact)
		swing.tween_method(view.strike_pose,0.61,1.0,0.37)
		swing.tween_callback(finish_action)

func wash_motion(t):
	view.rinse(t)
	if view.station.on_scale and not measured:
		measured = true
		var mass = lot.raw.x-lot.mud
		readout.text = "%d g     /     %.1f%%" % [mass,100.0*lot.raw.y/mass]
		summary.text = Loc.t("유효 성분 %d g   ·   불순물 %d g") % [lot.raw.y,mass-lot.raw.y]
		game.sound.play("thud")

func wash_finish():
	game.sound.play("drip")
	if view.quiet: view.set_finish(float(lot.raw.y)/(lot.raw.x-lot.mud),0.94)
	else: hint.text = Loc.t("물에 담가 흙을 씻는 중")

func impact():
	if not is_inside_tree(): return
	game.sound.play("steel" if stage==1 else "fracture")
	if stage==1:
		view.finish.set_shader_parameter("crack",0.94)
		view.refresh()
	else: view.split(lot.parts)

func finish_action():
	if not is_inside_tree(): return
	stage += 1
	view.moving = false
	raised = 0.0
	busy = false
	action.disabled = false
	update_scale()

func sift():
	if stage!=3 or busy or lot.sifted or not is_inside_tree(): return
	if lot!=game.assay.split(game,kind):
		update_scale()
		return
	busy = true
	offer = {}
	menu.action.disabled = true
	sieve_button.disabled = true
	lens.button_pressed = false
	toggle_lens()
	lens.disabled = true
	for row in rows: row.disabled = true
	hint.text = Loc.t("체를 흔들어 자갈을 거르는 중")
	game.sound.play("earth_fall")
	if view.quiet:
		finish_sift()
		return
	view.begin_motion()
	view.start_sift()
	var motion = create_tween()
	motion.tween_method(view.sift_pose,0.0,1.0,2.65)
	motion.tween_callback(finish_sift)

func finish_sift():
	if not is_inside_tree(): return
	view.moving = false
	busy = false
	lens.disabled = false
	for row in rows: row.disabled = false
	if lot==game.assay.split(game,kind):
		lot = game.assay.split(game,kind,true)
		view.screened(lot.parts)
		game.sound.play("thud")
	update_scale()

func toggle_piece(i):
	if busy or stage!=3 or not is_inside_tree(): return
	mask ^= 1<<i
	update_scale()

func focus_piece(i):
	if not busy and stage==3 and is_inside_tree(): view.highlight(mask,i)

func update_scale():
	var raw = lot.raw
	var grams = raw.x if stage==0 else raw.x-lot.mud
	var metal = raw.y
	scale_label.text = Loc.t("선택한 조각 합계") if stage==3 else Loc.t("정밀 저울")
	menu.action.visible = stage==3
	action.visible = stage<3
	guide.visible = stage<3
	if stage<3:
		guide.text = Loc.t("원석 판매가 %s   ·   선별비 무료") % game.hud.money(game.social.sale(game.quality.market(kind,game.quality.assessed(kind,lot.grade,lot.tag))))
		guide.text += "\n"+Loc.t("정밀 선별 Lv.%d  ·  손실분 %d%% 회수") % [game.assay.skill(),3*game.assay.skill()]
		if game.assay.skill()<5: guide.text += "\n"+Loc.t("다음 단계까지 %d개 판매") % (3-game.assay.hand_sales%3)
		action.text = [Loc.t("물과 솔로 씻기"),Loc.t("정 내리치기")+"   1 / 2",Loc.t("정 내리치기")+"   2 / 2"][stage]
		summary.text = Loc.t("유효 성분 %d g   ·   불순물 %d g") % [metal,grams-metal]
		hint.text = Loc.t("드래그 회전 · 휠 확대") if stage==0 else Loc.t("흙 %d g 제거   ·   눌렀다 놓으면 타격") % lot.mud
		if not view.seated: hint.text = Loc.t("원석을 가운데로 끌어 놓기")
	else:
		if lot!=game.assay.split(game,kind,lot.sifted):
			offer = {}
			menu.action.disabled = true
			menu.action.text = Loc.t("다음 광석 감정")
			menu.info.text = Loc.t("가방 구성이 바뀌었어요. 다시 감정하세요.")
			return
		sieve_button.show()
		sieve_button.disabled = lot.sifted
		sieve_button.text = Loc.t("자갈 %d g 제거")%lot.gravel if lot.sifted else Loc.t("체질하기  ·  가산율 +%d%%")%(5+2*game.assay.skill())
		offer = game.assay.bench_quote(game,kind,mask,lot.sifted)
		grams = offer.get("output",0)
		metal = offer.get("recovered",0)
		for i in 4:
			var part = lot.parts[i]
			var selected = bool(mask & (1<<i))
			var b = rows[i]
			b.show()
			b.text = ("✓  " if selected else "–  ")+["A","B","C","D"][i]+"       %d g      ·      %.1f%%" % [part.x,100.0*part.y/part.x]
			b.add_theme_stylebox_override("normal",menu.style("19665a" if selected else "243e49"))
		view.highlight(mask,-1)
		hint.text = Loc.t("선택한 조각만 판매하며 나머지는 폐기됩니다.")
		menu.info.text = Loc.t("조각 클릭으로 선택 · 해제   ·   순도 80% 이상 가산금")
		menu.action.disabled = offer.is_empty()
		if offer.is_empty():
			summary.text = Loc.t("조각을 한 개 이상 선택하세요.")
			menu.action.text = summary.text
		else:
			if offer.reclaimed>0:
				scale_label.text = Loc.t("숙련 회수 +%d g 포함") % offer.reclaimed
			var diff = offer.net-offer.unworked
			summary.text = Loc.t("원석 대비 손익 %s") % (("+" if diff>=0 else "−")+game.hud.money(absi(diff)))+"   ·   "+Loc.t("회수율 %.1f%%") % (100*offer.recovery)
			menu.action.text = Loc.t("선별 후 판매")+"   ·   "+Loc.t("실수령 %s") % game.hud.money(offer.cash)
			if offer.debt>0: menu.action.text += "   ·   "+Loc.t("구조비 %s") % game.hud.money(offer.debt)
	readout.text = "%d g     /     %.1f%%" % [grams,100.0*metal/maxi(1,grams)]
