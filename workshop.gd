extends Node3D

const FREIGHT = [1800,3600,7200]
const CAPACITY = [0,16,40,80]
const ROBOT = 2400
const BASE = [300,650,1300,2600]
const SKILLS = ["가벼운 손잡이  ·  체력 −2","균형추  ·  체력 −1","냉각 모터  ·  간격 −15%","태양 집광판  ·  반경 +0.25m"]
const MODS = ["","고속 기어  ·  간격 −12%","확장 날  ·  반경 +0.20m"]
var game
var freight = 0
var automatic = true
var cargo = []
var robot = false
var upgrades = [0,0,0,0]
var selected = [0,0,0,0]
var centers = []
var veins = {}
var art = preload("res://workshop_art.gd").new()

func state():
	return {"freight":freight,"automatic":automatic,"cargo":cargo,"robot":robot,
		"upgrades":upgrades,"selected":selected,"centers":centers}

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
		light.light_energy = 0.85
	for cell in veins:
		var ore = game.deposits.visible_ores.get(cell)
		if ore:
			ore.position = Vector3(cell)+Vector3.BACK*0.57
			ore.position.y += 0.16*sin(cell.x*11.0)
			ore.material_override.emission = Color(game.Catalog.COLORS[veins[cell]])*0.85
	add_child(art)
	art.build(self)

func scan():
	if not robot or game.lodge.inside:
		game.message("공방 [U]에서 탐사 로봇을 구입하고 밖에서 사용하세요")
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
		game.message("탐사 완료   ·   남은 희귀 광맥이 없어요")
		return
	h.radar = "광맥"
	h.scan_left = 15
	game.sound.play("signal2")
	game.message("루미   ·   희귀 광맥 발견!   %.1fm   /   C로 안내 종료" % sqrt(best))

func delay_factor():
	var i = game.equipped
	return (1.0-0.04*maxi(0,game.forge.ranks[i]-1))*(0.85 if i==2 and upgrades[i] else 1.0)*(0.88 if selected[i]==1 else 1.0)

func radius_bonus():
	var i = game.equipped
	return 0.05*maxi(0,game.forge.ranks[i]-1)+(0.25 if i==3 and upgrades[i] else 0.0)+(0.2 if selected[i]==2 else 0.0)

func stamina_cost():
	var i = game.equipped
	return game.COSTS[i]-([2,1,0,0][i] if upgrades[i] else 0)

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
	finish("운송기 설치 완료   ·   지하에서 가방이 차면 자동 발송" if id==0 else "루미 준비 완료   ·   C로 광맥 찾기")

func improve(branch):
	var i = game.equipped
	if branch in [1,2] and upgrades[i]:
		if not (upgrades[i] & (1<<branch)):
			if not surface() or not game.pay(BASE[i]*2): return
		selected[i] = branch
	else: return
	upgrades[i] |= 1<<branch
	game.equip(i)
	finish(game.TOOLS[i]+"   ·   "+(SKILLS[i] if branch==0 else MODS[branch]))

func send(preview=false):
	if freight==0 or surface() or cargo.size()>=CAPACITY[freight]: return 0
	var kept = []
	var counts = {}
	var shipment = []
	for kind in game.bag:
		var protected_item = kind==game.Catalog.SEALED or kind in game.Catalog.CHESTS or game.Catalog.TIERS[kind]==3
		if protected_item or cargo.size()+shipment.size()>=CAPACITY[freight] or counts.get(kind,0)<game.reserve_limit(kind):
			kept.append(kind)
			counts[kind] = counts.get(kind,0)+1
		else: shipment.append(kind)
	var sent = shipment.size()
	if preview: return sent
	if sent>0:
		cargo.append_array(shipment)
		game.bag = kept
		finish("지상으로 %d개 발송   ·   창고 %d / %d" % [sent,cargo.size(),CAPACITY[freight]])
	return sent

func quote():
	var amount = 0
	for kind in cargo: amount += game.VALUES[kind]
	return amount+floori(amount/10.0) if game.lodge.expanded.has(0) else amount

func sell():
	if game.nearby()!=0 or cargo.is_empty(): return
	var amount = quote()
	cargo.clear()
	game.cash += amount
	game.guide.sold = true
	finish("창고 판매 완료   +%d원" % amount)

func withdraw():
	if not surface(): return
	var count = mini(game.capacity-game.bag.size(),cargo.size())
	if count<=0: return
	for n in count: game.bag.append(cargo.pop_front())
	finish("가방으로 %d개 옮겼어요" % count)

func toggle():
	automatic = not automatic
	game.SaveData.write(game)
