extends RefCounted

const COST = [150,400,850,1600]
const METALS = [0,9,10]
const MOD_COST = [650,1200]
var modified = [false,false]
var installed = 0
var batch = {}
var last = {}
var art = preload("res://refinery_art.gd").new()

func state():
	return {"modified":modified,"installed":installed,"batch":batch,"last":last}

func restore(data):
	modified = data.get("modified",[false,false])
	installed = data.get("installed",0)
	batch = data.get("batch",{})
	last = data.get("last",{})

func commit(g,sound="sale"):
	art.update(g)
	g.sound.play(sound)
	g.SaveData.write(g)
	return true

func install(g):
	if not g.lodge.inside or installed>=COST.size() or g.cash<COST[installed]: return false
	# The player can open the house menu while standing in an empty bay.
	var bay = art.units[installed].global_position
	var delta = g.player.global_position-bay
	if absf(delta.x)<1.0 and absf(delta.z)<0.88:
		g.player.global_position.z = bay.z-1.12
		g.player.velocity = Vector3.ZERO
	g.cash -= COST[installed]
	installed += 1
	return commit(g,"steel")

func upgrade(g,index):
	if index not in [0,1] or modified[index] or installed<index+2: return false
	if not g.lodge.inside or g.cash<MOD_COST[index] or art.showpiece.stage>=0: return false
	g.cash -= MOD_COST[index]
	modified[index] = true
	return commit(g,"steel")

func raw_value(g,lot):
	return g.social.sale(g.quality.market(lot.kind,lot.base))

func margin(g,lot):
	return price(g,lot).gross-lot.spent-raw_value(g,lot)

func weigh(g,kind):
	if installed==0 or not batch.is_empty(): return {}
	var raw = g.assay.quote(g,kind,0)
	if raw.is_empty(): return {}
	return {"kind":kind,"count":raw.count,"mass":raw.mass,"metal":raw.valuable,
		"raw_mass":raw.mass,"initial":raw.valuable,"base":g.quality.sell_amount(kind,raw.count,false),"stage":0,"spent":0}

# The scale is a preview. Only crushing transfers the lot out of the bag.
func process_quote(lot,precision=false):
	if lot.is_empty(): return {}
	var stage = lot.stage
	if stage>=3 or (stage==2 and lot.kind not in METALS) or (precision and stage!=1): return {}
	var result = lot.duplicate()
	var gangue = lot.mass-lot.metal
	var yield_factor = [0.996,0.91 if precision else 0.976,0.975][stage]
	var residue = [0.82,0.014 if precision else 0.075,0.023][stage]
	if stage==0 and modified[0]: residue = 0.70
	if stage==1 and modified[1]: yield_factor = 1.0-(1.0-yield_factor)*0.5
	result.metal = maxi(1,roundi(lot.metal*yield_factor))
	result.mass = result.metal+ceili(gangue*residue)
	result.spent += lot.count*[1,5 if precision else 2,6][stage]
	result.stage += 1
	return result

func process(g,lot,precision=false):
	if not g.lodge.inside or lot.is_empty() or installed<lot.stage+2: return false
	if lot.stage==0:
		if weigh(g,lot.kind)!=lot: return false
	elif batch!=lot: return false
	var result = process_quote(lot,precision)
	if result.is_empty(): return false
	var cost = result.spent-lot.spent
	if g.cash<cost: return false
	if lot.stage==0:
		for i in lot.count: g.quality.take(g.bag,lot.kind,true)
	g.cash -= cost
	batch = result
	return commit(g,["rock","water","forged"][lot.stage])

func price(g,lot):
	if lot.is_empty(): return {}
	var purity = float(lot.metal)/lot.mass
	var recovery = float(lot.metal)/lot.initial
	var day = g.social.day
	var market = g.office.rate(g.deposits.world_seed,day,lot.kind)
	var factor = [1.0,1.08,1.27,1.66][lot.stage]
	var bonus = 0.0
	if lot.stage>=2:
		bonus = purity*0.18
		if purity>=0.995: bonus += 0.32
		elif purity>=0.90: bonus += 0.16
	if lot.stage<2 and not g.office.level: market = 100
	var gross = g.social.sale(roundi(lot.base*recovery*(factor+bonus)*market/100.0))
	var debt = mini(g.travel.debt,gross)
	return {"kind":lot.kind,"stage":lot.stage,"day":day,"mass":lot.mass,"purity":purity,
		"market":market,"gross":gross,"debt":debt,"cash":gross-debt,"spent":lot.spent}

func sell(g,offer):
	if not g.workshop.surface() or batch.is_empty() or price(g,batch)!=offer: return false
	g.cash += offer.cash
	g.travel.debt -= offer.debt
	g.guide.sold = true
	last = offer.duplicate()
	batch = {}
	return commit(g)
