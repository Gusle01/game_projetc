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
var impact = 0.0

func setup():
	game = get_parent()
	for i in 3:
		var y = game.expedition.FLOORS[i+2]
		var pos = Vector3(-1.9,y-0.5,0.55)
		game.terrain.protected_cells[Vector3i(-2,y-1,1)] = true
		var actor = Node3D.new()
		add_child(actor)
		actor.position = pos
		actors.append(actor)
		var coat = ["e18b3c","3f9a82","ac5f42"][i]
		for side in [-1,1]:
			game.box(actor,Vector3(0.16*side,0.34,0),Vector3(0.24,0.68,0.25),"26384b")
			game.box(actor,Vector3(0.16*side,0.098,0.05),Vector3(0.27,0.19,0.39),"62442c")
			game.box(actor,Vector3(0.38*side,0.9,0),Vector3(0.16,0.51,0.23),coat)
			game.box(actor,Vector3(0.38*side,0.62,0),Vector3.ONE*0.16,"f2bc89")
		game.box(actor,Vector3(0,0.89,0),Vector3(0.6,0.65,0.36),coat)
		game.box(actor,Vector3(0,0.69,0),Vector3(0.64,0.09,0.4),"493340")
		game.box(actor,Vector3(0,1.44,0),Vector3(0.49,0.47,0.46),"efbb88")
		for side in [-1,1]:
			game.box(actor,Vector3(side*0.116,1.47,0.24),Vector3(0.055,0.079,0.02),"1c2b37")
		game.box(actor,Vector3(0,1.33,0.24),Vector3(0.12,0.03,0.02),"964337")
		game.box(actor,Vector3(0,1.74,0),Vector3(0.56,0.24,0.49),coat)
		game.box(actor,Vector3(0,1.64,0),Vector3(0.75,0.05,0.68),"f5c86a")
		game.box(actor,Vector3(0,1.76,0.26),Vector3(0.17,0.15,0.05),"fff4bf")
		var title = Label3D.new()
		title.text = NAMES[i]
		title.font_size = 42
		title.outline_size = 10
		title.pixel_size = 0.006
		title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.add_child(title)
		title.position.y = 2.13
		actor.rotation.y = 0.55

func nearby():
	var index = game.expedition.room()-2
	if index<0: return -1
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
	if game.discovered.size()>=3 and not game.lodge.adopted and (game.steel or game.drill):
		return "상점 맞은편 집에서 두더지 토리 만나기"
	if not sold and not game.drill and not game.steel:
		if game.nearby()==0 and not game.bag.is_empty(): return "E로 매입소를 열고 전부 판매하세요"
		if game.bag.is_empty(): return "발밑을 보고 왼쪽 버튼을 눌러 땅을 파세요"
		if game.bag.size()>=game.capacity or game.total()>=500: return "R을 2초 눌러 판매하러 돌아가세요"
		return "첫 가방 채우기   %d / %d   ·   Tab으로 확인" % [game.bag.size(),game.capacity]
	if not game.drill and not game.steel:
		if game.cash>=220: return "철물점에서 E   ·   강철 삽 220원 또는 드릴 500원"
		return "다시 채굴해서 강철 삽 구입비 %d원 모으기" % (220-game.cash)
	var region = game.expedition.room()-2
	if region>=0 and not completed.has(region):
		if not game.discovered.has(26+region): return "금빛 상자를 열고 "+NAMES[region]+" 만나기"
		return NAMES[region]+"에게 다가가 E로 보상을 선택하세요"
	if game.bag.has(game.Catalog.SEALED): return "매입소에서 전부 판매하기 전에 유물을 감정하세요"
	if not game.rewarded: return "Q로 연구소 의뢰 확인   ·   보물상자 앞에서 E"
	for i in 3:
		if not completed.has(i):
			return "%dm   ·   보물 발견 후 %s 만나기" % [1-game.expedition.FLOORS[i+2],NAMES[i]]
	return "200m 도달하기" if game.progress.record<200 else "탐험 완료   ·   J로 도감 확인"

func strike():
	impact = 0.13

func _process(dt):
	if game==null or game.menu.visible: return
	impact = maxf(0,impact-dt)
	var k = impact/0.13
	game.dot.scale = Vector2.ONE*(1+k*0.55)
	game.dot.pivot_offset = game.dot.size*0.5
	game.dot.modulate = Color.WHITE.lerp(Color("ffbd4a"),k)
	var i = game.expedition.room()-2
	if i>=0:
		var offset = game.player.position-actors[i].position
		actors[i].rotation.y = atan2(offset.x,offset.z)
