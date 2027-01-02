extends Node3D

const Loc = preload("res://locales.gd")

const _RANKS = ["첫 만남","이웃","친구","단짝"]
static var RANKS:
	get: return Loc.group("residents.RANKS", _RANKS)

const STEPS = [0,20,50,90]
const FAVORITES = [1,9,4,5,2]
const _FESTIVALS = ["금빛 동전 장터","불꽃 대장간의 밤","달빛 빵 축제","별빛 관측회","광차 등불제"]
static var FESTIVALS:
	get: return Loc.group("residents.FESTIVALS", _FESTIVALS)

const _THANKS = [
	"이 동전의 흠집, 할아버지가 남긴 표시야. 정말 고마워!",
	"쇳결이 아주 곱다! 첫 망치를 만들 때 쓰던 철이야.",
	"이 초록빛이 보고 싶었어요. 고향 언덕이 꼭 이 빛깔이거든요.",
	"보라색 빛이 두 갈래로 갈라지는군. 멋진 표본이야!",
	"수정을 종에 달면 소리가 멀리 닿는대요. 같이 들어 봐요."
]
static var THANKS:
	get: return Loc.group("residents.THANKS", _THANKS)

# One unclaimed chapter per shop. Materials are only spent at hand-in.
const _STORIES = [
	[["멈춘 저울","할아버지 저울에서 축이 빠졌어. 구리로 새 축을 만들 수 있을까?",{0:2},"바늘이 다시 움직여! 저울 밑에서 낡은 동전 자국도 찾았어."],
	["첫 손님의 동전","그 자국에 맞는 옛 동전과 덮개로 쓸 수정이 필요해.",{1:2,2:1},"동전 뒤에 내 생일이 새겨져 있네. 할아버지의 첫 손님은 나였어."]],
	[["부엌에서 온 삽","어릴 때 숟가락으로 만든 삽이야. 손잡이를 다시 감고 싶어.",{0:2},"구리 손잡이가 잘 맞네. 이제 진짜 땅을 팔 수 있게 날을 달자!"],
	["세상에서 작은 삽","날을 벼릴 철광석이랑 화덕에 넣을 무연탄을 부탁해.",{9:1,8:1},"토리한테 줬더니 꽃씨 심을 구멍을 팠어. 내 첫 삽도 쓸모가 있구나!"]],
	[["빵에 남은 발자국","토리 발자국을 찍은 빵틀을 만들고 싶어요. 구리가 필요해요.",{0:1},"토리가 자기 발을 쏙 넣었어요. 모양이 참 귀엽죠?"],
	["고향 언덕의 빵집","고향 빵집의 초록 간판을 여기에 걸고 싶어요. 비취와 수정을 찾아 줄래요?",{4:1,2:1},"간판에 불을 켜니 여기도 고향 같아요. 오늘 첫 빵은 당신 몫이에요."]],
	[["두 개의 그림자","등불 하나에 그림자가 둘이라네. 수정으로 빛을 나눠 보세.",{2:1},"그림자 하나가 천천히 움직여. 바위에 비친 별빛이었어!"],
	["지하의 별자리","자수정 렌즈와 금테를 만들면 지하에서도 별을 볼 수 있을 걸세.",{5:1,3:1},"새 별자리가 보이는군. 함께 찾았으니 우리 둘의 이름을 붙이지."]],
	[["빈 승강기의 종","빈 칸에서 자꾸 벨이 울려요. 구리선을 갈아 볼까요?",{0:2},"배선은 멀쩡한데 바람이 불 때마다 종이 흔들려요."],
	["돌아오는 신호","수정 종과 철제 고리를 달아 바람의 방향을 들어 봐요.",{2:1,9:1},"바람이 옛 갱도에서 오는군요. 이제 저 소리를 듣고 다들 집을 찾겠죠."]]
]
static var STORIES:
	get: return Loc.group("residents.STORIES", _STORIES)

const _CRAFTS = [
	["비취 나침반",{4:1,2:2},1,"줍기 거리 +0.35m"],
	["자수정 별핀",{5:2,3:1},2,"강화 성공률 +5%p"],
	["은빛 풍차",{10:2,11:1},2,"마을 생산 속도 +10%p"]
]
static var CRAFTS:
	get: return Loc.group("residents.CRAFTS", _CRAFTS)

var game
var points = [0,0,0,0,0]
var chapters = [0,0,0,0,0]
var gifted = [false,false,false,false,false]
var day = 1
var stamps = 0
var crafted = [false,false,false]
var won = false
var cards = []
var matched = []
var flipped = []
var panel = preload("res://resident_panel.gd").new()
var garland = Node3D.new()
var trophies = []
var rotor = Node3D.new()
var celebrating = false
var banner = Label3D.new()
var lantern_color = StandardMaterial3D.new()

func _ready():
	game = get_parent()
	panel.social = self

func state():
	return {"points":points,"chapters":chapters,"gifted":gifted,"day":day,"stamps":stamps,"crafted":crafted,"won":won}

func restore(data):
	if not data is Dictionary: return
	for i in 5:
		if data.get("points") is Array and data.points.size()>i: points[i] = clampi(data.points[i],0,100)
		if data.get("chapters") is Array and data.chapters.size()>i: chapters[i] = clampi(data.chapters[i],0,2)
		if data.get("gifted") is Array and data.gifted.size()>i: gifted[i] = data.gifted[i]==true
	for i in 3:
		if data.get("crafted") is Array and data.crafted.size()>i: crafted[i] = data.crafted[i]==true
	day = maxi(1,data.get("day",1))
	stamps = maxi(0,data.get("stamps",0))
	won = data.get("won",false)==true

func rank(i):
	for r in [3,2,1]:
		if points[i]>=STEPS[r]: return r
	return 0

func price(i,base):
	return base-floori(base*rank(i)*0.05)

func premium():
	return rank(0)*5+(10 if game.lodge.expanded.has(0) else 0)

func sale(base):
	return base+floori(base*premium()/100.0)

func free_count(kind):
	return game.bag.count(kind)-game.reserved(kind)

func enough(needs):
	for kind in needs:
		if free_count(kind)<needs[kind]: return false
	return true

func spend(needs):
	for kind in needs:
		for n in needs[kind]: game.quality.take(game.bag,kind)

func present(i):
	return not game.lodge.inside and game.nearby()==i

func reward(i,amount):
	var old = rank(i)
	var gain = mini(amount,100-points[i])
	points[i] += gain
	var note = Loc.t("호감도 +%d") % gain if gain>0 else Loc.t("호감도 최대")
	if rank(i)>old: note += "   ·   "+RANKS[rank(i)]+Loc.t(" 달성!")
	return note

func finish(message,words=""):
	panel.note = message
	panel.words = words
	game.sound.play("rare")
	game.SaveData.write(game)
	if game.menu.visible and game.menu.shop==game.menu.LIFE: game.menu.refresh()

func gift(i,kind):
	if not present(i) or gifted[i] or points[i]>=100 or kind not in [0,FAVORITES[i]] or free_count(kind)<1: return
	game.quality.take(game.bag,kind)
	gifted[i] = true
	var favorite = kind==FAVORITES[i]
	finish(reward(i,25 if favorite else 12),THANKS[i] if favorite else Loc.t("고마워요! 직접 캐 온 선물이라 더 반가워요."))

func can_deliver(i,chapter):
	return present(i) and chapters[i]==chapter and chapter<2 and rank(i)>=chapter+1 and enough(STORIES[i][chapter][2])

func deliver(i,chapter):
	if not can_deliver(i,chapter): return
	var story = STORIES[i][chapter]
	spend(story[2])
	chapters[i] += 1
	stamps += 1
	if i==2 and chapter==1: game.bread += 1
	finish(reward(i,25)+Loc.t("   ·   축제 도장 +1")+(Loc.t("   ·   빵 +1") if i==2 and chapter==1 else ""),story[3])

func can_craft(i):
	return game.lodge.inside and not crafted[i] and stamps>=CRAFTS[i][2] and enough(CRAFTS[i][1])

func craft(i):
	if not can_craft(i): return
	var recipe = CRAFTS[i]
	spend(recipe[1])
	stamps -= recipe[2]
	crafted[i] = true
	trophies[i].show()
	finish(recipe[0]+Loc.t(" 완성   ·   ")+recipe[3])

func host():
	return (day-1)%5

func festival():
	return game.day_time>=17.0/24 and game.day_time<22.0/24

func next_day():
	day += 1
	game.office.next_day()
	gifted.fill(false)
	won = false
	cards.clear()
	flipped.clear()
	matched.clear()

func rest():
	if not game.lodge.inside or game.day_time>=17.0/24: return
	game.day_time = 17.0/24
	game.village.update(game.day_time)
	update_party()
	finish(Loc.t("오후 5시가 됐어요. 마당에서 N을 눌러 축제에 참여하세요."))

func can_play():
	return festival() and not won and game.village.weather.outdoors()

func deal():
	if not cards.is_empty() or not can_play(): return
	var rng = RandomNumberGenerator.new()
	rng.seed = game.deposits.world_seed ^ (day*2507)
	var pool = [0,1,2,3,4,5,9,10]
	var kinds = [FAVORITES[host()]]
	pool.erase(kinds[0])
	while kinds.size()<4: kinds.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	var deck = kinds+kinds
	while not deck.is_empty(): cards.append(deck.pop_at(rng.randi_range(0,deck.size()-1)))

func flip(index):
	if not can_play() or index<0 or index>=cards.size() or index in matched: return
	if flipped.size()==2: flipped.clear()
	if index in flipped: return
	flipped.append(index)
	game.sound.play("find")
	panel.note = Loc.t("같은 그림 두 장을 찾아보세요.")
	if flipped.size()==2:
		if cards[flipped[0]]==cards[index]:
			matched.append_array(flipped)
			flipped.clear()
			panel.note = Loc.t("한 쌍 완성!   ·   %d / 4") % (matched.size()/2)
		else: panel.note = Loc.t("다른 그림이에요. 다음 카드를 누르면 두 장이 뒤집혀요.")
	if matched.size()==8:
		won = true
		stamps += 1
		finish(game.menu.PEOPLE[host()]+" "+reward(host(),15)+Loc.t("   ·   축제 도장 +1"))
	else: game.menu.refresh()

func setup():
	add_child(garland)
	lantern_color.emission_enabled = true
	garland.add_child(banner)
	banner.position = Vector3(0,6.18,-6.73)
	banner.font_size = 58
	banner.outline_size = 14
	banner.pixel_size = 0.0068
	banner.modulate = Color("ffeabe")
	game.box(garland,banner.position+Vector3.FORWARD*0.09,Vector3(4.98,0.66,0.09),"743834")
	for side in [-1,1]:
		game.box(garland,banner.position+Vector3(side*2.29,0,0),Vector3(0.19,0.19,0.04),"ffcb52").rotate_z(PI/4)
		game.box(garland,banner.position+Vector3(side*1.86,0.58,-0.09),Vector3(0.045,0.57,0.04),"65302c")
	for side in [-1,1]:
		for j in 7:
			var p = Vector3(side*6.95,1.92,j*2-6)
			game.box(garland,p+Vector3.DOWN*0.62,Vector3(0.064,1.26,0.064),"593840")
			var lamp = preload("res://character.gd").ball(garland,p,Vector3(0.39,0.53,0.39),"ff9740")
			lamp.material_override = lantern_color
			for dir in [-1,1]:
				game.box(garland,p+Vector3.UP*0.24*dir,Vector3(0.24,0.066,0.24),"7c3332")
			game.box(garland,p+Vector3.DOWN*0.39,Vector3(0.076,0.24,0.076),"ffc34b")
	for i in 3:
		var stand = Node3D.new()
		game.lodge.room.add_child(stand)
		stand.position = Vector3((i-1)*1.21,2.02,5.59)
		game.box(stand,Vector3.UP*1.27,Vector3(0.79,0.96,0.12),"633e2a")
		game.box(stand,Vector3(0,1.27,-0.07),Vector3(0.69,0.86,0.06),"1a4246")
		var gem = game.deposits.loot_model([4,5,10][i])
		stand.add_child(gem)
		gem.position = Vector3(0,1.36,-0.23)
		gem.scale = Vector3.ONE*[0.56,0.63,0.34][i]
		var center = Vector3(0,1.36,-0.2)
		if i==0:
			var rim = TorusMesh.new()
			rim.inner_radius = 0.209
			rim.outer_radius = 0.25
			game.deposits.detail(stand,rim,center,"ffd06a").rotate_x(PI/2)
			for side in [-1,1]:
				var needle = game.box(stand,center+Vector3(0.045*side,0.083*side,-0.19),Vector3(0.047,0.19,0.028),"ff744c" if side==1 else "ffeda6")
				needle.rotate_z(-0.5)
		elif i==1:
			for j in 5:
				var angle = j*TAU/5
				game.box(stand,center+Vector3.UP.rotated(Vector3.BACK,angle)*0.17,Vector3(0.094,0.19,0.04),"ffd774").rotate_z(angle)
		else:
			stand.add_child(rotor)
			rotor.position = center
			for j in 4:
				var angle = j*PI/2
				game.box(rotor,Vector3(0.038,0.14,0).rotated(Vector3.BACK,angle),Vector3(0.092,0.21,0.056),"91e3ec" if j%2 else "ffca67").rotate_z(angle)
		game.lodge.placard(stand,CRAFTS[i][0],Vector3(0,0.99,-0.16),0.0025,PI)
		stand.visible = crafted[i]
		trophies.append(stand)
	garland.hide()
	update_party()

func update_party():
	var open = festival()
	if open==celebrating: return
	celebrating = open
	garland.visible = open
	if not open: return
	banner.text = game.keys.text(FESTIVALS[host()]+"   [N]")
	var color = Color(game.menu.dialogue.ACCENTS[host()])
	lantern_color.emission = color*0.88
	lantern_color.albedo_color = color
	if game.village.weather.outdoors(): game.message(FESTIVALS[host()]+Loc.t(" 시작   ·   N으로 참여"))


func _process(dt):
	if crafted[2] and game.lodge.inside and not game.menu.visible and not game.tool.reduced:
		rotor.rotate_z(dt*0.76)
