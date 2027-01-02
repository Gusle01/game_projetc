extends Node3D

const Loc = preload("res://locales.gd")

const _NAMES = ["광부 모루","식물학자 이슬","발굴대장 솔"]
static var NAMES:
	get: return Loc.group("guide.NAMES", _NAMES)

const _LINES = [
	"마지막 열차표의 뒷면을 봐. 다음 역은 지하 정글이야.",
	"왕관에 붙은 씨앗이 빛나고 있어. 화석층에서도 자랄까?",
	"시조새 골격이 완성됐어. 이제 200m까지 얼마 안 남았네!"
]
static var LINES:
	get: return Loc.group("guide.LINES", _LINES)

const _REQUESTS = ["폐광의 상자에서 마지막 열차표를 찾아 줄래?", "정글 왕관이 있어야 씨앗의 출처를 알 수 있어.", "뼈를 맞추려면 시조새 골격의 발견 기록이 필요해."]
static var REQUESTS:
	get: return Loc.group("guide.REQUESTS", _REQUESTS)

var game
var completed = {}
var enabled = true
var sold = false
var actors = []
var nameplates = []
var impact = 0.0
var hit_ore = false
var hit_tier = 0
var strike_interval = 0.0

func reward_text(i):
	var value = completed[i]
	if value.begins_with("발굴 수당 "):
		return Loc.t("발굴 수당 %d원") % value.to_int()
	return Loc.t(value)

func setup():
	game = get_parent()
	for i in 3:
		var y = game.expedition.FLOORS[i+2]
		var pos = Vector3(-1.9,y-0.5,0.55)+game.expedition.offset(i+2)
		game.terrain.protected_cells[Vector3i(-2,y-1,1)+Vector3i(game.expedition.offset(i+2))] = true
		var actor = preload("res://character.gd").new()
		add_child(actor)
		actor.position = pos
		actors.append(actor)
		actor.build(5+i)
		actor.settings = game.tool
		var title = Label3D.new()
		Loc.sign_text(title,_NAMES[i])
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
	game.message(NAMES[i]+"   ·   "+reward_text(i))
	game.sound.play("sale")
	game.SaveData.write(game)

func toggle():
	enabled = not enabled
	game.message(Loc.t("목표 안내 켜짐") if enabled else Loc.t("목표 안내 꺼짐"))
	game.SaveData.write(game)

func learning():
	return enabled and not (game.steel or game.drill or game.rewarded or game.lodge.inside) and game.forge.target<0 and game.lodge.tracked<0 and game.orders.active<0 and game.expedition.room()<0

func steel_price():
	return game.social.price(1,game.PRICES.steel)

func ready_to_sell():
	var value = game.total()
	return value>0 and (game.cash+game.net_sale()>=steel_price() or game.bag.size()>=game.capacity)

func lesson():
	if game.cash>=steel_price(): return 3
	if ready_to_sell(): return 2
	if game.pickup_target!=null or (not game.deposits.loose.is_empty() and game.nearest_item()!=null): return 1
	return 0

func destination():
	if game.player.position.y<0: return -1
	if game.cash>=steel_price(): return 1
	return 0 if ready_to_sell() else -1

# The route is derived from the current mine, even after restoring a save.
# A climb has priority over loose ore and over the projected sale price.
func on_ladder():
	var t = game.travel
	return t.climbing>=0 and t.climbing<t.ladders.size()

func route_step():
	if on_ladder() or (game.travel.underground() and game.bag.size()>=game.capacity): return 2
	var phase = lesson()
	if phase<2: return phase
	return 2 if game.travel.underground() else phase+1

func teach_craft():
	var t = game.travel
	return learning() and t.craftable(0) and t.stock+t.stones+t.swift==0 and not on_ladder() and t.near_ladder()<0

func route_note(step):
	var t = game.travel
	if step==2:
		if on_ladder():
			var entry = t.ladders[t.climbing]
			if entry[0].y+entry[2]<0:
				return Loc.t("위쪽에서 Z 연장") if t.stock else Loc.t("지상까지 연장 필요")
			return Loc.t("지상까지 연결됨")
		if t.near_ladder()>=0: return Loc.t("설치한 사다리 사용")
		if t.stones+t.swift>0: return Loc.t("귀환석 %d개") % (t.stones+t.swift)
		if t.stock: return Loc.t("사다리 %d개 · 각 %dm") % [t.stock,t.LENGTH]
		if t.craftable(0): return Loc.t("목재 5개 → 사다리 1개")
		return Loc.t("V 구조 비용 확인")
	if step<2:
		if t.underground() or starting_aim() or (game.camera.rotation.x< -1.26 and game.player.position.distance_to(game.SPAWN)<1.5):
			if teach_craft(): return Loc.t("V 사다리 제작 · 목재 5개")
			if t.near_ladder()>=0: return Loc.t("Z 사다리 타기")
			if t.stock: return Loc.t("Z 사다리 설치") if t.underground() else Loc.t("사다리 %d개 · 각 %dm") % [t.stock,t.LENGTH]
			if t.stones+t.swift: return Loc.t("귀환석 %d개") % (t.stones+t.swift)
			return Loc.t("계단처럼 파세요")
	if step==3: return Loc.t("판매 순수입 +%s") % game.hud.money(game.net_sale())
	if step==4: return Loc.t("곡괭이 구매 후 %s") % game.hud.money(game.cash-steel_price())
	return ""

func climb_tip():
	var t = game.travel
	var entry = t.ladders[t.climbing]
	if entry[0].y+entry[2]<0 and game.player.position.y-entry[0].y>=entry[2]-0.1:
		if t.stock: return Loc.t("Z 사다리 연장   ·   Space 놓기")
		if t.craftable(0): return Loc.t("V 사다리 제작 후 Z로 연장")
		return Loc.t("Z로 내려서 길 찾기 · V 구조 비용 확인")
	return Loc.t("W를 눌러 사다리를 오르세요")

func return_tip():
	var t = game.travel
	if t.climbing>=0: return Loc.t("W로 사다리 오르기   ·   지하에서 Z로 연장")
	if t.near_ladder()>=0: return Loc.t("Z 사다리 타기")
	if t.stones+t.swift>0: return (Loc.t("Z 사다리   ·   ") if t.stock else "")+Loc.t("R 귀환석 %d초   ·   V 승강기와 구조") % t.duration()
	if t.stock>0: return Loc.t("Z 사다리 설치   ·   W 오르기   ·   V 구조")
	if game.building.wood>=5: return Loc.t("W + Space 오르기   ·   V 사다리 제작")
	return Loc.t("W + Space 오르기   ·   V 구조 요청")

func starting_aim():
	return not sold and game.cash==0 and game.discovered.is_empty() and game.bag.is_empty() and game.deposits.loose.is_empty() and game.player.position.distance_to(game.SPAWN)<0.8 and not game.terrain.holes.has(Vector3i(0,0,4))

func first_steps():
	var cost = steel_price()
	var shop = game.nearby()
	var underground = game.player.position.y<0
	if on_ladder(): return climb_tip()
	if underground and (game.cash>=cost or ready_to_sell()):
		if game.travel.near_ladder()>=0: return Loc.t("Z 사다리 타기")
		if game.travel.stones+game.travel.swift>0: return return_tip()
		if game.travel.stock>0: return Loc.t("천장이 열린 곳에서 Z로 사다리 설치")
		if game.travel.craftable(0): return Loc.t("V 사다리 제작 · 계단은 W + Space로 오르기")
		return return_tip()
	if game.cash>=cost:
		if game.cash<game.social.price(1,game.PRICES.drill):
			return Loc.t("철물점에서 E로 대화해 강철 곡괭이를 사세요")
		return Loc.t("철물점에서 E   ·   강철 곡괭이 %d원 또는 드릴 %d원") % [cost,game.social.price(1,game.PRICES.drill)]
	if not game.bag.is_empty() and game.total()==0:
		if underground and game.bag.size()>=game.capacity: return return_tip()
		return Loc.t("Tab에서 보관을 해제하면 판매할 수 있어요")
	if ready_to_sell():
		if shop==0:
			if game.keys.code_for(KEY_E)<0: return Loc.t("매입소에서 E로 대화 후 Enter로 판매")
			return Loc.t("매입소에서 E로 대화하고 한 번 더 눌러 판매하세요")
		return Loc.t("금화 간판의 매입소로 가세요")
	if game.pickup_target!=null: return Loc.t("조준한 광물을 F로 주우세요") if game.pickup_in_reach else Loc.t("광물에 조금 더 가까이 가세요")
	if not game.deposits.loose.is_empty() and game.nearest_item()!=null: return Loc.t("떨어진 광물을 조준하고 F로 주우세요")
	if abs(game.player.position.x)>6 or abs(game.player.position.z)>6: return Loc.t("울타리 안 잔디 마당으로 가세요")
	if sold or not game.bag.is_empty():
		var gap = cost-game.cash+game.travel.debt-game.total()
		return Loc.t("계단처럼 파며 %d원 더 모으세요") % gap
	return Loc.t("발밑을 보고 좌클릭으로 땅을 파세요")

func goal():
	if not enabled: return ""
	if game.lodge.inside: return Loc.t("발굴 박물관   ·   E로 제작과 집 꾸미기")
	if game.forge.target>=0: return game.forge.goal()
	if game.orders.active>=0:
		if game.orders.ready():
			return Loc.t("납품 준비 완료   ·   매입소에서 납품 의뢰 열기") if game.nearby()==0 else Loc.t("납품 준비 완료   ·   지상 매입소로 가세요")
		if game.bag.size()>=game.capacity: return Loc.t("가방이 가득 찼어요   ·   Tab 가방   /   V 탐험 준비")
		return Loc.t("납품   /   ")+game.orders.requirements(game.orders.active)+Loc.t("   ·   Q 의뢰")
	var room = game.expedition.room()
	if room>=7 and not game.expedition.opened.has(room): return Loc.t("금빛 상자에서 E   ·   강화 장신구 획득")
	if room>=5 and not game.expedition.opened.has(room):
		return game.expedition.deep.goal(room)
	if game.lodge.tracked>=0:
		var index = game.lodge.tracked
		if game.lodge.ready_to_craft(index):
			return Loc.t("%s 재료 준비 완료   ·   집 제작대에서 만들기") % game.lodge.GOODS[index]
		if game.bag.size()>=game.capacity: return Loc.t("가방이 가득 찼어요   ·   Tab 가방   /   V 탐험 준비")
		return game.lodge.GOODS[index]+"   /   "+game.lodge.materials(index)
	var hint = game.career.hint(game)
	if hint!="" and game.bag.size()<game.capacity: return hint
	if (game.steel or game.drill) and not game.rewarded and room<2 and game.progress.record<game.expedition.depth(2):
		if game.solved: return Loc.t("마을 연구소에서 진 박사에게 보상 받기")
		if game.discovered.has(6) and game.discovered.has(7): return Loc.t("%dm 멈춘 시계 앞에서 E로 시간 맞추기") % game.expedition.depth(1)
		if game.bag.size()>=game.capacity:
			return return_tip() if game.player.position.y<0 else Loc.t("금화 간판의 매입소로 가세요")
		if game.discovered.has(6): return Loc.t("%dm 시계의 방에서 태양 나침반 찾기") % game.expedition.depth(1)
		if not game.relic and game.progress.record<game.layout.capsule_depth()+5: return Loc.t("연구소 의뢰 Q   ·   %dm 타임캡슐 찾기") % game.layout.capsule_depth()
		return Loc.t("연구소 의뢰 Q   ·   %dm 비취 동굴에서 황동 열쇠 찾기") % game.expedition.depth(0)
	if game.discovered.size()>=3 and not game.lodge.adopted and (game.steel or game.drill):
		return Loc.t("상점 맞은편 집에서 두더지 토리 만나기")
	if learning(): return first_steps()
	var region = game.expedition.room()-2
	if region>=0 and region<actors.size() and not completed.has(region):
		if not game.discovered.has(26+region): return Loc.t("금빛 상자를 열고 %s 만나기") % NAMES[region]
		return NAMES[region]+Loc.t("에게 다가가 E로 보상을 선택하세요")
	if game.bag.has(game.Catalog.SEALED): return Loc.t("매입소에서 전부 판매하기 전에 유물을 감정하세요")
	if not game.rewarded: return Loc.t("Q로 연구소 의뢰 확인   ·   보물상자 앞에서 E")
	for i in 3:
		if not completed.has(i):
			return Loc.t("%dm   ·   보물 발견 후 %s 만나기") % [1-game.expedition.FLOORS[i+2],NAMES[i]]
	for i in range(5,10):
		if not game.expedition.opened.has(i): return Loc.t("%dm   ·   %s 탐사") % [1-game.expedition.FLOORS[i],game.expedition.NAMES[i]]
	return Loc.t("500m 도달하기") if game.progress.record<500 else Loc.t("탐험 완료   ·   J로 도감 확인")

func strike(ore,interval):
	strike_interval = interval
	hit_ore = ore>=0
	hit_tier = game.Catalog.TIERS[ore] if hit_ore else 0
	impact = 0.13

func _process(dt):
	if game==null or game.menu.visible: return
	impact = maxf(0,impact-dt)
	var i = game.expedition.room()-2
	if i>=0 and i<actors.size():
		var offset = game.player.position-actors[i].position
		actors[i].rotation.y = atan2(offset.x,offset.z)
