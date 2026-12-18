extends Node3D

const Loc = preload("res://locales.gd")

const DEPTHS = [50,100,200,300,400,500]
const PRICES = [500,1000,3000,6000,10000,20000]
const PARTS = [{0:5},{9:5},{10:5},{38:3},{43:5},{45:5}]
const LENGTH = 8.0
const CHARGE = 5.0
var game
var ladders = []
var stations = {}
var stock = 3
var stones = 1
var climbing = -1
var confirming = false
var origin = Vector3.ZERO
var docked = false

func _ready():
	game = get_parent()
	process_mode = Node.PROCESS_MODE_PAUSABLE

func state():
	return {"stock":stock,"stones":stones,"ladders":ladders,"stations":stations,"climbing":climbing,"docked":docked}

func restore(data):
	for key in state():
		if data.has(key): set(key,data[key])
	for entry in ladders: ladder_art(entry)
	for i in stations: station_art(i)

func ladder_art(entry):
	var frame = Node3D.new()
	add_child(frame)
	frame.position = entry[0]
	frame.rotation.y = entry[1]
	var h = entry[2]
	for side in [-1,1]:
		game.box(frame,Vector3(side*0.38,h/2,-0.58),Vector3(0.075,h,0.08),"c58348")
		for y in [0.15,h-0.15]:
			game.box(frame,Vector3(side*0.38,y,-0.58),Vector3(0.1,0.22,0.1),"ffce63")
	for j in ceili(h/0.42):
		game.box(frame,Vector3(0,0.1+0.42*j,-0.58),Vector3(0.8,0.065,0.1),"f3c77b")

func station_art(i):
	var frame = Node3D.new()
	add_child(frame)
	frame.position = stations[i]
	for side in [-1,1]:
		game.box(frame,Vector3(side*0.85,1.28,0),Vector3(0.14,2.65,0.16),"384b57")
		for j in 4:
			var strip = game.box(frame,Vector3(side*0.85,0.32+0.57*j,0),Vector3(0.17,0.16,0.19),"6affcf")
			strip.material_override.emission_enabled = true
			strip.material_override.emission = Color("50dfa9")
	for side in [-1,1]:
		var bracket = game.box(frame,Vector3(side*0.64,2.13,0),Vector3(0.14,0.68,0.14),"d9954a")
		bracket.rotate_z(-side*0.74)
		game.box(frame,Vector3(side*0.85,0.14,0),Vector3(0.33,0.28,0.34),"d9954a")
	game.box(frame,Vector3(0,2.54,0),Vector3(1.92,0.4,0.24),"214356")
	var sign_text = Label3D.new()
	frame.add_child(sign_text)
	sign_text.position = Vector3(0,2.54,0.14)
	sign_text.text = "%d m" % DEPTHS[i]
	sign_text.font_size = 56
	sign_text.modulate = Color("ffda88")
	sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED

func supply_cost(stone,batches):
	return game.store_cost(1,300 if stone else 80,batches)

func buy(stone,batches=1):
	if batches not in game.SHOP_BATCHES: return
	if game.menu.shop!=1 or not game.pay(supply_cost(stone,batches)): return
	if stone: stones += batches
	else: stock += batches
	game.sound.play("sale")
	game.SaveData.write(game)
	game.menu.refresh()
	game.menu.info.text = supplies()

func supplies():
	return Loc.t("사다리 %d개    ·    귀환석 %d개") % [stock,stones]

func near_ladder():
	var pos = game.player.position
	for i in ladders.size():
		var d = pos-ladders[i][0]
		if d.y>=-0.55 and d.y<=ladders[i][2]+0.45 and Vector2(d.x,d.z).length()<0.92: return i
	return -1

func ladder():
	if game.lodge.inside: return
	if climbing>=0:
		var current = ladders[climbing]
		if game.player.position.y-current[0].y>=current[2]-0.1 and underground() and stock>0:
			place()
		else: climbing = -1
		return
	var i = near_ladder()
	if i>=0:
		climbing = i
	else:
		place()

func place():
	var p = game.player.position
	if p.y>=0:
		game.message(Loc.t("파낸 통로 안에서 Z로 사다리를 설치하세요"))
		return
	if stock<=0:
		game.message(Loc.t("사다리가 없어요   ·   V 이동과 구조"))
		return
	# Keep the physical terrain intact. Stop at a ceiling in a sloped tunnel.
	var h = minf(LENGTH,0.65-p.y)
	var eye = game.camera.global_position
	var query = PhysicsRayQueryParameters3D.create(eye,eye+Vector3.UP*h,1,[game.player.get_rid()])
	var hit = game.get_world_3d().direct_space_state.intersect_ray(query)
	if hit: h = minf(h,hit.position.y-p.y-1.85)
	if h<0.6:
		game.message(Loc.t("위쪽 바위를 더 파야 사다리를 설치할 수 있어요"))
		return
	var entry = [p,game.player.rotation.y,h]
	climbing = ladders.size()
	ladders.append(entry)
	ladder_art(entry)
	stock -= 1
	game.sound.play("find")
	game.SaveData.write(game)

func move(dir,jump):
	var p = game.player
	if docked and (dir!=Vector3.ZERO or jump or climbing>=0): docked = false
	if docked:
		p.velocity = Vector3.ZERO
		return
	if climbing<0: return
	if jump or dir.x!=0:
		climbing = -1
		if jump: p.velocity.y = 5.0
		return
	var entry = ladders[climbing]
	var y = p.position.y-entry[0].y
	p.velocity = Vector3.UP*(-dir.z*3.6)
	if dir.z<0 and y>=entry[2]:
		p.velocity = Vector3.ZERO
		if p.position.y>=0:
			climbing = -1
			p.velocity.y = 6.5
			game.trail.finish()
			game.SaveData.write(game)
		else:
			for i in ladders.size():
				var d = p.position-ladders[i][0]
				if i!=climbing and d.y>=-0.5 and d.y<ladders[i][2]-0.2 and Vector2(d.x,d.z).length()<0.92:
					climbing = i
					return
	elif dir.z>0 and y<=0:
		p.velocity = Vector3.ZERO
		for i in ladders.size():
			var d = p.position-ladders[i][0]
			if i!=climbing and d.y>0.2 and d.y<=ladders[i][2]+0.5 and Vector2(d.x,d.z).length()<0.92:
				climbing = i
				return

func charge(dt,held,moving):
	if not held:
		game.recall_latched = false
		game.recall = 0
		return false
	if game.recall_latched or game.player.position.y>=0 or game.lodge.inside:
		game.recall = 0
		return false
	if stones<=0:
		game.message(Loc.t("귀환석이 없어요   ·   V 이동과 구조"))
		game.recall_latched = true
		return false
	if game.recall==0: origin = game.player.position
	if moving or game.player.position.distance_to(origin)>0.1:
		game.recall = 0
		game.recall_latched = true
		game.message(Loc.t("귀환석 사용 취소   ·   움직이지 말고 다시 누르세요"))
		return false
	game.recall += dt
	if game.recall<CHARGE: return false
	stones -= 1
	game.recall_latched = true
	game.home(true)
	return true

func underground():
	return not game.lodge.inside and game.player.position.y<0

func station():
	if not underground(): return -1
	for i in DEPTHS.size():
		if stations.has(i):
			if game.player.position.distance_to(stations[i])<=2.6: return i
		elif absf(0.5-game.player.position.y-DEPTHS[i])<=2.5: return i
	return -1

func repair(i):
	if i!=station() or i<0 or stations.has(i) or not game.player.is_on_floor(): return
	if not game.social.enough(PARTS[i]) or not game.pay(PRICES[i]): return
	game.social.spend(PARTS[i])
	stations[i] = game.player.position
	station_art(i)
	game.sound.play("sale")
	game.SaveData.write(game)
	game.menu.refresh()

func ride(to):
	var from = station()
	if game.lodge.inside or (underground() and not stations.has(from)): return
	if not underground() and game.nearby()!=4: return
	if to==from or (to!=-1 and not stations.has(to)): return
	game.menu.dismiss()
	if to==-1:
		game.home(true)
		return
	game.risk.reset()
	climbing = -1
	game.player.position = stations[to]
	game.player.velocity = Vector3.ZERO
	docked = true
	game.message(Loc.t("%dm 정거장 도착   ·   이동하면 하차합니다") % DEPTHS[to])
	game.SaveData.write(game)

func fee():
	return ceili(game.cash*0.1)

func rescue(outside=false):
	if not underground(): return
	var cost = fee()
	game.cash -= cost
	if outside: game.player.position = game.SPAWN
	if game.menu.visible: game.menu.dismiss()
	game.home()
	game.message(Loc.t("구조 완료   ·   비용 %s   ·   가방과 장비 유지") % game.hud.money(cost))

func request():
	if confirming: rescue()
	else:
		confirming = true
		game.menu.refresh()

func open():
	confirming = false
	game.menu.show_page(game.menu.TRAVEL)

func hint():
	if climbing>=0:
		if game.player.position.y-ladders[climbing][0].y>=ladders[climbing][2]-0.1 and stock>0:
			return Loc.t("Z 사다리 연장   ·   Space 놓기")
		return Loc.t("W 오르기   ·   S 내리기   ·   Z 놓기")
	if near_ladder()>=0 and station()<0: return Loc.t("Z 사다리 타기")
	if not underground(): return ""
	var i = station()
	if i>=0: return Loc.t("V   %dm 승강기   ·   ") % DEPTHS[i]+(Loc.t("탑승") if stations.has(i) else Loc.t("정거장 수리"))
	for id in stations:
		var d = game.player.to_local(stations[id])
		if absf(d.y)<3:
			var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(d.x,-d.z)/(PI/4)),8)]
			return Loc.t("%s   %dm 정거장   %.1fm") % [arrow,DEPTHS[id],d.length()]
	return ""

func panel(m):
	var i = station()
	m.title.text = Loc.t("승강기 노선과 구조")
	m.balance.text = supplies()+"    ·    "+game.hud.money(game.cash)
	if confirming:
		m.title.text = Loc.t("구조를 요청할까요?")
		m.info.text = Loc.t("소지금 10% 차감   ·   가방과 장비 유지")
		m.choice(Loc.t("구조 요청 확정    −")+game.hud.money(fee()),request)
		m.choice(Loc.t("취소"),open)
		return
	var can_ride = stations.has(i) or (not underground() and game.nearby()==4)
	m.info.text = Loc.t("수리한 정거장끼리 무료 이동   ·   도착 후 움직이면 하차") if can_ride else Loc.t("목표 깊이 ±2.5m 안에서 바닥에 서서 수리   ·   보관 및 목표 재료 제외")
	if not underground() and not can_ride: m.info.text = Loc.t("지상 승강기 앞에서 개통한 정거장까지 무료로 이동할 수 있어요")
	if stations.has(i): m.choice(Loc.t("지상으로 이동"),ride.bind(-1))
	for id in DEPTHS.size():
		var kind = PARTS[id].keys()[0]
		var label = "%dm    " % DEPTHS[id]
		var fixed = stations.has(id)
		if fixed:
			label += Loc.t("현재 정거장") if i==id else (Loc.t("개통 완료   ·   이동") if can_ride else Loc.t("개통 완료"))
		else:
			label += "%s %d/%d   ·   %s" % [game.LOOT[kind],game.social.free_count(kind),PARTS[id][kind],game.hud.money(PRICES[id])]
			if id==i: label += "   ·   "+(Loc.t("수리하기") if game.player.is_on_floor() else Loc.t("바닥에 서세요"))
		var b = m.choice(label,ride.bind(id) if fixed else repair.bind(id))
		b.disabled = (not can_ride or i==id) if fixed else (i!=id or not game.player.is_on_floor() or game.cash<PRICES[id] or not game.social.enough(PARTS[id]))
		if i==id: b.add_theme_color_override("font_disabled_color",Color("ffda88"))
	if underground():
		var btn = m.choice(Loc.t("고립 시 구조 요청   ·   소지금 10%   (")+game.hud.money(fee())+")",request)
		btn.add_theme_stylebox_override("normal",m.style("6c3d42"))
