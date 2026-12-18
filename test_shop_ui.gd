extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	g.cash = 325
	m.show_page(1)
	assert(m.action.disabled and m.action.get_node("Offer").status=="175원 부족")
	var steel = m.options.get_child(1)
	assert(not steel.disabled and steel.get_node("Offer").status=="구매 후 105원")
	steel.pressed.emit()
	assert(g.steel and g.cash==105)
	m.show_page(2)
	m.confirm()
	assert(g.bread==1 and g.cash==55)
	m.confirm()
	assert(g.bread==2 and m.action.disabled)
	g.cash = 250
	m.show_page(3)
	assert(m.options.get_child(1).disabled)
	m.options.get_child(2).pressed.emit()
	assert(g.progress.levels[4]==1 and g.cash==0 and m.action.disabled)
	g.cash = 1500
	g.player.position = g.shops[4]+Vector3.BACK*2
	m.show_page(4)
	assert(m.action.disabled)
	g.bag = [0,0,0]
	m.refresh()
	assert(not m.action.disabled)
	m.confirm()
	assert(g.travel.tier==1 and g.cash==0 and g.bag.is_empty() and g.building.wood==0)
	assert(m.action.disabled)
	g.cash = 600
	m.show_page(-4)
	assert(not m.action.has_node("Offer") and not m.action.disabled)
	m.settings.switches.mute.button_pressed = true
	assert(g.sound.muted and m.info.text.contains("음소거"))
	m.settings.switches.mute.button_pressed = false
	assert(not g.sound.muted and m.info.text.contains("슬라이더"))
	g.bag = [0]
	m.book.open(0)
	m.book.attempt_button.pressed.emit()
	assert(m.book.confirming)
	var esc = InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	g._input(esc)
	assert(m.visible and not m.book.confirming and g.cash==600 and g.bag==[0])
	m.book.open(7)
	assert(m.book.attempt_button.disabled)
	g.cash = 1200
	g.bag = [5,5,3]
	m.book.refresh()
	m.book.attempt()
	m.book.attempt()
	assert(g.forge.charm and g.cash==0 and g.bag.is_empty())
	m.show_page(0)
	assert(m.action.disabled and not m.action.has_node("Offer"))
	g.free()
	print("SHOP UI PASS")
	quit()
