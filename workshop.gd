extends Node3D

const Loc = preload("res://locales.gd")

const FREIGHT = [1800,3600,7200]
const CAPACITY = [0,16,40,80]
const ROBOT = 2400
const BASE = [300,650,1300,2600]
const _SKILLS = ["가벼운 손잡이  ·  체력 −2","균형추  ·  체력 −1","냉각 모터  ·  간격 −15%","태양 집광판  ·  반경 +0.25m"]
static var SKILLS:
	get: return Loc.group("workshop.SKILLS", _SKILLS)

const _MODS = ["","고속 기어  ·  간격 −12%","확장 날  ·  반경 +0.20m"]
static var MODS:
	get: return Loc.group("workshop.MODS", _MODS)

var game
var freight = 0
var automatic = true
var cargo = []
var robot = false
var upgrades = [0,0,0,0]
var selected = [0,0,0,0]
var centers = []
var veins = {}
const _SEAMS = ["별빛 사파이어","용의 눈","극광석"]
static var SEAMS:
	get: return Loc.group("workshop.SEAMS", _SEAMS)

const TINT = ["82d6ff","ffb08a","cbabff"]
var found = {}
var banner = -1
var banner_left = 0.0
var sight_delay = 0.0
var art = preload("res://workshop_art.gd").new()

func state():
	return {"freight":freight,"automatic":automatic,"cargo":cargo,"robot":robot,
		"upgrades":upgrades,"selected":selected,"centers":centers,"found":found}

func restore(data):
	for k in state():
		if data.has(k): set(k,data[k])

# Create pockets before restoring loose bodies so their source cells exist.
# Persist even an empty result when an old world has no intact sites left.
func generate(first_time):
	var d = game.deposits
	if first_time:
		var rng = RandomNumberGenerator.new()
		rng.seed = d.world_seed ^ 0xC410
		for i in 3:
			if not game.layout.data.is_empty():
				var choices = game.layout.candidates(game.layout.POCKETS[i],1)
				centers.append([choices[rng.randi_range(0,choices.size()-1)],i])
				continue
			var side = [-1,1][rng.randi_range(0,1)]
			for offset in [0,5,-5,10,-10]:
				var p = Vector3i(4*side,-[92,158,248][i]+offset,-2)
				if clear_site(p):
					centers.append([p,i])
					break
	for entry in centers:
		var p = entry[0]
		for x in range(-1,2):
			for z in range(-1,2):
				for y in range(-1,2):
					var cell = p+Vector3i(x,y,z)
					game.terrain.holes[cell] = true
					d.ores.erase(cell)
		for j in 5:
			var cell = p+Vector3i(j%3-1,[0,-1,0,1,1][j],-2)
			var kind = [[10,11,13,11,10],[23,24,25,24,23],[34,35,35,35,34]][entry[1]][j]
			d.ores[cell] = kind
			veins[cell] = kind

func clear_site(p):
	for x in range(-2,3):
		for z in range(-2,3):
			for y in range(-2,3):
				var cell = p+Vector3i(x,y,z)
				if game.terrain.holes.has(cell) or game.lodge.buried.has(cell) or game.deposits.collected.has(cell): return false
	return true

func setup():
	for entry in centers:
		var light = OmniLight3D.new()
		add_child(light)
		light.position = Vector3(entry[0])
		light.light_color = Color(["70bfff","ff9075","ac7eff"][entry[1]])
		light.omni_range = 3.3
		light.light_energy = 0.50
	for cell in veins:
		var ore = game.deposits.visible_ores.get(cell)
		if ore:
			ore.position = Vector3(cell)+Vector3.BACK*0.73
			ore.position.y += 0.16*sin(cell.x*11.0)
			if ore.material_override is StandardMaterial3D: ore.material_override.emission = Color(game.Catalog.COLORS[veins[cell]])*0.38
	add_child(art)
	art.build(self)

func announce(entry):
	var index = entry[1]
	found[index] = true
	banner = index
	banner_left = 2.6
	game.sound.play("vein")
	if game.tool.reduced or DisplayServer.get_name()=="headless": return
	for cell in veins:
		var ore = game.deposits.visible_ores.get(cell)
		if ore and cell.distance_squared_to(entry[0])<=6:
			game.deposits.sparkle(ore.position+Vector3.BACK*0.2)

func observe(dt,removed=[]):
	banner_left = maxf(0,banner_left-dt)
	if found.size()>=centers.size(): return
	sight_delay -= dt
	if removed.is_empty() and sight_delay>0: return
	sight_delay = 0.12
	var eye = game.camera.global_position
	for entry in centers:
		if found.has(entry[1]): continue
		if removed.is_empty() and eye.distance_squared_to(Vector3(entry[0]))>49: continue
		for cell in veins:
			if cell.distance_squared_to(entry[0])>6: continue
			if removed.has(cell):
				announce(entry)
				return
			var ore = game.deposits.visible_ores.get(cell)
			if not ore or eye.distance_squared_to(ore.position)>25: continue
			if not game.camera.is_position_in_frustum(ore.position): continue
			var ray = PhysicsRayQueryParameters3D.create(eye,ore.position,1,[game.player.get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				announce(entry)
				return

func scan():
	if not robot or game.lodge.inside:
		game.message(Loc.t("공방 [U]에서 탐사 로봇을 구입하고 밖에서 사용하세요"))
		return
	var h = game.lodge
	if h.radar=="광맥" and h.scan_left>0:
		h.scan_left = 0
		h.radar = ""
		return
	var best = INF
	for cell in veins:
		if game.deposits.collected.has(cell): continue
		var pos = game.deposits.location(cell)
		var dist = game.player.position.distance_squared_to(pos)
		if dist<best:
			h.marker_cell = cell
			h.marker = pos
			best = dist
	if best==INF:
		game.message(Loc.t("탐사 완료   ·   남은 희귀 광맥이 없어요"))
		return
	h.radar = "광맥"
	h.scan_left = 15
	game.sound.play("signal2")
	game.message(Loc.t("루미   ·   희귀 광맥 발견!   %.1fm   /   C로 안내 종료") % sqrt(best))

static func rank_interval(i,rank):
	# The electric drill already has a 15% cooling bonus at +1.
	if i==2 and rank>0: return 0.85-0.07*(rank-1)
	return 1.0-0.08*rank

func delay_factor(i=game.equipped,rank=game.forge.ranks[i]):
	var pick = game.forge.pick
	var interval = pick.INTERVAL[pick.tier] if i==1 else 1.0
	return game.forge.service.factor(i)*interval*(0.94 if i==2 and game.engraving.tiers[i]>0 else 1.0)*rank_interval(i,rank)*(0.88 if selected[i]==1 else 1.0)

func radius_bonus(i=game.equipped,rank=game.forge.ranks[i]):
	var pick = game.forge.pick
	var reach = pick.REACH[pick.tier] if i==1 else 0.0
	return reach+(0.15 if i==1 and game.engraving.tiers[i]>0 else 0.0)+0.05*maxi(0,rank-1)+(0.25 if i==3 and (upgrades[i] or rank>0) else 0.0)+(0.2 if selected[i]==2 else 0.0)

func stamina_cost(i=game.equipped,rank=game.forge.ranks[i]):
	var base = game.COSTS[i]-([2,1,0,0][i] if upgrades[i] or rank>0 else 0)
	return maxi(1,base-int(i==0 and game.engraving.tiers[i]>0))

func at_crane():
	return freight>0 and game.player.position.distance_to(art.crane.position)<2.15 and game.nearby()<0

func surface():
	return game.lodge.inside or game.player.position.y>=0

func finish(text):
	game.sound.play("sale")
	game.message(text)
	game.SaveData.write(game)

func buy(id):
	if not surface(): return
	if id==0:
		if freight>=FREIGHT.size() or not game.pay(FREIGHT[freight]): return
		freight += 1
	elif id==1:
		if robot or not game.pay(ROBOT): return
		robot = true
	else: return
	art.update_facilities()
	finish(Loc.t("운송기 설치 완료   ·   지하에서 가방이 차면 자동 발송") if id==0 else Loc.t("루미 준비 완료   ·   C로 광맥 찾기"))

func improve(branch):
	var i = game.equipped
	if branch in [1,2] and upgrades[i]:
		if not (upgrades[i] & (1<<branch)):
			if not surface() or not game.pay(BASE[i]*2): return
		selected[i] = branch
	else: return
	upgrades[i] |= 1<<branch
	game.equip(i)
	finish(game.engraving.title(i)+"   ·   "+(SKILLS[i] if branch==0 else MODS[branch]))

func send(preview=false):
	if freight==0 or surface() or cargo.size()>=CAPACITY[freight]: return 0
	var kept = []
	var counts = {}
	var shipment = []
	for kind in game.bag:
		var protected_item = protected(kind)
		if protected_item or cargo.size()+shipment.size()>=CAPACITY[freight] or counts.get(kind,0)<game.reserve_limit(kind):
			kept.append(kind)
			counts[kind] = counts.get(kind,0)+1
		else: shipment.append(kind)
	var sent = shipment.size()
	if preview: return sent
	if sent>0:
		while game.quality.cargo.size()<cargo.size(): game.quality.cargo.append(0)
		for kind in shipment:
			var q = game.quality.bag.get(kind,[0]).back()
			game.quality.cargo.append(game.quality.pop_grade(kind,q))
		cargo.append_array(shipment)
		game.bag = kept
		finish(Loc.t("지상으로 %d개 발송   ·   창고 %d / %d") % [sent,cargo.size(),CAPACITY[freight]])
	return sent

# Surface transfers use the same reserve and protection rules as freight.
func transferable(kind,to_bag):
	if not surface() or freight==0: return 0
	if to_bag: return maxi(0,mini(cargo.count(kind),game.capacity-game.bag.size()))
	if protected(kind): return 0
	return maxi(0,mini(game.bag.count(kind)-game.reserved(kind),CAPACITY[freight]-cargo.size()))

func protected(kind):
	return kind==game.Catalog.SEALED or kind in game.Catalog.CHESTS or game.Catalog.TIERS[kind]==3

func transfer(kind,to_bag,all_available):
	var count = transferable(kind,to_bag)
	if not all_available: count = mini(count,1)
	if count<=0: return 0
	if to_bag:
		for i in count:
			game.bag.append(game.quality.receive(cargo,cargo.find(kind)))
	else:
		while game.quality.cargo.size()<cargo.size(): game.quality.cargo.append(0)
		for i in count:
			game.quality.cargo.append(game.quality.take(game.bag,kind,true))
			cargo.append(kind)
	finish((Loc.t("가방으로 %d개 옮겼어요") if to_bag else Loc.t("창고로 %d개 옮겼어요")) % count)
	return count

func quote():
	return game.social.sale(game.quality.cargo_value(cargo,-1,game.held))

func sell():
	if game.nearby()!=0 or cargo.is_empty(): return
	var amount = quote()
	if amount<=0: return
	for i in range(cargo.size()-1,-1,-1):
		if game.held.has(cargo[i]): continue
		cargo.remove_at(i)
		if i<game.quality.cargo.size(): game.quality.cargo.remove_at(i)
	game.cash += amount
	game.guide.sold = true
	finish(Loc.t("창고 판매 완료   +%d원") % amount)

func withdraw():
	if not surface(): return
	var count = mini(game.capacity-game.bag.size(),cargo.size())
	if count<=0: return
	for n in count: game.bag.append(game.quality.receive(cargo,0))
	finish(Loc.t("가방으로 %d개 옮겼어요") % count)

func toggle():
	automatic = not automatic
	game.SaveData.write(game)
