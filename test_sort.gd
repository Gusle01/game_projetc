extends SceneTree

func _initialize(): run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.bag = [0,0,0,53,52,2,3,5,10,13]
	g.held[52] = true
	var original = g.bag.duplicate()
	var value = g.total()
	var m = g.menu
	m.show_page(-1)
	m.turn_page(2)
	m.sort_bar.get_child(1).pressed.emit()
	assert(m.page==0 and m.inventory[0].kind==53 and m.sort_bar.get_child(1).disabled)
	m.sort_inventory(2)
	assert(m.inventory[0].kind==0)
	m.show_page(0)
	m.sort_inventory(3)
	assert(m.inventory[0].kind==52 and m.inventory[0].drop.visible==false)
	assert(g.bag==original and g.total()==value)
	m.show_page(-2)
	assert(not m.sort_bar.visible)
	g.free()
	print("SORT PASS")
	quit()
