extends Node3D

const FLOORS = [-25,-41]
const NAMES = ["비취 동굴","멈춘 시계의 방"]
const HUES = ["42ffdc","d68fff"]
var game
var opened = {}
var visited = {}
var hand = Node3D.new()
var chests = []
var floors = []
var rng = RandomNumberGenerator.new()

func generate():
	game = get_parent()
	rng.seed = game.deposits.world_seed ^ 0xCA7E
	for i in FLOORS.size():
		var y = FLOORS[i]
		var side = rng.randi_range(-1,1)
		var pool = {}
		for z in range(-5,7):
			for x in range(-6,7):
				var r = Vector2((x-side*0.5)/5.4,(z-0.6)/5.6).length()
				if r>rng.randf_range(0.94,1.07): continue
				var height = 3 + roundi((1-r)*2.8) + rng.randi_range(0,1)
				for h in height:
					var p = Vector3i(x,y+h,z)
					pool[p] = true
					game.deposits.ores.erase(p)
		floors.append(pool)
		game.terrain.holes.merge(pool)
		var base = Vector3(side,y-0.5,-2)
		for dx in range(-1,2):
			for z in [-3,-2]:
				var anchor = Vector3i(side+dx,y-1,z)
				game.terrain.protected_cells[anchor] = true
				game.deposits.ores.erase(anchor)
		decorate(i,base)
		build_chest(i,base)
	game.terrain.rebuild()
	game.deposits.reveal(game.terrain.holes.keys())

func light_at(pos,hue,energy):
	var lamp = OmniLight3D.new()
	lamp.light_color = Color(hue)
	lamp.light_energy = energy
	lamp.omni_range = 7
	add_child(lamp)
	lamp.position = pos

func decorate(i,base):
	var hue = HUES[i]
	light_at(base+Vector3(0,2,1),"ffb05b",2.6)
	for side in [-1,1]:
		for z in [-1,2]:
			var foot = Vector3(3.4*side,base.y,z)
			light_at(foot+Vector3.UP*1.2,hue,1.7)
			for j in 5:
				var tip = game.deposits.model(i+4)
				add_child(tip)
				tip.rotation = Vector3(0.15,j*0.73,(j-2)*0.25)
				tip.scale = Vector3(1.3,rng.randf_range(1.5,4),1.3)
				tip.position = foot+Vector3((j-2)*0.18,tip.scale.y*0.25,j%2*0.3)
				tip.material_override.emission = Color(hue)*0.36
	if i==1:
		# A silent clock hangs in a bronze arch behind the second chest.
		for side in [-1,1]:
			game.box(self,base+Vector3(side*1.45,1.6,-0.6),Vector3(0.28,3.2,0.34),"ad7046")
		game.box(self,base+Vector3(0,3.2,-0.6),Vector3(3.4,0.25,0.34),"deb65e")
		for tick in 12:
			var angle = tick*PI/6
			var mark = game.box(self,base+Vector3(sin(angle),2+cos(angle),-0.5),Vector3(0.08,0.2,0.09),"fff4a8")
			mark.rotation.z = -angle
			mark.material_override.emission_enabled = true
			mark.material_override.emission = Color("ffd065")
		game.box(self,base+Vector3(0,2.38,-0.5),Vector3(0.06,0.76,0.08),"ffcc63")
		add_child(hand)
		hand.position = base+Vector3(0,2,-0.5)
		game.box(hand,Vector3(0.27,0,0),Vector3(0.54,0.06,0.08),"ffcc63")
		if game.solved: light_at(base+Vector3.UP,"ffd051",4)

func build_chest(i,base):
	var root = Node3D.new()
	add_child(root)
	root.position = base
	game.box(root,Vector3(0,0.32,0),Vector3(1.48,0.64,0.84),"a0502e")
	var lid = Node3D.new()
	root.add_child(lid)
	lid.position = Vector3(0,0.64,-0.42)
	game.box(lid,Vector3(0,0.14,0.42),Vector3(1.5,0.28,0.86),"cb6838")
	for side in [-1,1]:
		game.box(root,Vector3(side*0.57,0.32,0),Vector3(0.12,0.67,0.88),"ffd15b")
		game.box(lid,Vector3(side*0.57,0.14,0.42),Vector3(0.12,0.3,0.89),"ffd15b")
	var latch = game.box(lid,Vector3(0,0.01,0.89),Vector3(0.24,0.29,0.08),"ffd572")
	latch.material_override.emission_enabled = true
	latch.material_override.emission = Color("ffc251")
	if opened.has(i): lid.rotation.x = -1.9
	chests.append(lid)

func room():
	var p = Vector3i((game.player.position+Vector3.UP).round())
	for i in floors.size():
		if floors[i].has(p): return i
	return -1

func nearby():
	var i = room()
	if i>=0 and not opened.has(i) and game.player.position.distance_to(chests[i].global_position)<2.65:
		return i
	return -1

func enter(i):
	if i<0 or visited.has(i): return
	game.release_to_dig = true
	rng.seed = game.deposits.world_seed ^ (i+731)
	var event = rng.randi_range(0,2)
	visited[i] = event
	var reward = ["온기 덕분에 체력이 회복됐어요","잊힌 도시락 · 빵 2개","광부의 주머니 · 150원"][event]
	match event:
		0: game.stamina = game.maximum
		1: game.bread += 2
		2: game.cash += 150
	game.message("%s 발견!   %s" % [NAMES[i],reward])
	game.sound.play("find")
	game.SaveData.write(game)

func unlock():
	var i = nearby()
	if i<0: return
	if game.bag.size()>=game.capacity:
		game.message("가방이 가득 찼어요 · Tab에서 물건을 비우거나 지상에서 판매하세요")
		return
	opened[i] = true
	game.bag.append(6+i)
	game.discovered[6+i] = true
	chests[i].create_tween().tween_property(chests[i],"rotation:x",-1.9,0.35)
	game.message("%s 획득!   %s" % [game.LOOT[6+i],"‘시계는 3시에 멈췄다.’" if i==0 else "‘세 시에 문이 열린다.’"])
	game.sound.play("sale")
	game.SaveData.write(game)

func at_clock():
	return room()==1 and opened.has(1) and game.player.position.distance_to(chests[1].global_position)<3.4

func solve(hour, minute):
	if not at_clock() or game.solved: return
	if not game.discovered.has(6) or not game.discovered.has(7):
		game.message("26m 비취 동굴에서 황동 열쇠를 찾아보세요")
		return
	if hour!=3 or minute!=0:
		game.message("톱니가 헛돕니다. Q 의뢰에서 단서를 확인하세요.")
		return
	game.solved = true
	light_at(chests[1].global_position+Vector3.UP,"ffd051",4)
	game.sound.play("sale")
	game.message("시계가 움직입니다! 연구소에서 보상을 받으세요.")
	game.SaveData.write(game)


func _process(dt):
	if game.solved and not game.menu.visible:
		hand.rotate_z(-dt*0.55)
