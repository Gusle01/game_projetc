extends SceneTree

func _initialize(): run.call_deferred()

func press(game,code):
	var key = InputEventKey.new()
	key.keycode = code
	key.pressed = true
	game._input(key)

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	for tick in 10: await physics_frame
	var hud = g.hud
	assert(hud.money(10)=="10원" and hud.money(1234567)=="1,234,567원")
	assert(hud.shortcuts().size()==4)
	g.player.position.y = -5
	assert(hud.shortcuts().size()==5)
	g.travel.stones = 1
	assert(hud.shortcuts().back()[0]=="R")
	g.travel.stones = 0
	g.travel.stock = 1
	assert(hud.shortcuts().back()[0]=="Z")
	g.travel.stock = 0
	g.bag.resize(g.capacity)
	g.bag.fill(0)
	assert(hud.shortcuts().front()==["Tab","가방 정리"] and hud.shortcuts().back()[0]=="V")
	g.bag.clear()
	hud.compact = true
	assert(hud.shortcuts().is_empty())
	g.home()
	for tick in 3: await physics_frame
	assert(hud.interaction.contains("로이"))
	g.bag = [0,0,0,1,2,5,10,13,29]
	g.lodge.tracked = 0
	g.held[5] = true
	g.lodge.expanded[0] = true
	g.workshop.freight = 1
	g.workshop.cargo = [3]
	var m = g.menu
	for id in [-1,0]:
		m.show_page(id)
		for i in 5: await process_frame
		assert(m.title.horizontal_alignment==m.balance.horizontal_alignment)
		assert(m.sort_bar.get_child(0).disabled)
		assert(m.sort_bar.get_child(0).get_theme_stylebox("disabled").bg_color==Color(m.Palette.MINT))
		assert(m.page_count==2 and m.columns.visible)
		assert(m.inventory[0].selling.text=="1개" and m.inventory[0].price.text=="50원")
		assert(m.inventory[3].price.text=="전량 보관")
		assert(m.inventory[5].price.text=="1,500원")
		assert(m.balance.text.contains("판매 5개") and m.balance.text.contains("보관 4개"))
		assert(m.info.text.contains("10%") and g.total()==2145)
		assert(m.card.global_position.y>=0 and m.card.get_global_rect().end.y<=720)
		var nav = m.options.get_child(0).global_position
		press(g,KEY_RIGHT)
		for i in 5: await process_frame
		assert(m.page==1 and m.inventory[0].kind==29)
		assert(m.inventory[1].kind==-1 and not m.inventory[1].hold.visible)
		assert(m.options.get_child(0).global_position.is_equal_approx(nav))
		press(g,KEY_LEFT)
		assert(m.page==0 and m.inventory[1].hold.visible)
	m.show_page(-2)
	assert(not m.columns.visible)
	press(g,KEY_LEFT)
	assert(m.page==m.page_count-1)
	m.show_page(1)
	assert(m.page_count==1 and m.page==0)
	g.free()
	print("UI PASS")
	quit()
