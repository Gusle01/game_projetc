extends Node3D

const NAMES = ["광부 모루","식물학자 이슬","발굴대장 솔"]
const LINES = [
	"마지막 열차표의 뒷면을 봐. 다음 역은 지하 정글이야.",
	"왕관에 붙은 씨앗이 빛나고 있어. 화석층에서도 자랄까?",
	"시조새 골격이 완성됐어. 이제 200m까지 얼마 안 남았네!"
]
const REQUESTS = ["폐광의 상자에서 마지막 열차표를 찾아 줄래?", "정글 왕관이 있어야 씨앗의 출처를 알 수 있어.", "뼈를 맞추려면 시조새 골격의 발견 기록이 필요해."]
var game
var completed = {}
var enabled = true
var sold = false
var actors = []
var nameplates = []
var impact = 0.0
var hit_ore = false

func setup():
	game = get_parent()
	for i in 3:
		var y = game.expedition.FLOORS[i+2]
		var pos = Vector3(-1.9,y-0.5,0.55)
		game.terrain.protected_cells[Vector3i(-2,y-1,1)] = true
		var actor = preload("res://character.gd").new()
		add_child(actor)
		actor.position = pos
		actors.append(actor)
		actor.build(5+i)
		var title = Label3D.new()
		title.text = NAMES[i]
		title.font_size = 42
		title.outline_size = 10
		title.pixel_size = 0.006
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.add_child(title)
		nameplates.append(title)
		title.position.y = 2.13
		actor.rotation.y = 0.55

func nearby():
	var index = game.expedition.room()-2
	if index<0 or index>=actors.size(): return -1
	if game.player.position.distance_to(actors[index].position)>2.25: return -1
	if game.player.position.distance_to(game.expedition.chests[index+2].global_position)<1.65: return -1
	return index

func choose(i, supplies):
	if i!=nearby() or completed.has(i) or not game.discovered.has(26+i): return
	if supplies:
		game.bread += 4
		game.stamina = game.maximum
		completed[i] = "체력 회복과 빵 4개"
	else:
		var reward = 400+250*i
		game.cash += reward
		completed[i] = "발굴 수당 %d원" % reward
	game.message(NAMES[i]+"   ·   "+completed[i])
	game.sound.play("sale")
	game.SaveData.write(game)

func toggle():
	enabled = not enabled
	game.message("목표 안내 켜짐" if enabled else "목표 안내 꺼짐")
	game.SaveData.write(game)

func goal():
	if not enabled: return ""
	if game.lodge.inside: return "발굴 박물관   ·   E로 제작과 집 꾸미기"
	if game.forge.target>=0: return game.forge.goal()
	if game.orders.active>=0:
		if game.orders.ready():
			return "납품 준비 완료   ·   매입소에서 납품 의뢰 열기" if game.nearby()==0 else "납품 준비 완료   ·   R로 매입소에 귀환하세요"
		if game.bag.size()>=game.capacity: return "가방 가득 참   ·   Tab 가방 정리 또는 R 귀환"
		return "납품   /   "+game.orders.requirements(game.orders.active)+"   ·   Q 의뢰"
	var room = game.expedition.room()
	if room>=7 and not game.expedition.opened.has(room): return "금빛 상자에서 E   ·   강화 장신구 획득"
	if room>=5 and not game.expedition.opened.has(room):
		return game.expedition.deep.goal(room)
	if game.lodge.tracked>=0:
		var index = game.lodge.tracked
		if game.lodge.ready_to_craft(index):
			return "%s 재료 준비 완료   ·   집 제작대에서 만들기" % game.lodge.GOODS[index]
		if game.bag.size()>=game.capacity: return "가방 가득 참   ·   R 귀환 또는 Tab 가방 정리"
		return game.lodge.GOODS[index]+"   /   "+game.lodge.materials(index)
	if game.discovered.size()>=3 and not game.lodge.adopted and (game.steel or game.drill):
		return "상점 맞은편 집에서 두더지 토리 만나기"
	if not sold and not game.drill and not game.steel:
		if game.nearby()==0 and not game.bag.is_empty(): return "E로 매입소를 열고 판매하세요" if game.total()>0 else "매입소에서 보관을 해제하면 판매할 수 있어요"
		if game.bag.is_empty() and game.pickup_target!=null: return ""
		if game.bag.is_empty() and game.player.position.y<0 and game.nearest_item()!=null: return "파낸 광물을 조준하고 F로 주우세요"
		if game.bag.is_empty(): return "발밑을 보고 왼쪽 버튼을 눌러 땅을 파세요"
		if game.bag.size()>=game.capacity or game.total()>=500: return "R을 2초 눌러 판매하러 돌아가세요"
		return "첫 가방 채우기   %d / %d   ·   Tab으로 확인" % [game.bag.size(),game.capacity]
	if not game.drill and not game.steel:
		if game.cash>=220: return "철물점에서 E   ·   강철 삽 220원 또는 드릴 500원"
		return "다시 채굴해서 강철 삽 구입비 %d원 모으기" % (220-game.cash)
	var region = game.expedition.room()-2
	if region>=0 and region<actors.size() and not completed.has(region):
		if not game.discovered.has(26+region): return "금빛 상자를 열고 "+NAMES[region]+" 만나기"
		return NAMES[region]+"에게 다가가 E로 보상을 선택하세요"
	if game.bag.has(game.Catalog.SEALED): return "매입소에서 전부 판매하기 전에 유물을 감정하세요"
	if not game.rewarded: return "Q로 연구소 의뢰 확인   ·   보물상자 앞에서 E"
	for i in 3:
		if not completed.has(i):
			return "%dm   ·   보물 발견 후 %s 만나기" % [1-game.expedition.FLOORS[i+2],NAMES[i]]
	for i in range(5,10):
		if not game.expedition.opened.has(i): return "%dm   ·   %s 탐사" % [1-game.expedition.FLOORS[i],game.expedition.NAMES[i]]
	return "500m 도달하기" if game.progress.record<500 else "탐험 완료   ·   J로 도감 확인"

func strike(ore=false):
	hit_ore = ore
	impact = 0.13

func _process(dt):
	if game==null or game.menu.visible: return
	impact = maxf(0,impact-dt)
	var i = game.expedition.room()-2
	if i>=0 and i<actors.size():
		var offset = game.player.position-actors[i].position
		actors[i].rotation.y = atan2(offset.x,offset.z)
