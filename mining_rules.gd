extends RefCounted

const Loc = preload("res://locales.gd")
enum { SOFT, STONE, HARD, EXTREME }

# Slot IDs and forge ranks are persisted. A forged pick can keep pace with
# powered equipment, while the quest drill never gates the main route.
static func power(slot,rank,head=0,part=0):
	if slot>0 and part==4: return EXTREME
	if part==3: head = maxi(head,1)
	match slot:
		1: return EXTREME if rank>=5 or head>=2 else (HARD if rank>=2 or head>=1 else STONE)
		2: return EXTREME if rank>=2 else HARD
		3: return EXTREME
	return SOFT

static func equipped(g):
	return power(g.equipped,g.forge.ranks[g.equipped],g.forge.pick.tier,g.forge.service.parts[g.equipped])

static func ore_level(kind):
	match kind:
		43,44,45,46: return EXTREME
		13,25,34,35,36,37,38,41,42,52,53: return HARD
	return STONE

static func required(t,cell):
	var depth = -cell.y
	# Loose finds in the starter soil fund the first pick, including quartz.
	var kind = t.ores.get(cell,-1)
	if depth<=5 and kind in [-1,0,1,2,3]: return SOFT
	var mineral = ore_level(kind)
	if mineral>STONE: return mineral
	if kind<0 and t.bed(cell.y)!=t.ROCK: return SOFT
	if (depth>=251 and depth<=300) or depth>=370: return HARD
	return STONE

static func moisture(g,cell):
	var depth = maxf(0,-cell.y)
	var rain = g.village.weather.rain*maxf(0.0,1.0-depth/4.0)
	# Groundwater makes deep pockets damp even on clear days.
	var seep = smoothstep(3.0,10.0,depth)*(0.5+0.36*sin(cell.x*0.85+cell.z*0.62+depth*0.39))
	return maxf(rain,seep)

static func ground_drag(g,cell):
	var t = g.terrain
	var base = [1.0+0.18*smoothstep(1.0,4.0,-cell.y),0.79,1.12][t.bed(cell.y)]
	return base*(1.0+0.26*moisture(g,cell))

static func cut_frame(slot,normal,right,incoming=Vector3.ZERO):
	# Transform offsets into blade width, travel and penetration coordinates.
	var n = normal.normalized()
	if n==Vector3.ZERO: n = Vector3.UP
	var x = right.slide(n).normalized()
	if x.length_squared()<0.5: x = n.cross(Vector3.UP if absf(n.y)<0.9 else Vector3.RIGHT).normalized()
	if slot==1 and incoming.slide(n).length_squared()>0.01:
		x = incoming.slide(n).normalized()
	var scale = [Vector3(0.69,1.11,0.70),Vector3(0.97,0.82,0.89),
		Vector3(0.72,0.72,1.18),Vector3(0.82,0.82,1.22)][slot]
	return Basis(x*scale.x,n.cross(x)*scale.y,n*scale.z).inverse()

# Shovel pulls back toward the player. The pick drives into the face,
# and a drill follows its feed axis even when entering obliquely.
static func cut_center(hit,slot,normal,incoming):
	var travel = incoming.slide(normal)
	if slot==0: return hit-travel*0.46
	if slot==1: return hit+travel*0.17
	return hit+travel*0.41

static func description(slot):
	return [Loc.t("흙 · 모래 · 자갈"),Loc.t("암석   /   +2 현무암   /   +5 흑요석"),
		Loc.t("현무암   /   +2 흑요석"),Loc.t("모든 암석과 광물")][slot]

static func advice(g,level,limit=1):
	var choices = PackedStringArray()
	for i in [1,2,3]:
		if g.forge.owned(i) and power(i,g.forge.ranks[i],g.forge.pick.tier,g.forge.service.parts[i])>=level:
			choices.append("[%s] %s" % [g.keys.key(KEY_1+i),g.forge.label(i)])
			if choices.size()>=limit: break
	if not choices.is_empty(): return "  /  ".join(choices)
	match level:
		STONE: return Loc.t("철물점 · 강철 곡괭이 %s") % g.hud.money(g.guide.steel_price())
		HARD: return Loc.t("합금 / 곡괭이 +2 / 전동 드릴")
	return Loc.t("텅스텐 / 곡괭이 +5 / 전동 드릴 +2")

static func hint(g,cell):
	var t = g.terrain
	if not t.solid(cell) or t.protected_cells.has(cell) or abs(cell.x)>6 or abs(cell.z)>6 or cell.y< -t.LIMIT: return ""
	var level = required(t,cell)
	var visible = g.deposits.visible_ores.has(cell)
	if equipped(g)>=level:
		if level==SOFT and g.equipped==0:
			if moisture(g,cell)>0.5: return Loc.t("젖은 흙 · 저항 증가")
			if t.bed(cell.y)==t.SAND: return Loc.t("모래 · 빠른 굴착")
			if ground_drag(g,cell)>1.1: return Loc.t("다져진 지층 · 저항 증가")
		if level==SOFT and g.equipped!=0:
			return Loc.t("무른 지층 · [%s] 삽이 더 빨라요") % g.keys.key(KEY_1)
		if visible and g.deposits.veins.exposed(g,cell):
			return g.deposits.veins.hint(g,cell)
		if visible and level>=HARD: return g.LOOT[t.ores[cell]]+"  ·  "+Loc.t("채굴 가능")
		return ""
	var label = g.LOOT[t.ores[cell]] if visible else Loc.t("단단한 암석" if level>=HARD else "암석")
	return label+"   ·   "+advice(g,level,2 if g.equipped==0 else 1)
