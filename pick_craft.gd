extends RefCounted

const Loc = preload("res://locales.gd")
const NAMES = ["강철 곡괭이","합금 곡괭이","텅스텐 곡괭이","다이아몬드 코팅 곡괭이"]
const HEADS = ["강철","합금","텅스텐","다이아몬드 코팅"]
const METALS = [9,0,10]
const GRAMS = [400,300,160]
const ITEMS = [8,37,43]
const SUPPLEMENTS = [50,52,53]
const DISCOUNT = [350,950,2100]
const FEES = [750,1600,3000]
const INTERVAL = [1.0,0.92,0.84,0.72]
const REACH = [0.0,0.0,0.08,0.18]
const SUPPLY = ["합금 첨가제 포함","텅스텐 카바이드 팁 포함","공업용 다이아몬드 코팅 포함"]
var tier = 0
var deposited = 0

func title():
	return Loc.t(NAMES[tier])

func state():
	return {"tier":tier,"deposited":deposited}

func restore(data):
	tier = clampi(data.get("tier",0),0,3)
	deposited = 0 if tier==3 else clampi(data.get("deposited",0),0,GRAMS[tier])

func available(g):
	if tier==3: return 0
	var kind = ITEMS[tier]
	return g.bag.count(kind)-g.reserved(kind)

func portion(g):
	var lot = g.refinery.batch
	if tier==3 or lot.is_empty() or lot.stage!=3 or lot.kind!=METALS[tier]: return 0
	return mini(GRAMS[tier]-deposited,lot.metal)

func at_bench(g):
	return g.steel and g.lodge.inside and g.refinery.installed==4 and g.refinery.art.showpiece.stage<0

func deposit(g,expected,lot):
	var grams = portion(g)
	if tier!=expected or grams<=0 or not at_bench(g) or lot!=g.refinery.batch: return false
	deposited += grams
	# Split by useful metal. Keep the remaining impurity, recovery and sale
	# basis proportional, and invalidate any quote for the unsplit ingot.
	if grams==lot.metal:
		g.refinery.batch = {}
	else:
		var rest = lot.duplicate()
		var fraction = float(lot.metal-grams)/lot.metal
		for field in ["mass","initial","spent","base"]:
			rest[field] = roundi(lot[field]*fraction)
		rest.metal -= grams
		g.refinery.batch = rest
	return g.refinery.commit(g,"steel")

func fee(own):
	return FEES[tier]-(DISCOUNT[tier] if own else 0)

func supplied(g):
	return tier<3 and g.bag.count(SUPPLEMENTS[tier])>g.reserved(SUPPLEMENTS[tier])

func ready(g,own=false):
	return tier<3 and at_bench(g) and deposited==GRAMS[tier] and available(g)>=2 and g.cash>=fee(own) and (not own or supplied(g))

func craft(g,expected,own=false):
	if expected!=tier or not ready(g,own): return false
	for n in 2: g.quality.take(g.bag,ITEMS[tier])
	if own: g.quality.take(g.bag,SUPPLEMENTS[tier])
	g.cash -= fee(own)
	deposited = 0
	tier += 1
	if g.equipped==1: g.equip(1)
	return g.refinery.commit(g,"forged")
