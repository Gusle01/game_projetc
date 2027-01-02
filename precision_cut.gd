extends RefCounted

const Loc = preload("res://locales.gd")
var cell = null
var origin = Vector3.ZERO
var face = Vector3.ZERO
var taps = 0
var total = 0
var interval = 0.0
var locked = false

func eligible(g,key):
	var t = g.terrain
	if g.equipped!=1 or not g.deposits.visible_ores.has(key): return false
	if key.y>=0 or key.y< -t.LIMIT or abs(key.x)>6 or abs(key.z)>6: return false
	if not t.solid(key) or t.protected_cells.has(key): return false
	return t.Assay.FEED.has(t.ores.get(key,-1)) and g.Rules.required(t,key)<=g.Rules.equipped(g)

func stop(g,finish=false):
	if cell==null: return
	cell = null
	locked = true
	g.strike.duration = 0.0
	g.strike.elapsed = 0.0
	g.strike.prompt = ""
	g.strike.progress = 0.0
	g.blasting.clear_cracks()
	g.tool.end_precision(finish)

func start(g,key,hit):
	cell = key
	origin = hit.position
	face = hit.normal
	taps = 0
	var level = g.Rules.required(g.terrain,key)
	total = 3+maxi(1,level)
	interval = clampf(g.cut_interval(key,level)*0.69,0.39,1.32)
	g.strike.elapsed = 0.0
	g.strike.duration = interval*total
	g.strike.prompt = Loc.t("망치와 정  ·  %d/%d") % [0,total]
	g.tool.begin_precision()

func advance(g,dt,held):
	var s = g.strike
	if not held or not eligible(g,cell):
		stop(g)
		locked = held
		return
	var hit = g.blasting.trace(4)
	if not hit or s.target_cell(g.terrain,hit.position,hit.normal)!=cell or hit.position.distance_to(origin)>0.44 or face.dot(hit.normal)<0.55:
		stop(g)
		return
	s.elapsed = minf(s.elapsed+dt,s.duration)
	var cycles = s.elapsed/interval
	var rig = g.tool.precision_rig
	rig.placement = cycles
	rig.phase = fmod(cycles,1.0)
	s.progress = s.elapsed/s.duration
	if cycles+0.00001<taps+1: return
	taps += 1
	rig.phase = 0.0
	var pos = hit.position-hit.normal*0.35
	var level = g.Rules.required(g.terrain,cell)
	if taps==total:
		var target = cell
		stop(g,true)
		g.dig(pos,hit.normal,false,true,target)
		g.swing = 0.0
		g.cooldown = minf(g.cooldown,0.35)
		g.guide.strike_interval = g.cooldown
		return
	# Only real chips consume durability. The first tap seats the point.
	var damage = g.terrain.fractures.get(cell,{}).get("damage",0)
	if taps>=2 and damage<level:
		s.chip(g,cell,level,pos,hit.normal,true)
		g.engraving.spend_stamina()
		g.forge.service.strike(g,level)
	var layer = g.mining.material_layer(g.terrain.ores[cell],1)
	g.sound.impact(1,hit.position.y,false,layer,0,true)
	g.guide.impact = 0.08
	g.work_load = minf(1.0,g.work_load+0.055)
	g.mining.burst(pos,hit.normal,layer,g.terrain.strata(pos.y,hit.normal.y),1,-1,g.tool.reduced,true,-g.camera.global_basis.z)
	s.progress = s.elapsed/s.duration
	s.prompt = Loc.t("망치와 정  ·  %d/%d") % [taps,total]
