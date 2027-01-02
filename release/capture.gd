extends SceneTree

# Staged gameplay capture. Use a disposable project and no user save slots.
var g
var frame = 0
const DT = 1.0/30

func _initialize(): run.call_deferred()

func snap(tag):
	RenderingServer.force_draw(false,DT)
	var im = root.get_texture().get_image()
	print("CAPTURE ",tag," ",frame," ",im.get_size())
	im.save_png("res://"+tag+".png")
	im.resize(640,360)
	im.save_png("res://sm_"+tag+".png")

func wait_frames(count):
	for i in count:
		frame += 1
		await process_frame
		RenderingServer.force_draw(false,DT)

func update_view():
	g.sound.ambience(DT,0.5-g.player.position.y,g.village.daylight)
	g.atmosphere.update(DT)
	g.tool.animate(DT,g.swing,0)
	g.hud.slots.update_state(g,DT)
	g.hud.queue_redraw()

func run():
	seed(193092)
	g = load("res://main.tscn").instantiate()
	g.save_path = ""
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process_input(false)
	g.started = false
	g.guide.enabled = false
	g.guide.sold = true
	g.steel = true
	g.drill = true
	g.day_time = 0.39
	g.village.update(g.day_time)
	g.notice.hide()
	g.hint.hide()
	g.hud.hide()
	g.sound.set_mix(0,75)
	g.equip(0)
	g.tool.draw_time = 0.54
	var m = g.menu
	for i in 132:
		g.player.rotation.y = lerpf(0.68,-0.66,smoothstep(0,132,i))
		g.camera.rotation.x = -0.08
		update_view()
		if i in [27,66,107]: await snap("yard"+str(i))
		await wait_frames(1)
	g.player.rotation = Vector3.ZERO
	g.bag = [0,0,2,5]
	g.cash = 1840
	g.forge.ranks[1] = 2
	g.equip(1)
	var cut = []
	for z in range(1,6):
		for x in [-1,1]:
			cut.append_array(g.terrain.excavate(Vector3(x,-317,z),1.6))
	for p in g.deposits.ores.keys():
		if p.y< -313 and p.y> -321 and p.z>=-4: g.deposits.ores.erase(p)
	g.deposits.ores[Vector3i(0,-317,-2)] = 53
	g.terrain.rebuild()
	g.deposits.reveal(cut)
	g.player.position = Vector3(0,-318.46,1.5)
	g.camera.rotation.x = -0.05
	g.progress.record = 319
	g.atmosphere.seepage.wait = 30
	g.hud.show()
	for i in 190:
		g.cooldown = maxf(0,g.cooldown-DT)
		g.swing = maxf(0,g.swing-DT/g.stroke_time)
		g.strike.settle(g.camera,DT,false)
		g.strike.advance(g,DT,i in [25,58,101,132,164])
		g.guide.impact = maxf(0,g.guide.impact-DT)
		update_view()
		if i in [32,63,89,107,140,171]: await snap("strike"+str(i))
		await wait_frames(1)
	g.hud.hide()
	g.swing = 0
	g.cooldown = 0
	g.equip(2)
	for room in [0,7,8]:
		g.sound.next_call = 0.48
		var chest = g.expedition.chests[room].global_position
		g.player.position = chest+Vector3.BACK*3.5
		g.camera.rotation.x = -0.13
		g.tool.draw_time = 0.48
		for i in 108:
			g.player.rotation.y = lerpf(0.82,-0.42,smoothstep(0,108,i))
			update_view()
			if i in [28,66]: await snap("cave%d-%d"%[room,i])
			await wait_frames(1)
	g.player.position = g.SPAWN
	g.atmosphere.update(0)
	g.capacity = 20
	g.bag = [0,0,2,5,9,13,51,53]
	g.held[53] = true
	g.held[51] = true
	m.show_page(-1)
	m.examine(53)
	await wait_frames(50)
	await snap("diamond")
	await wait_frames(44)
	m.show_page(0)
	m.sort_inventory(1)
	await wait_frames(35)
	await snap("market")
	await wait_frames(25)
	m.filter_sale()
	await wait_frames(30)
	await snap("sale")
	m.confirm()
	await wait_frames(36)
	m.show_page(-3)
	await wait_frames(55)
	await snap("title")
	await wait_frames(39)
	m.show_page(-1)
	await wait_frames(16)
	await snap("bag")
	g.career.first = true
	g.progress.record = 10
	m.show_page(m.CAREER)
	await wait_frames(16)
	await snap("route")
	m.exit_game()
