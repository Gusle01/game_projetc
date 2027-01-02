extends Node3D

const Loc = preload("res://locales.gd")
const Art = preload("res://hollow_art.gd")
const NAMES = ["종유석 회랑","물안개 폭포","끊어진 철길","거대 수정실","잊힌 석문","용암 샘","황금 균열"]
const TINT = ["87ecd9","61daff","ffb763","c79aff","94f5aa","ff763e","ffd855"]
const SOUNDS = ["drop","ripple","metal","bells","wind","ember","bells"]
const BANDS = [[51,55],[110,121],[158,169],[249,254],[291,299],[390,394],[493,497]]
const ORE = [10,2,11,35,42,44,3]
var rooms = {}
var visited = {}
var opened = {}
var cells = {}
var seams = {}
var lids = {}
var cracks = {}
var saved = false
var game
var echo = 0.0
var close = -1

func state():
	return {"rooms":rooms,"visited":visited,"opened":opened}

func restore(data):
	saved = data.has("rooms")
	rooms = data.get("rooms",{})
	visited = data.get("visited",{})
	opened = data.get("opened",{})
	# Dropped ore restoration needs its source ID before terrain generation.
	for i in rooms: install_seam(i)

func install_seam(i):
	for x in range(-1,2):
		var cell = rooms[i][0]+Vector3i(x,1,-3)
		seams[cell] = i
		get_parent().deposits.ores[cell] = ORE[i]

func shape(p,height,length_z):
	var space = {}
	for x in range(-2,3):
		for z in range(-2,length_z+1):
			var r = Vector2(x/2.8,z/float(length_z+1)).length()
			if r>0.99: continue
			for y in maxi(3,height-roundi(r*r*2)):
				space[p+Vector3i(x,y,z)] = true
	return space

func footprint(p,space):
	var check = space.duplicate()
	for x in range(-1,2):
		check[p+Vector3i(x,1,-3)] = true
		check[p+Vector3i(x,-1,-1)] = true
	return check

func clear(p,space):
	for c in footprint(p,space):
		if game.terrain.holes.has(c) or game.terrain.protected_cells.has(c): return false
		if game.trail.seams.has(c) or game.risk.seams.has(c) or game.workshop.veins.has(c): return false
		if game.lodge.buried.has(c) or game.deposits.collected.has(c): return false
	return true

func roll(world):
	var rng = RandomNumberGenerator.new()
	rng.seed = world ^ 0x30C4
	var themes = [0,1,2,3,4,5]
	if rng.randf()<0.05: themes.append(6)
	for index in [0,2,4]:
		if rng.randf()<0.5: themes.insert(index,themes.pop_at(index+1))
	for slot in themes.size():
		var candidates = game.layout.candidates(BANDS[slot])
		var height = rng.randi_range(4,6)
		var length_z = rng.randi_range(2,3)
		while not candidates.is_empty():
			var p = candidates.pop_at(rng.randi_range(0,candidates.size()-1))
			if p.z< -2 or p.z>3: continue
			if clear(p,shape(p,height,length_z)):
				rooms[themes[slot]] = [p,height,length_z]
				break

func generate():
	game = get_parent()
	if not saved: roll(game.deposits.world_seed)
	for i in rooms:
		var p = rooms[i][0]
		cells[i] = shape(p,rooms[i][1],rooms[i][2])
		game.terrain.holes.merge(cells[i])
		for c in cells[i]: game.deposits.ores.erase(c)
		for x in range(-1,2):
			var base = p+Vector3i(x,-1,-1)
			game.terrain.protected_cells[base] = true
			game.deposits.ores.erase(base)
		install_seam(i)
		var room = Art.new()
		add_child(room)
		room.position = Vector3(p)-Vector3.UP*0.5
		room.build(game,i,rooms[i][1],TINT[i])
		cracks[i] = room.fissure
		room.fissure.visible = game.terrain.solid(p+Vector3i(0,1,-3))
		lids[i] = game.expedition.make_chest(room,Vector3(0,0,-1),opened.has(i))

		for mesh in room.find_children("*","GeometryInstance3D",true,false):
			mesh.visibility_range_end = 19.0

func reduce_motion(on):
	for room in get_children():
		for mat in room.streams: mat.set_shader_parameter("quiet",on)

func tick(dt):
	echo -= dt
	close = -1
	var cell = Vector3i((game.player.position+Vector3.UP*0.55).round())
	for i in rooms:
		if absi(cell.y-rooms[i][0].y)>8: continue
		var distance = game.player.position.distance_to(Vector3(rooms[i][0]))
		if distance>9: continue
		close = i
		if cells[i].has(cell) and not visited.has(i):
			visited[i] = true
			game.atlas.visited["hollow%d"%i] = true
			game.message("✦  "+Loc.t(NAMES[i])+"   ·   %dm" % (1-rooms[i][0].y))
			game.sound.play("vein")
			echo = 3
		if echo<=0:
			game.sound.play(SOUNDS[i])
			echo = 4+distance*0.5
		break

func hint():
	if close<0 or not game.guide.enabled or visited.has(close): return ""
	var delta = game.player.to_local(Vector3(rooms[close][0]))
	if absf(delta.y)>3.5: return ""
	var direction = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(delta.x,-delta.z)/(PI/4)),8)]
	return direction+"   "+(Loc.t("벽 너머로 물소리가 들려요") if close in [0,1] else Loc.t("벽 너머로 울림이 느껴져요"))

func nearby():
	var cell = Vector3i((game.player.position+Vector3.UP*0.55).round())
	for i in rooms:
		if not opened.has(i) and cells[i].has(cell) and game.player.position.distance_to(lids[i].global_position)<2.5: return i
	return -1

func claim():
	var i = nearby()
	if i<0: return
	opened[i] = true
	lids[i].get_node("Lock").hide()
	if game.tool.reduced: lids[i].rotation.x = -1.9
	else: lids[i].create_tween().tween_property(lids[i],"rotation:x",-1.9,0.35)
	var amount = (1-rooms[i][0].y)*3
	game.trail.begin()
	game.trail.current.coins += amount
	game.trail.current.chests += 1
	game.cash += amount
	game.sound.play("sale")
	var note = Loc.t(NAMES[i])+"   ·   +"+game.hud.money(amount)
	if i==2:
		game.deposits.drop(12,lids[i].global_position+Vector3(0,0.5,1.25))
		note += Loc.t("   ·   광부의 회중시계는 F로 줍기")
	game.message(game.keys.text(note))
	game.SaveData.write(game)

func chain(removed,fallen,power):
	for cell in removed:
		if not seams.has(cell): continue
		cracks[seams[cell]].hide()
		for other in seams:
			if seams[other]==seams[cell] and game.terrain.solid(other):
				removed.append_array(game.terrain.excavate(Vector3(other),0.55,fallen,power))
		if not game.tool.reduced: game.trail.burst(Vector3(cell))
		game.sound.play("vein")
		return
