extends RefCounted

const Loc = preload("res://locales.gd")
const Catalog = preload("res://catalog.gd")
const COST = [0,180,280,480,900]
const EFFECT = ["기본", "마모 −50%", "타격 간격 −12%", "현무암 채굴", "흑요석 채굴"]
const MAX_WEAR = 200
# Two wear units equal one percentage point. Owned parts use one bit per material.
var wear = [0,0,0,0]
var parts = [0,0,0,0]
var unlocked = [1,1,1,1]

func state():
	return {"wear":wear,"parts":parts,"unlocked":unlocked}

func restore(data):
	for i in 4:
		wear[i] = clampi(data.get("wear",[0,0,0,0])[i],0,MAX_WEAR)
		unlocked[i] = (int(data.get("unlocked",[1,1,1,1])[i]) & 31 | 1) if i else 1
		var id = clampi(data.get("parts",[0,0,0,0])[i],0,4)
		parts[i] = id if owns(i,id) else 0

func owns(i,id):
	return (unlocked[i] & (1<<id))!=0

func strike(g,level):
	var i = g.equipped
	var before = wear[i]
	wear[i] = mini(MAX_WEAR,before+maxi(1,level)*(1 if parts[i]==1 else 2))
	g.tool.set_wear(wear[i]/float(MAX_WEAR))
	if before<160 and wear[i]>=160: g.message(Loc.t("내구도 20% 이하 · 지상 공방에서 수리하세요."))

func factor(i):
	return (0.88 if parts[i]==2 else 1.0)*(1.0+0.35*maxf(0.0,(wear[i]-160)/40.0))

func durability(i):
	# Round up only after subtracting wear in whole units.
	return ceili((MAX_WEAR-wear[i])*100.0/MAX_WEAR)

func price(i):
	return ceili(wear[i]*[40,90,150,200][i]/float(MAX_WEAR))

func repair(g,i):
	if i<0 or i>=wear.size(): return false
	var fee = price(i)
	if not g.forge.owned(i) or not g.workshop.surface() or fee<=0 or g.cash<fee: return false
	g.cash -= fee
	wear[i] = 0
	if i==g.equipped: g.tool.set_wear(0)
	return g.refinery.commit(g,"steel")

func can_fit(g,i,id):
	if i<1 or i>3 or id<0 or id>4 or not g.forge.owned(i) or parts[i]==id: return false
	if not g.workshop.surface(): return false
	if owns(i,id): return true
	var k = Catalog.NICKEL+id-1
	return g.lodge.inside and g.cash>=COST[id] and g.bag.count(k)-g.reserved(k)>=2

func fit(g,i,id):
	if not can_fit(g,i,id): return false
	if not owns(i,id):
		for n in 2: g.quality.take(g.bag,Catalog.NICKEL+id-1)
		g.cash -= COST[id]
		unlocked[i] |= 1<<id
		wear[i] = 0
	parts[i] = id
	if g.equipped==i: g.equip(i)
	return g.refinery.commit(g,"steel")
