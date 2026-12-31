extends RefCounted

const Cut = preload("res://gem_cut.gd")
const RESERVES = [90,110,130]
const BUYERS = ["세공 공방","개인 수집가","왕립 박물관"]

static func at_counter(g):
	return not g.lodge.inside and g.nearby()==0

static func demand(g,kind):
	# Cycle through all five demand levels before repeating.
	return posmod(hash([g.deposits.world_seed,kind,1549])+g.social.day,5)

static func today(g,gem):
	var lot = gem.get("auction",{})
	return lot if lot.get("day",-1)==g.social.day else {}

static func floor_price(base,rate):
	return ceili(base*rate/100.0)

# Each buyer has a private ceiling. Proxy bidding stops at the reserve
# for a single buyer or one increment above the runner-up, up to the winner's limit.
static func bids(base,reserve,limits):
	var results = []
	var leader = -1
	var high = 0
	var runner = 0
	var step = maxi(1,roundi(base*0.02))
	for i in limits.size():
		var limit = limits[i]
		if limit>=reserve:
			if limit>high:
				runner = high
				high = limit
				leader = i
			else:
				runner = maxi(runner,limit)
		var amount = mini(high,maxi(reserve,runner+step)) if leader>=0 else 0
		results.append({"leader":leader,"amount":amount,"limit":limit if limit>=reserve else 0})
	return results

static func list_gem(g,id,rate):
	var c = g.quality.certificates.get(id,{})
	if not at_counter(g) or rate not in RESERVES or not c.has("gem") or c.gem.sold: return false
	var gem = c.gem
	if not today(g,gem).is_empty(): return false
	var base = Cut.price(g,c,gem)
	var reserve = floor_price(base,rate)
	var level = demand(g,c.kind)
	var tastes = [
		mini(18,int(gem.grams/23))+int(gem.precision/12),
		(12 if gem.style==0 else 6)+int(gem.precision/8),
		c.grade*4+int(gem.alignment/10)]
	var limits = []
	for i in BUYERS.size():
		var offset = posmod(hash([g.deposits.world_seed,g.social.day,id,i]),30)
		limits.append(roundi(base*(68+level*10+tastes[i]+offset)/100.0))
	var rounds = bids(base,reserve,limits)
	gem.auction = {"day":g.social.day,"base":base,"reserve":reserve,"rate":rate,
		"rounds":rounds,"closed":rounds.back().leader<0}
	g.SaveData.write(g)
	return true

static func resolve(g,id,accept):
	var c = g.quality.certificates.get(id,{})
	if not at_counter(g) or not c.has("gem") or c.gem.sold: return false
	var lot = today(g,c.gem)
	if lot.is_empty() or lot.closed: return false
	lot.closed = true
	if accept:
		lot.won = true
		var amount = lot.rounds.back().amount
		lot.deduction = mini(amount,g.travel.debt)
		Cut.settle(g,c,amount)
	else:
		g.SaveData.write(g)
	return true
