extends Node3D

const Loc = preload("res://locales.gd")

# Station IDs 0–5 belong to existing saves. Insert 150m in display order only.
const DEPTHS = [50,100,200,300,400,500,150]
const ROUTE = [0,1,6,2,3,4,5]
const LIMITS = [0,50,150,300,500]
const NAMES = ["수동 승강기","전동 승강기","산업용 승강기","심층 승강기"]
const PRICES = [1500,5000,15000,40000]
const PARTS = [{0:3},{9:3,0:3},{},{45:3}]
const LENGTH = 8.0
const CHARGE = 5.0
const RECIPES = [{2:2,0:1},{4:1,5:1}]
var game
var ladders = []
var stations = {}
var stock = 0
var stones = 0
var swift = 0
var use_swift = false
var blueprint = false
var tier = 0
var debt = 0
var climbing = -1
var confirming = false
var origin = Vector3.ZERO
var docked = false
var trip
var page = 0
var from_bag = false
var prep = preload("res://travel_panel.gd").new()

func _ready():
	game = get_parent()
	process_mode = Node.PROCESS_MODE_PAUSABLE

func state():
	return {"tier":tier,"swift":swift,"use_swift":use_swift,"blueprint":blueprint,"debt":debt,"stock":stock,"stones":stones,"ladders":ladders,"stations":stations,"climbing":climbing,"docked":docked}

func restore(data):
	for key in state():
		if data.has(key): set(key,data[key])
	if not data.has("tier"):
		if game.lift: tier = 1
		if game.express: tier = 2
		for id in stations:
			while LIMITS[tier]<DEPTHS[id]: tier += 1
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
	for dx in [-0.65,0.65]:
		game.box(frame,Vector3(dx,1.7,-0.66),Vector3(0.045,3.4,0.045),"b4c6c9")
	game.box(frame,Vector3(0,0.02,-0.20),Vector3(1.8,0.06,1.65),"466173")
	game.box(frame,Vector3(0,0.08,0.60),Vector3(1.8,0.06,0.08),"ffba48")
	var light = OmniLight3D.new()
	frame.add_child(light)
	light.position = Vector3(0,2,0)
	light.light_color = Color("87ffdb")
	light.omni_range = 3.5
	light.light_energy = 0.65
	light.distance_fade_enabled = true
	light.distance_fade_begin = 9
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

func purchase(item,batches=1):
	if game.menu.shop!=1 or item not in [0,1] or batches not in game.SHOP_BATCHES: return
	if item==1 and (blueprint or batches!=1): return
	if not game.pay(game.store_cost(1,800 if item==0 else 5000,batches)): return
	if item==0: swift += batches
	else: blueprint = true
	complete()

func craftable(id):
	if id==0: return game.building.wood>=5
	if id not in [1,2] or not blueprint or not game.lodge.inside: return false
	return (id==1 or stones>0) and game.social.enough(RECIPES[id-1])

func craft(id):
	if not craftable(id): return
	if id==0:
		game.building.wood -= 5
		stock += 1
	else:
		game.social.spend(RECIPES[id-1])
		if id==1: stones += 1
		else:
			stones -= 1
			swift += 1
	complete()
	if id==0 and game.guide.learning():
		var tip = Loc.t("지하에서 Z로 설치하고 W로 오르세요")
		if game.guide.on_ladder(): tip = Loc.t("위쪽에서 Z 연장")
		game.menu.info.text = game.keys.text(Loc.t("사다리 제작 완료 · ")+tip)

func complete():
	game.sound.play("sale")
	game.SaveData.write(game)
	game.menu.refresh()
	game.menu.info.text = supplies()

func fast():
	return swift>0 and (use_swift or stones==0)

func duration():
	return 2.0 if fast() else CHARGE

func switch_stone():
	if swift<=0 or stones<=0: return
	use_swift = not use_swift
	game.SaveData.write(game)
	game.menu.refresh()

func supplies():
	return Loc.t("사다리 %d개    ·    귀환석 %d개") % [stock,stones]+Loc.t("   ·   강화 귀환석 %d개") % swift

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
		game.message(Loc.t("V 탐험 준비에서 목재 5개로 사다리 제작"))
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

# Only step onto a reachable, walkable surface with full body clearance.
func step_up(dt,jump):
	var p = game.player
	if game.lodge.inside or p.position.y>0.4 or not p.is_on_floor() or climbing>=0 or docked: return
	var forward = Vector3(p.velocity.x,0,p.velocity.z)*dt
	if forward.is_zero_approx() or not p.test_move(p.global_transform,forward): return
	var up = Vector3.UP*(1.45 if jump else 0.55)
	if p.test_move(p.global_transform,up): return
	var raised = p.global_transform.translated(up)
	forward += forward.normalized()*0.32
	if p.test_move(raised,forward): return
	var hit = KinematicCollision3D.new()
	if not p.test_move(raised.translated(forward),-up,hit): return
	var rise = up.y+hit.get_travel().y
	if rise<0.04 or hit.get_normal().y<cos(p.floor_max_angle): return
	p.position.y += rise
	p.velocity.y = 0

func charge(dt,held,moving):
	if not held:
		game.recall_latched = false
		game.recall = 0
		return false
	if game.recall_latched or game.player.position.y>=0 or game.lodge.inside:
		game.recall = 0
		return false
	if stones+swift<=0:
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
	if game.recall<duration(): return false
	if fast(): swift -= 1
	else: stones -= 1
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

func construction_cost():
	return game.social.price(4,PRICES[tier]) if tier<4 else 0

func can_build():
	if tier>=4 or game.cash<construction_cost() or not game.social.enough(PARTS[tier]): return false
	if tier==0: return game.building.wood>=5
	if tier==2: return game.town.stock[2]>=2
	return true

func build():
	if game.menu.shop!=4 or game.nearby()!=4 or not can_build(): return
	game.cash -= construction_cost()
	game.social.spend(PARTS[tier])
	if tier==0: game.building.wood -= 5
	if tier==2: game.town.stock[2] -= 2
	tier += 1
	game.sound.play("sale")
	game.SaveData.write(game)
	game.menu.refresh()
	game.menu.info.text = Loc.t("건설 완료   ·   %dm까지 지하에서 V로 정거장 설치") % LIMITS[tier]

func install_stop(i):
	if i<0 or i!=station() or stations.has(i) or not game.player.is_on_floor(): return
	if DEPTHS[i]>LIMITS[tier]: return
	stations[i] = game.player.position
	station_art(i)
	game.sound.play("sale")
	game.SaveData.write(game)
	game.menu.refresh()

func at_terminal():
	return not underground() and not game.lodge.inside and (game.nearby()==4 or game.lodge.expanded.has(4))

func ride(to):
	var from = station()
	if game.lodge.inside or (underground() and not stations.has(from)): return
	if not underground() and not at_terminal(): return
	if to==from or (to!=-1 and not stations.has(to)): return
	if trip!=null: return
	from_bag = false
	game.menu.dismiss()
	animate_trip(DEPTHS[from] if from>=0 else 0,DEPTHS[to] if to>=0 else 0,false)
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

func animate_trip(start,end,emergency):
	if game.tool.reduced or DisplayServer.get_name()=="headless": return
	trip = preload("res://lift_trip.gd").new()
	game.add_child(trip)
	trip.begin(self,start,end,emergency)

func fee():
	return maxi(50,ceili(game.cash*0.20))

# Cover a shortfall with at most one unreserved common find. Credit change.
func rescue_item():
	if game.cash>=fee(): return -1
	var cheapest = -1
	for kind in game.bag:
		if game.Catalog.TIERS[kind]!=0 or kind in game.Catalog.CHESTS or game.social.free_count(kind)<=0: continue
		if game.quality.lowest(kind,game.bag.count(kind))>0: continue
		if cheapest<0 or game.VALUES[kind]<game.VALUES[cheapest]: cheapest = kind
	return cheapest

func rescue():
	if not underground() or trip!=null: return
	var cost = fee()
	var kind = rescue_item()
	var receipt = game.hud.money(cost)
	if kind>=0:
		game.quality.take(game.bag,kind)
		game.cash += game.VALUES[kind]
		receipt += "  ·  "+game.LOOT[kind]+" −1"
	if game.cash<cost:
		debt += cost-game.cash
		receipt += Loc.t("   ·   미납 %s") % game.hud.money(debt)
	game.cash = maxi(0,game.cash-cost)
	from_bag = false
	confirming = false
	if game.menu.visible: game.menu.dismiss()
	animate_trip(roundi(0.5-game.player.position.y),0,true)
	game.home(false,false)
	game.message(Loc.t("구조 완료   ·   ")+receipt)

func request():
	if not underground(): return
	if confirming: rescue()
	else:
		confirming = true
		game.menu.refresh()

func open(tab=-1,bag=false):
	from_bag = bag
	confirming = false
	page = tab if tab>=0 else (1 if station()>=0 or at_terminal() else 0)
	game.menu.show_page(game.menu.TRAVEL)

func panel(m):
	prep.draw(self,m)

func hint():
	if climbing>=0:
		if game.player.position.y-ladders[climbing][0].y>=ladders[climbing][2]-0.1 and stock>0:
			return Loc.t("Z 사다리 연장   ·   Space 놓기")
		return Loc.t("W 오르기   ·   S 내리기   ·   Z 놓기")
	if near_ladder()>=0 and station()<0: return Loc.t("Z 사다리 타기")
	if not underground(): return ""
	var i = station()
	if i>=0: return Loc.t("V   %dm 승강기   ·   ") % DEPTHS[i]+(Loc.t("탑승") if stations.has(i) else (Loc.t("정거장 설치") if LIMITS[tier]>=DEPTHS[i] else Loc.t("승강기 증설 필요")))
	for id in stations:
		var d = game.player.to_local(stations[id])
		if absf(d.y)<3:
			var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(d.x,-d.z)/(PI/4)),8)]
			return Loc.t("%s   %dm 정거장   %.1fm") % [arrow,DEPTHS[id],d.length()]
	return ""
