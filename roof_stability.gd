extends RefCounted

const Loc = preload("res://locales.gd")
const DELAY = 8.0
const RADIUS = 2.5
const OFFSETS = [Vector3i.ZERO,Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]
var anchor = Vector3i.ZERO
var remaining = 0.0
var settled = {}

func state():
	return {"anchor":anchor,"remaining":remaining,"settled":settled}

func restore(data):
	anchor = data.get("anchor",Vector3i.ZERO)
	remaining = clampf(data.get("remaining",0.0),0,DELAY)
	settled = data.get("settled",{})

func protects(t,p,roof):
	var top = p+Vector3.UP*2.36
	var underside = Vector3(roof)+Vector3.DOWN
	if p.y>=roof.y or top.distance_squared_to(Vector3(roof))>16.0: return false
	top.y = minf(top.y,underside.y)
	var steps = maxi(1,ceili(top.distance_to(underside)*4))
	for i in steps:
		if t.solid(Vector3i(top.lerp(underside,float(i)/steps).round())): return false
	return true

func recheck(g,base):
	var cells = []
	for h in range(2,7):
		var cell = Vector3i(base.round())+Vector3i.UP*h
		if g.terrain.holes.has(cell): cells.append(cell)
	inspect(g,cells)

func supported(g,roof):
	for p in g.building.placed:
		if g.building.placed[p].kind==6 and protects(g.terrain,p,roof):
			return true
	return false

func exposed(g):
	var delta = g.player.position-Vector3(anchor)
	return delta.y<=0 and delta.y>=-6 and Vector2(delta.x,delta.z).length()<RADIUS

func can_fall(t,p):
	# Only remove ordinary stone. A loose bed above would chain through multiple floors.
	return p.y< -20 and t.solid(p) and t.holes.has(p+Vector3i.DOWN) and t.bed(p.y)==t.ROCK and t.bed(p.y+1)==t.ROCK and not t.ores.has(p) and not t.protected_cells.has(p) and not t.fractures.has(p)

func wide(t,p):
	# Count two metres of headroom, not just the top layer of a narrow shaft.
	var open = 0
	for x in range(-2,3):
		for z in range(-2,3):
			var q = p+Vector3i(x,-1,z)
			if t.holes.has(q) and t.holes.has(q+Vector3i.DOWN): open += 1
	return open>=20

func inspect(g,removed):
	if remaining>0 or g.trail.warning>0 or g.risk.active>=0 or g.player.position.y>=-20 or g.lodge.inside: return
	var t = g.terrain
	var checked = {}
	for cell in removed:
		if cell.y>=-21: continue
		# Test the new ceiling and nearby spans when the last pillar is mined.
		for height in [1,2]:
			for offset in OFFSETS:
				var p = cell+Vector3i.UP*height+offset
				if checked.has(p) or settled.has(p): continue
				checked[p] = true
				if not can_fall(t,p) or not wide(t,p) or supported(g,p): continue
				anchor = p
				remaining = DELAY
				g.sound.play("gravel")
				return

func tick(g,dt):
	if remaining<=0: return
	var t = g.terrain
	var safe = supported(g,anchor)
	if safe or not can_fall(t,anchor):
		remaining = 0
		if safe: g.message(Loc.t("지지대가 천장을 받쳐 주고 있어요."))
		return
	var previous = ceili(remaining)
	remaining = maxf(0,remaining-dt)
	if remaining>0:
		if previous!=ceili(remaining) and not g.tool.reduced:
			g.mining.spray(Vector3(anchor)+Vector3.DOWN*0.65,Vector3.DOWN,1,Color("bca68d"),4,1.0,false,false,true)
		return
	# Leave the floor, buildings, collectibles and return routes intact.
	var cells = []
	for offset in OFFSETS:
		var p = anchor+offset
		if can_fall(t,p): cells.append_array(t.excavate(Vector3(p),0.49))
	for x in range(-3,4):
		for z in range(-3,4):
			for y in range(-1,2): settled[anchor+Vector3i(x,y,z)] = true
	if cells.is_empty(): return
	g.deposits.reveal(cells)
	g.blasting.collapse(cells)
	g.haul.collect_cut(cells,Vector3(anchor))
	g.trail.begin()
	g.trail.current.rocks += 1
	if not exposed(g):
		g.message(Loc.t("낙석을 피했어요!"))
		return
	var damage = 4 if g.risk.gear.has(0) else 16
	if g.building.nearby(6,4): damage = ceili(damage*0.5)
	g.stamina = maxf(0,g.stamina-damage)
	if g.stamina<=0 and g.travel.underground(): g.travel.rescue()
	else: g.message(Loc.t("낙석에 맞았어요   ·   체력 −%d")%damage)
