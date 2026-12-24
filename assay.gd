extends RefCounted

# Lots are pooled by mine, material and grade, just like the inventory.
# Percentages and prices are game balance parameters, not lab measurements.
const FEED = {0:0.19,2:0.53,4:0.38,5:0.44,8:0.61,9:0.32,10:0.08,11:0.27,13:0.24,33:0.34,34:0.48,35:0.22,37:0.19,38:0.29,41:0.26,43:0.65,44:0.31,46:0.38,50:0.17,51:0.26,52:0.32,53:0.51}
const STEPS = 4
var last = {}
var count_sold = 0

func state():
	return {"last":last,"count_sold":count_sold}

func restore(data):
	last = data.get("last",{})
	count_sold = data.get("count_sold",0)

func available(g):
	var kinds = []
	for kind in FEED:
		if g.bag.count(kind)>g.reserved(kind): kinds.append(kind)
	return kinds

static func sample(world,kind,grade):
	var seed_value = hash([world,kind,grade,0x360])
	var grams = 520+posmod(seed_value,680)+grade*85
	var fraction = FEED[kind]*(0.78+posmod(seed_value>>10,45)*0.01)+grade*0.067
	return Vector2i(grams,roundi(grams*minf(0.92,fraction)))

# Use the same highest-first order as the shop. No changes until settlement.
func quote(g,kind,step):
	if not FEED.has(kind) or step<0 or step>STEPS: return {}
	var count = g.bag.count(kind)-g.reserved(kind)
	if count<=0: return {}
	var grades = g.quality.bag.get(kind,[])
	var mass = 0
	var valuable = 0
	var base = g.quality.sell_amount(kind,count)
	for i in count:
		var grade = grades[-1-i] if i<grades.size() else 0
		var portion = sample(g.deposits.world_seed,kind,grade)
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
	for i in offer.count: g.quality.take(g.bag,offer.kind,true)
	g.travel.debt -= offer.debt
	g.cash += offer.cash
	g.guide.sold = true
	last = offer.duplicate()
	count_sold += offer.count
	g.sound.play("sale")
	g.SaveData.write(g)
	return true
