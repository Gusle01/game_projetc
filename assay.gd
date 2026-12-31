extends RefCounted

# Legacy inventory lots without a cell retain their original sample.
# Percentages and prices are game balance parameters, not lab measurements.
const FEED = {0:0.19,2:0.53,4:0.38,5:0.44,8:0.61,9:0.32,10:0.08,11:0.27,13:0.24,33:0.34,34:0.48,35:0.22,37:0.19,38:0.29,41:0.26,43:0.65,44:0.31,46:0.38,50:0.17,51:0.26,52:0.32,53:0.51}
const STEPS = 4
var last = {}
var count_sold = 0
var hand_sales = 0

func skill():
	return mini(5,int(hand_sales/3))

func state():
	return {"last":last,"count_sold":count_sold,"hand_sales":hand_sales}

func restore(data):
	last = data.get("last",{})
	count_sold = data.get("count_sold",0)
	hand_sales = maxi(0,data.get("hand_sales",0))

func available(g):
	var kinds = []
	for kind in FEED:
		if g.bag.count(kind)>g.reserved(kind): kinds.append(kind)
	return kinds

# Existing inventory, warehouse and freight transfers carry a single integer.
# The low 300 values preserve old appraisal tags (premium * 3 + cut).
const STRIDE = 300

static func serial(cell):
	if not cell is Vector3i: return 0
	return 1+(-cell.y*13+cell.z+6)*13+cell.x+6

static func source(tag):
	var id = int(tag/STRIDE)-1
	if id<0: return null
	return Vector3i(id%13-6,-int(id/169),int(id/13)%13-6)

static func sample(world,kind,grade,cell=null):
	var seed_value = hash([world,kind,grade,0x360,cell]) if cell is Vector3i else hash([world,kind,grade,0x360])
	var grams = 520+posmod(seed_value,680)+grade*85
	var fraction = FEED[kind]*(0.78+posmod(seed_value>>10,45)*0.01)+grade*0.067
	return Vector2i(grams,roundi(grams*minf(0.92,fraction)))

# A completed examination certifies the original sample once.
static func premium(lot,cut):
	var weight = clampf((lot.x-520)/1020.0,0,1)
	return 9+roundi(10*weight+14.0*lot.y/lot.x)+[0,-7,9][cut]

# Use the same highest-first order as the shop. No changes until settlement.
func quote(g,kind,step):
	if not FEED.has(kind) or step<0 or step>STEPS: return {}
	var count = g.bag.count(kind)-g.reserved(kind)
	if count<=0: return {}
	var grades = g.quality.bag.get(kind,[])
	var mass = 0
	var valuable = 0
	var base = g.quality.sell_amount(kind,count)
	var offset = 0
	var previous = -1
	for i in count:
		var grade = grades[-1-i] if i<grades.size() else 0
		offset = offset+1 if grade==previous else 0
		previous = grade
		var tag = g.quality.tag_at(kind,grade,g.quality.specimens,offset)
		var portion = sample(g.deposits.world_seed,kind,grade,source(tag))
		mass += portion.x
		valuable += portion.y
	var t = float(step)/STEPS
	var recovered = roundi(valuable*(1.0-0.018*t-0.145*t*t*t))
	var waste = roundi((mass-valuable)*pow(1.0-0.89*t,2))
	var output = recovered+waste
	var purity = float(recovered)/output
	var raw = float(valuable)/mass
	var recovery = float(recovered)/valuable
	var fee = ceili(mass*(0.002*t+0.006*t*t))
	var premium = 0.48*(purity-raw)
	if raw<0.80 and purity>=0.80: premium += 0.09
	var gross = g.social.sale(roundi(base*recovery*(1.0+premium)))
	var net = maxi(0,gross-fee)
	var debt = mini(net,g.travel.debt)
	return {"kind":kind,"count":count,"step":step,"mass":mass,"output":output,
		"valuable":valuable,"recovered":recovered,"purity":purity,"raw":raw,"recovery":recovery,
		"gross":gross,"fee":fee,"net":net,"debt":debt,"cash":net-debt}

func settle(g,offer):
	if offer.is_empty() or quote(g,offer.kind,offer.step)!=offer: return false
	return complete_sale(g,offer)

func complete_sale(g,offer):
	for i in offer.count: g.quality.take(g.bag,offer.kind,true)
	g.travel.debt -= offer.debt
	g.cash += offer.cash
	g.guide.sold = true
	last = offer.duplicate()
	count_sold += offer.count
	if offer.has("mask"): hand_sales += 1
	g.sound.play("sale")
	g.SaveData.write(g)
	return true

# The bench handles the highest eligible grade, one stone at a time.
# Washing removes gangue. The four fractions conserve both remaining
# constituents exactly, including small specimens and rounding residues.
func split(g,kind,sifted=false):
	if not FEED.has(kind) or g.bag.count(kind)<=g.reserved(kind): return {}
	var grades = g.quality.bag.get(kind,[])
	var grade = 0 if grades.is_empty() else grades.back()
	var raw = sample(g.deposits.world_seed,kind,grade,source(g.quality.tag_at(kind,grade)))
	var mud = roundi((raw.x-raw.y)*0.24)
	var tail = raw.x-raw.y-mud
	var parts = []
	var metal_left = raw.y
	var waste_left = tail
	for i in 4:
		var metal = roundi(raw.y*[0.45,0.34,0.17,0.04][i]) if i<3 else metal_left
		var waste = roundi(tail*[0.035,0.105,0.29,0.57][i]) if i<3 else waste_left
		parts.append(Vector2i(metal+waste,metal))
		metal_left -= metal
		waste_left -= waste
	# Keep the same seams after reopening. Never perturb the mine's RNG.
	var rng = RandomNumberGenerator.new()
	rng.seed = hash([g.deposits.world_seed,kind,grade,0x157])
	for i in range(3,0,-1):
		var j = rng.randi_range(0,i)
		var swap = parts[j]
		parts[j] = parts[i]
		parts[i] = swap
	var gravel = 0
	if sifted:
		for i in parts.size():
			var stone = parts[i]
			var removed = roundi((stone.x-stone.y)*(0.28+0.04*skill()))
			parts[i].x -= removed
			gravel += removed
	return {"grade":grade,"raw":raw,"mud":mud,"parts":parts,"gravel":gravel,
		"tag":g.quality.tag_at(kind,grade),"sifted":sifted}

func bench_quote(g,kind,mask,sifted=false):
	if mask<=0 or mask>15: return {}
	var lot = split(g,kind,sifted)
	if lot.is_empty(): return {}
	var kept = Vector2i.ZERO
	for i in 4:
		if mask & (1<<i): kept += lot.parts[i]
	# Skilled trimming recovers mineral from the rejected matrix. It
	# cannot increase the starting mineral mass or create a fifth piece.
	var reclaimed = floori((lot.raw.y-kept.y)*skill()*0.03)
	kept += Vector2i(reclaimed,reclaimed)
	var purity = float(kept.y)/kept.x
	var recovery = float(kept.y)/lot.raw.y
	var raw = float(lot.raw.y)/lot.raw.x
	var base = g.quality.market(kind,g.quality.assessed(kind,lot.grade,lot.tag))
	var weight = clampf(1.0+(lot.raw.x-860-85*lot.grade)*0.00028,0.90,1.10)
	var premium = 0.08+0.22*purity+0.50*(purity-raw)
	if purity>=0.8: premium += 0.09
	# Pay for screening independently of the purity threshold.
	if sifted: premium += 0.05+0.02*skill()
	var gross = g.social.sale(roundi(base*weight*recovery*(1.0+premium)))
	var debt = mini(gross,g.travel.debt)
	return {"kind":kind,"count":1,"grade":lot.grade,"mask":mask,"mass":lot.raw.x,
		"valuable":lot.raw.y,"recovered":kept.y,"output":kept.x,"purity":purity,"raw":raw,
		"recovery":recovery,"fee":0,"gross":gross,"net":gross,"debt":debt,"cash":gross-debt,
		"sifted":sifted,"gravel":lot.gravel,"tag":lot.tag,"serial":count_sold,"unworked":g.social.sale(base),"reclaimed":reclaimed,"skill":skill()}

func sell_sample(g,offer):
	if offer.is_empty() or bench_quote(g,offer.kind,offer.mask,offer.get("sifted",false))!=offer: return false
	return complete_sale(g,offer)
