extends SceneTree

const Loc = preload("res://locales.gd")

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	var m = g.menu
	g.capacity = 20
	g.bag = [0,0,0,0,0,0,1,2,8,9,13,29]
	g.quality.add(0,2)
	g.quality.add(0,4)
	g.lodge.tracked = 0
	g.lodge.expanded[0] = true
	g.travel.debt = 25
	g.quality.rates[0] = 110
	g.cash = 100
	m.show_page(0)
	for i in 8: await process_frame
	assert(m.page_count==2 and m.inventory_grid.columns==3)
	assert(m.inventory[0].position.y==m.inventory[2].position.y)
	assert(m.inventory[3].position.y>m.inventory[0].position.y)
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	m.inventory[3].gui_input.emit(event)
	assert(g.held.has(8))
	m.inventory[3].item.gui_input.emit(event)
	assert(not g.held.has(8))
	m.inventory[3].hold.pressed.emit()
	var original = g.total()
	m.columns.mode.pressed.emit()
	assert(m.common_mode() and g.total()==original)
	assert(m.inventory[0].selling.text=="2개" and m.inventory[0].price.text=="110원")
	assert(g.sale_kept(2,true)==1 and g.sale_kept(29,true)==1)
	var expected = g.social.sale(110+135)
	assert(g.total(null,true)==expected)
	assert(m.action.text.contains(str(expected-25)))
	m.filter_sale()
	assert(m.inventory[0].kind==0 and m.inventory[1].kind==9 and not m.inventory[2].visible)
	m.confirm()
	assert(g.cash==100+expected-25 and g.travel.debt==0)
	assert(g.bag==[0,0,0,0,1,2,8,13,29] and g.quality.bag[0]==[2,4])
	assert(g.held=={8:true} and m.action.disabled)
	m.confirm()
	assert(g.cash==100+expected-25 and g.bag.size()==9)
	m.toggle_common()
	assert(not m.action.disabled)
	m.show_page(-1)
	for code in Loc.LANGUAGES:
		Loc.select(code)
		g.bag = range(g.LOOT.size())
		g.capacity = g.bag.size()
		g.quality.bag.clear()
		for shop in [-1,0]:
			m.show_page(shop)
			for page in m.page_count:
				m.page = page
				m.refresh()
				for frame in 4: await process_frame
				assert(m.card.get_global_rect().end.x<=1280 and m.card.get_global_rect().end.y<=720)
				for tile in m.inventory:
					assert(tile.size.x>=232 and tile.hold.position.y>=tile.price.position.y+tile.price.size.y)
					assert(tile.hold.get_rect().end.x<=tile.size.x)
					if shop==-1: assert(not tile.hold.get_rect().intersects(tile.drop.get_rect()))
	g.free()
	print("INVENTORY GRID PASS")
	quit()
