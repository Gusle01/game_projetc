extends Node3D

const Loc = preload("res://locales.gd")

var FLOORS = [-25,-41,-71,-125,-183,-225,-275,-335,-401,-471]
const _NAMES = ["비취 동굴","멈춘 시계의 방","잊힌 폐광","빛나는 지하 정글","거인의 화석 지대","울림 수정 동굴","지열 발전소","달빛 지하 호수","붉은 용암 협곡","별의 고대 유적"]
static var NAMES:
	get: return Loc.group("expedition.NAMES", _NAMES)

const HUES = ["42ffdc","d68fff","ffa550","52ffc1","ffce96","57eeff","ff753a","67edff","ff8852","fada70"]
var abyss = preload("res://abyss.gd").new()
var deep = preload("res://deep_chambers.gd").new()
var game
var opened = {}
var visited = {}
var hand = Node3D.new()
var chests = []
var floors = []
var rng = RandomNumberGenerator.new()

func depth(i):
	return 1-FLOORS[i]

func offset(i):
	if game.layout.data.is_empty(): return Vector3.ZERO
	var p = game.layout.data.caves[i]
	return Vector3(p.x,0,p.z)

func generate():
	game = get_parent()
	add_child(abyss)
	abyss.game = game
	add_child(deep)
	deep.game = game
	rng.seed = game.deposits.world_seed ^ 0xCA7E
	for i in FLOORS.size():
		if not game.layout.data.is_empty(): FLOORS[i] = game.layout.data.caves[i].y
		var shift = Vector3i(offset(i))
		var y = FLOORS[i]
		var side = rng.randi_range(-1,1)
		var pool = {}
		for z in range(-5,7):
			for x in range(-6,7):
				var r = Vector2((x-side*0.5)/5.4,(z-0.6)/5.6).length()
				if r>rng.randf_range(0.94,1.07): continue
				var height = 3 + roundi((1-r)*2.8) + rng.randi_range(0,1)
				for h in height:
					var p = Vector3i(x,y+h,z)+shift
					if absi(p.x)>6 or absi(p.z)>6: continue
					pool[p] = true
					game.deposits.ores.erase(p)
		floors.append(pool)
		game.terrain.holes.merge(pool)
		var base = Vector3(side,y-0.5,-2)+Vector3(shift)
		for dx in range(-1,2):
			for z in [-3,-2]:
				var anchor = Vector3i(side+dx,y-1,z)+shift
				game.terrain.protected_cells[anchor] = true
				game.deposits.ores.erase(anchor)
		decorate(i,base)
		build_chest(i,base)
	game.hollows.generate()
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
	if i>=7:
		abyss.build(i,base)
		return
	if i>=5:
		deep.build(i,base)
		return
	var hue = HUES[i]
	light_at(base+Vector3(0,2,1),"ffb05b",2.6 if i<2 else 1.45)
	if i>=2:
		deep_room(i,base)
		return
	for side in [-1,1]:
		for z in [-1,2]:
			var foot = Vector3(3.4*side,base.y,z)+offset(i)
			light_at(foot+Vector3.UP*1.2,hue,1.7)
			for j in 5:
				var tip = game.deposits.loot_model(i+4)
				add_child(tip)
				tip.rotation = Vector3(0.15,j*0.73,(j-2)*0.25)
				tip.scale = Vector3(1.3,rng.randf_range(1.5,4),1.3)
				tip.position = foot+Vector3((j-2)*0.18,tip.scale.y*0.25,j%2*0.3)
				tip.material_override = tip.material_override.duplicate()
				tip.material_override.set_shader_parameter("tint",Color(hue))
				tip.material_override.set_shader_parameter("glow",0.21)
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
	chests.append(make_chest(self,base,opened.has(i)))

func make_chest(parent,base,is_open):
	var root = Node3D.new()
	parent.add_child(root)
	root.position = base
	var finish = preload("res://finishes.gd")
	var brass = finish.aged("e8af55")
	var iron = finish.aged("62584d")
	# Hollow box and moving lid share the original hinge and interaction point.
	game.box(root,Vector3(0,0.07,0),Vector3(1.46,0.13,0.84),"72412a").material_override = finish.plank("72412a")
	for side in [-1,1]:
		for j in 3:
			var board = game.box(root,Vector3(0,0.218+j*0.17,side*0.38),Vector3(1.46,0.163,0.076),"865434")
			board.material_override = finish.plank(["995730","b67744","a6653b"][j])
		game.box(root,Vector3(0.69*side,0.38,0),Vector3(0.08,0.51,0.68),"72412a").material_override = finish.plank("864e32")
	var lid = Node3D.new()
	root.add_child(lid)
	lid.position = Vector3(0,0.64,-0.42)
	for j in 5:
		var h = 0.26-0.029*(j-2)*(j-2)
		game.box(lid,Vector3(0,h*0.5,0.076+j*0.172),Vector3(1.5,h,0.169),"b67744").material_override = finish.plank("b67744")
	for side in [-1,1]:
		var x = side*0.56
		game.box(root,Vector3(x,0.32,0),Vector3(0.104,0.64,0.87),"574735").material_override = iron
		for j in 3:
			var strap = game.box(lid,Vector3(x,0.20-0.046*abs(j-1),0.42+(j-1)*0.3),Vector3(0.108,0.17,0.31),"574735")
			strap.material_override = iron
			strap.rotation.x = (j-1)*0.36
		for y in [0.10,0.53]:
			game.box(root,Vector3(x,y,0.445),Vector3(0.044,0.044,0.024),"d9a053").material_override = brass
	for y in [0.045,0.605]:
		for side in [-1,1]:
			game.box(root,Vector3(0,y,0.42*side),Vector3(1.5,0.06,0.025),"d9a053").material_override = brass
			game.box(root,Vector3(0.73*side,y,0),Vector3(0.035,0.06,0.83),"d9a053").material_override = brass
	game.box(lid,Vector3(0,0.055,0.862),Vector3(1.54,0.075,0.046),"d9a053").material_override = brass
	var latch = game.box(lid,Vector3(0,0.01,0.89),Vector3(0.24,0.29,0.08),"ffd572")
	latch.material_override.emission_enabled = true
	latch.material_override.emission = Color("ffc251")*0.25
	game.box(latch,Vector3(0,0.026,0.05),Vector3(0.087,0.087,0.025),"352430").rotation.z = PI/4
	game.box(latch,Vector3(0,-0.038,0.05),Vector3(0.044,0.09,0.025),"352430")
	latch.visible = not is_open
	latch.name = "Lock"
	if is_open: lid.rotation.x = -1.9
	return lid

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
	var reward = [Loc.t("온기 덕분에 체력이 회복됐어요"),Loc.t("잊힌 도시락 · 빵 2개"),Loc.t("광부의 주머니 · 150원")][event]
	match event:
		0: game.stamina = game.maximum
		1: game.bread += 2
		2: game.cash += 150
	game.message(Loc.t("%s 발견!   %s") % [NAMES[i],reward])
	game.sound.play("find")
	game.SaveData.write(game)

func unlock():
	var i = nearby()
	if i<0: return
	if i in [5,6] and not deep.solved.has(i):
		game.menu.show_page(game.menu.DEEP)
		return
	if game.bag.size()>=game.capacity:
		game.message(Loc.t("가방이 가득 찼어요 · Tab에서 물건을 비우거나 지상에서 판매하세요"))
		return
	opened[i] = true
	var kind = game.Catalog.CHESTS[i]
	game.bag.append(kind)
	game.discover(kind,"sale")
	game.quality.log_find(kind,0,depth(i))
	game.trail.record(kind)
	chests[i].get_node("Lock").hide()
	if game.tool.reduced: chests[i].rotation.x = -1.9
	else: chests[i].create_tween().tween_property(chests[i],"rotation:x",-1.9,0.35)
	game.message(Loc.t("%s 획득!   %s") % [game.LOOT[kind],[Loc.t("‘시계는 3시에 멈췄다.’"),Loc.t("‘세 시에 문이 열린다.’"),Loc.t("다음 목적지 · %dm 정글") % depth(3),Loc.t("다음 목적지 · %dm 화석 지대") % depth(4),Loc.t("다음 목적지 · %dm 수정 동굴") % depth(5),Loc.t("다음 목적지 · %dm 발전소") % depth(6),Loc.t("다음 목적지 · %dm 지하 호수") % depth(7),Loc.t("강화 성공률 +5%%p   ·   다음은 %dm") % depth(8),Loc.t("강화 하락 방지   ·   다음은 %dm") % depth(9),Loc.t("강화 성공률 +5%p   ·   최종 목표 500m")][i]])
	game.SaveData.write(game)

func at_clock():
	return room()==1 and opened.has(1) and game.player.position.distance_to(chests[1].global_position)<3.4

func solve(hour, minute):
	if not at_clock() or game.solved: return
	if not game.discovered.has(6) or not game.discovered.has(7):
		game.message(Loc.t("%dm 비취 동굴에서 황동 열쇠를 찾아보세요") % depth(0))
		return
	if hour!=3 or minute!=0:
		game.message(Loc.t("톱니가 헛돕니다. Q 의뢰에서 단서를 확인하세요."))
		return
	game.solved = true
	light_at(chests[1].global_position+Vector3.UP,"ffd051",4)
	game.sound.play("sale")
	game.message(Loc.t("시계가 움직입니다! 연구소에서 보상을 받으세요."))
	game.SaveData.write(game)


func _process(dt):
	if game.solved and not game.menu.visible:
		hand.rotate_z(-dt*0.55)

func deep_room(i,base):
	var ground = Vector3(0,base.y,0)+offset(i)
	for side in [-1,1]:
		light_at(ground+Vector3(3*side,1.65,0),HUES[i],1.1 if i==4 else 1.55)
	match i:
		2:
			for z in [-2.7,0.0,2.5]:
				game.box(self,ground+Vector3(0,3.15,z),Vector3(5.6,0.3,0.32),"884323")
				for side in [-1,1]:
					var post = ground+Vector3(2.48*side,0,z)
					game.box(self,post+Vector3.UP*1.6,Vector3(0.31,3.2,0.34),"a66136")
					game.box(self,post+Vector3(-side*0.43,2.65,0),Vector3(0.2,1.25,0.26),"ca8151").rotate_z(-side*0.78)
					game.box(self,post+Vector3(-side*0.25,2,0.22),Vector3(0.22,0.33,0.2),"ffdd88")
			for j in range(-4,6):
				game.box(self,ground+Vector3(0,0.045,j*0.85),Vector3(1.85,0.08,0.22),"83492d")
			for side in [-1,1]:
				game.box(self,ground+Vector3(0.64*side,0.12,0.36),Vector3(0.1,0.1,8.3),"737580")
		3:
			for side in [-1,1]:
				for j in range(-3,4):
					var root = ground+Vector3(side*(2.7+0.6*cos(j)),0,j)
					var h = 0.6+abs(sin(j*4+side))*1.3
					game.box(self,root+Vector3.UP*h/2,Vector3(0.18,h,0.18),"69975c")
					for k in 6:
						var angle = k*TAU/6
						var leaf = game.box(self,root+Vector3(cos(angle)*0.41,h,sin(angle)*0.41),Vector3(1.06,0.12,0.35),"4acc83" if k%2 else "269861")
						leaf.rotation = Vector3(0,-angle,0.47)
					var flower = game.deposits.model(15)
					add_child(flower)
					flower.position = root+Vector3.UP*(h+0.22)
					flower.material_override.emission = Color("7bffbd")
					game.box(self,root+Vector3(0,3.6,0),Vector3(0.08,1.5+h,0.08),"4e7f49")
		4:
			for z in range(-3,4):
				var radius = 2.5-abs(z)*0.24
				for k in 11:
					var angle = (k+0.5)*PI/11
					var center = ground+Vector3(radius*cos(angle),0.24+radius*sin(angle),z)
					var rib = game.box(self,center,Vector3(0.21,radius*0.315,0.22),"f4dcad")
					rib.rotation.z = angle
				game.box(self,ground+Vector3(0,radius+0.26,z),Vector3(0.45,0.37,1.04),"ddbd91")
			for side in [-1,1]:
				for j in 5:
					var tooth = game.deposits.model(21)
					add_child(tooth)
					tooth.position = ground+Vector3(side*3.4,0.45,j-2)
					tooth.scale = Vector3.ONE*2.6
