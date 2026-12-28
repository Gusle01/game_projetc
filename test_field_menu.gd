extends SceneTree

const Loc = preload("res://locales.gd")
func _initialize(): run.call_deferred()

func press(g,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	g._input(key)

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	g.tool.reduced = true
	g.bag.resize(g.capacity)
	g.bag.fill(0)
	var service = g.forge.service
	for wear in range(service.MAX_WEAR+1):
		service.wear[0] = wear
		assert(service.durability(0)==100-floori(wear/2.0))
	service.wear[0] = 160
	g.keys.restore({KEY_TAB:KEY_F9,KEY_F1:KEY_F10})
	var pages = [-1,m.BOOK,m.WORKSHOP,m.MAP,m.TRAVEL,m.RISK,-2,m.LIFE,m.TOWN]
	for i in pages.size():
		press(g,KEY_F10)
		assert(m.shop==m.HELP and paused and not m.controls_only)
		var grid = m.options.get_node("Destinations")
		assert(grid.get_child_count()==9)
		var bag = grid.get_child(0).get_child(0)
		assert(bag.cap=="F9" and bag.warning and grid.get_child(1).get_child(0).warning)
		grid.get_child(i).pressed.emit()
		assert(m.shop==pages[i] and paused)
		m.dismiss()
		assert(not paused and not m.visible)
	g.bag.clear()
	g.workshop.freight = 1
	for code in Loc.LANGUAGES:
		Loc.select(code)
		press(g,KEY_F10)
		for n in 12: await process_frame
		assert(m.card.get_global_rect().end.x<=1280 and m.card.get_global_rect().end.y<=720)
		var grid = m.options.get_node("Destinations")
		assert(not grid.get_child(0).get_child(0).warning)
		assert(grid.get_child(2).get_child(0).detail.contains("16"))
		m.options.get_child(1).get_child(0).pressed.emit()
		assert(m.controls_only and not m.options.has_node("Destinations"))
		m.toggle_controls()
		press(g,KEY_F9)
		assert(m.shop==-1 and paused)
		m.dismiss()
	press(g,KEY_ESCAPE)
	press(g,KEY_F10)
	assert(m.controls_only and m.help_from_settings)
	m.dismiss()
	assert(m.shop==-4)
	g.free()
	print("FIELD MENU PASS")
	quit()
