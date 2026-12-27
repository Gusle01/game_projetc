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
		if level==SOFT and g.equipped!=0:
			return Loc.t("무른 지층 · [%s] 삽이 더 빨라요") % g.keys.key(KEY_1)
		if visible and level>=HARD: return g.LOOT[t.ores[cell]]+"  ·  "+Loc.t("채굴 가능")
		return ""
	var label = g.LOOT[t.ores[cell]] if visible else Loc.t("단단한 암석" if level>=HARD else "암석")
	return label+"   ·   "+advice(g,level,2 if g.equipped==0 else 1)
