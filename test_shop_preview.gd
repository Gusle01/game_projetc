extends SceneTree

const Loc = preload("res://locales.gd")

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	var summary = m.dialogue.summary
	g.cash = 1000
	m.show_page(2)
	m.select_quantity(3)
	assert(summary.fallback[3]==850 and g.bread==0)
	m.confirm()
	assert(summary.receipt.slice(2)==[1000,850] and g.bread==3)
	m.show_page(1)
	assert(summary.receipt.is_empty())
	var steel = m.options.get_child(1)
	steel.grab_focus()
	assert(summary.preview[3]==630 and not g.steel)
	steel.pressed.emit()
	assert(summary.receipt.slice(2)==[850,630] and g.steel)
	var ladder = m.options.get_child(2).get_child(0)
	var stock = g.travel.stock
	ladder.gui_input.emit(InputEventMouseMotion.new())
	assert(summary.preview[3]==630-g.travel.supply_cost(false,1))
	ladder.pressed.emit()
	assert(g.travel.stock==stock+1 and summary.receipt.slice(2)==[630,g.cash])
	g.bag = [0,0,5]
	g.held[5] = true
	g.travel.debt = 900
	m.show_page(0)
	assert(summary.fallback[3]==g.cash)
	m.confirm()
	assert(g.bag==[5] and summary.receipt.slice(2)==[g.cash,g.cash])
	assert(summary.receipt[1].contains("2개"))
	for language in ["ko","en","ja"]:
		Loc.select(language)
		for shop in 5:
			m.show_page(shop)
			for frame in 4: await process_frame
			assert(summary.visible and summary.receipt.is_empty())
			assert(m.dialogue.speech.get_rect().end.y<m.dialogue.more.position.y)
	m.show_page(-1)
	assert(not summary.is_visible_in_tree())
	print("SHOP PREVIEW PASS")
	quit()
