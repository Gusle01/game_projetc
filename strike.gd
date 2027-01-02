extends RefCounted

# Only player input winds up. Scripted digs and blasting still resolve directly.
var precise = preload("res://precision_cut.gd").new()
var cycle = 0.0
var elapsed = 0.0
var duration = 0.0
var point = Vector3.ZERO
var normal = Vector3.UP
var recoil = 0.0
var force = 0.0
var frequency = 1.26
var lateral = 0.0
var scooping = false
var wave: Tween
var planted = false
var scraping = false
var soil_water = 0.0
var blade_axis = Vector3.RIGHT

func clear_plant(g):
	if scraping:
		g.sound.stop_scrape()
		scraping = false
		g.tool.soil_drag = 0.0
	if planted:
		if g.mining.clod: g.mining.clod.hide()
		g.terrain.mat.set_shader_parameter("spade_cut",Vector4.ZERO)
		g.terrain.mat.set_shader_parameter("spade_pry",0.0)
		planted = false

var prompt = ""
var progress = 0.0

func strength(g):
	match g.equipped:
		1: return 2 if g.forge.pick.tier>=2 or g.forge.ranks[1]>=5 else 1
		2: return 3 if g.forge.ranks[2]>=2 else 2
		3: return 4
	return 1

func show_cut(g,cell):
	var cut = g.terrain.fractures.get(cell)
	if cut==null:
		progress = 0.0
		g.blasting.clear_cracks()
		return
	progress = cut.damage/float(1+g.Rules.required(g.terrain,cell))
	g.blasting.cracks(cut.point,cut.normal,0.35+progress*0.96)

# Surface nets can round the impact back into an empty sample at a corner.
func target_cell(t,position,face):
	var inset = position-face*0.35
	var center = Vector3i(inset.round())
	if t.solid(center): return center
	var nearest = center
	var best = 1.21
	for axis in t.AXES:
		for sign_dir in t.SIGNS:
			var next = center+axis*sign_dir
			var distance = inset.distance_squared_to(Vector3(next))
			if distance<best and t.solid(next) and (Vector3(next)-position).dot(face)<0:
				nearest = next
				best = distance
	return nearest

# A receding surface moves the hit inward, not across the wall.
func same_notch(mark,site,face):
	var offset = site-mark.point
	return mark.normal.dot(face)>=0.84 and absf(offset.dot(face))<0.24 and offset.slide(face).length_squared()<0.0121

func chip(g,cell,level,hit,face,force_one=false):
	var cuts = g.terrain.fractures
	var damage = cuts.get(cell,{}).get("damage",0)+(1 if force_one else strength(g))
	if damage>=1+level: return false
	# A dent can move the contact plane inward. Compare lateral distance
	# so a second hit in the same notch deepens it instead of duplicating it.
	var site = hit+face*0.35
	var marks = []
	if cuts.has(cell):
		var prior = cuts[cell]
		marks = prior.get("history",[]).duplicate()
		var last = prior.duplicate()
		last.erase("history")
		marks.push_front(last)
	var previous = 0.0
	var grain = Vector3.ZERO
	for i in marks.size():
		var mark = marks[i]
		if same_notch(mark,site,face):
			site = mark.point
			face = mark.normal
			previous = mark.fraction
			if not mark.get("drilled",true): grain = mark.travel
			marks.remove_at(i)
			break
	if marks.size()>2: marks.resize(2)
	var travel = (-g.camera.global_basis.z).slide(face)
	if travel.length_squared()<0.01:
		travel = (-g.camera.global_basis.y).slide(face)
	if grain!=Vector3.ZERO and g.equipped==1: travel = grain
	cuts[cell] = {"damage":damage,"point":site,"normal":face,
		"drilled":g.equipped>=2,"travel":travel.normalized(),
		"fraction":damage/float(1+level),"history":marks}
	g.terrain.remember_cut(cell)
	# Finish this physics tick before replacing the collider under the ray.
	g.terrain.indent.call_deferred(cell)
	g.deposits.expose_cluster(cell)
	var mat = g.terrain.mat
	if wave and wave.is_valid(): wave.kill()
	mat.set_shader_parameter("split_origin",site)
	var start = 0.35+0.96*previous if previous>0 else 0.08
	mat.set_shader_parameter("split_front",2.0 if g.tool.reduced else start)
	if not g.tool.reduced:
		wave = g.terrain.create_tween()
		# First the crushed core, then the slower fracture along the grain.
		var front = 0.35+0.96*cuts[cell].fraction
		wave.tween_property(mat,"shader_parameter/split_front",lerpf(start,front,0.55),0.052)
		wave.tween_property(mat,"shader_parameter/split_front",1.36,0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	show_cut(g,cell)
	return true

var bore_cell = null
var bore_start = Vector3.ZERO
var rpm = 0.0
var percussion = 0.0
# One short free-running interval after the rock actually gives way.
const RELEASE_TIME = 0.15
var release_left = 0.0

func stop_bore(g):
	if g.tool.drilling or rpm>0:
		g.sound.stop_motor()
		g.mining.stop_cutting()
		g.terrain.mat.set_shader_parameter("bore",Vector4.ZERO)
		g.camera.h_offset = 0.0
		g.camera.v_offset = 0.0
	g.tool.drilling = false
	g.tool.pressure = 0.0
	g.tool.penetration = 0.0
	g.tool.surge = 0.0
	release_left = 0.0
	bore_cell = null
	rpm = 0.0
	percussion = 0.0

# Powered tools integrate time on one patch of the face. There is no
# backswing and a released trigger cannot finish a pending cut.
func advance_bore(g,dt,pressed):
	if g.cooldown>0 and pressed: return
	prompt = ""
	var target = g.blasting.trace(4)
	var cell = null
	var required = 0
	if target:
		cell = target_cell(g.terrain,target.position,target.normal)
		required = g.Rules.required(g.terrain,cell)
		prompt = g.Rules.hint(g,cell)
		if not g.terrain.solid(cell) or g.terrain.protected_cells.has(cell) or absi(cell.x)>6 or absi(cell.z)>6 or cell.y< -g.terrain.LIMIT:
			prompt = preload("res://locales.gd").t("채굴 구역 끝입니다")
			cell = null
	if not pressed or cell==null or required>g.Rules.equipped(g):
		stop_bore(g)
		duration = 0.0
		elapsed = 0.0
		show_cut(g,cell)
		return
	prompt = ""
	point = target.position
	normal = target.normal
	if bore_cell!=cell or point.distance_squared_to(bore_start)>0.32*0.32:
		if bore_cell!=null: g.tool.penetration = 0.0
		bore_cell = cell
		bore_start = point
		cycle = g.cut_interval(cell,required)
		duration = cycle
		elapsed = 0.0
		g.tool.cycle_scale = clampf(g.DELAYS[g.equipped]/cycle,0.65,2.0)
		show_cut(g,cell)
	g.tool.drilling = true
	rpm = move_toward(rpm,1.0,dt*7.5)
	var load = smoothstep(0.44,1.0,rpm)
	var solar = g.equipped==3
	var layer = g.mining.material_layer(g.terrain.ores.get(cell,-1),g.mining.surface(point.y)) if required>0 else 0
	var hardness = g.mining.hardness(layer,false)+0.12*maxi(0,required-1)
	if required>0: hardness *= g.mining.mineral_load(g.terrain.ores.get(cell,-1))
	# Keep the cutting rate independent of the cosmetic load response.
	elapsed += dt*load
	var fraction = minf(1.0,elapsed/duration)
	var bite = smoothstep(0.0,0.85,fraction)
	release_left = maxf(0.0,release_left-dt)
	var free_run = smoothstep(0.0,1.0,release_left/RELEASE_TIME)
	# Keep pushing into a partially cut face between cycles.
	var depth_target = load*lerpf(progress,1.0,bite)
	g.tool.penetration = lerpf(g.tool.penetration,depth_target,1.0-exp(-dt*19.0))
	g.tool.surge = sin(PI*release_left/RELEASE_TIME) if not g.tool.reduced else 0.0
	g.tool.pressure = load*hardness*lerpf(0.72,1.16,bite)*(1.0-0.93*free_run)
	percussion = fmod(percussion+dt*TAU*(13.0 if solar else 10.5)*rpm,TAU)
	g.tool.percussion = percussion
	g.sound.drive(rpm,g.tool.pressure,solar,free_run,layer,g.tool.penetration)
	if not g.tool.reduced and load>0.0:
		var chatter = 0.78+0.38*g.tool.penetration+0.16*sin(percussion*2.0)
		var buzz = 0.0015*g.tool.pressure*chatter*(0.53 if solar else 1.0)
		g.camera.h_offset = buzz*cos(percussion)
		g.camera.v_offset = buzz*sin(percussion)
		g.terrain.mat.set_shader_parameter("bore_axis",normal)
		g.terrain.mat.set_shader_parameter("bore",Vector4(point.x,point.y,point.z,0.02+g.tool.penetration*0.12))
		if required>g.Rules.SOFT and fraction>0.38:
			# Preview stress on the surface only. Save damage at chip time.
			var extent = lerpf(0.18,0.78+0.46*progress,smoothstep(0.38,1.0,fraction))
			if progress>0: extent = maxf(extent,0.35+0.96*progress)
			g.blasting.cracks(point,normal,extent)
		g.mining.cutting(point,normal,layer,g.graphics.quality,g.tool.penetration,g.tool.pressure,percussion)
	else:
		g.mining.stop_cutting()
		g.camera.h_offset = 0.0
		g.camera.v_offset = 0.0
		g.terrain.mat.set_shader_parameter("bore",Vector4.ZERO)
	if elapsed<duration: return
	g.dig(point-normal*0.35,normal,false,true)
	if required>g.Rules.SOFT and not g.terrain.solid(cell):
		release_left = RELEASE_TIME
		g.blasting.clear_cracks()
	# Wait for collision geometry to refresh before acquiring the next face.
	# Keep the motor and brace loaded across completed cuts.
	duration = 0.0
	bore_cell = null
	g.cooldown = 0.001

func cancel(g):
	precise.stop(g)
	clear_plant(g)
	stop_bore(g)
	progress = 0.0
	prompt = ""
	duration = 0.0
	g.tool.windup = 0.0
	g.tool.guided_cut = false
	g.tool.aim_offset = Vector3.ZERO
	g.tool.slope_roll = 0.0
	g.blasting.clear_cracks()
	if recoil<=0: return
	recoil = 0.0
	g.camera.h_offset = 0.0
	g.camera.v_offset = 0.0

func advance(g,dt,pressed,held=false):
	if not held: precise.locked = false
	if precise.cell!=null:
		precise.advance(g,dt,held)
		return
	if g.equipped>=2:
		advance_bore(g,dt,pressed)
		return
	if duration<=0:
		prompt = ""
		if g.cooldown>0: return
		var target = g.blasting.trace(4)
		if not target:
			progress = 0.0
			g.blasting.clear_cracks()
			return
		var cell = target_cell(g.terrain,target.position,target.normal)
		show_cut(g,cell)
		prompt = g.Rules.hint(g,cell)
		if precise.eligible(g,cell):
			if prompt.is_empty(): prompt = g.LOOT[g.terrain.ores[cell]]
			prompt += "   ·   "+preload("res://locales.gd").t("[%s] 길게 · 정밀 채굴")%g.keys.key(KEY_SHIFT)
			if held and not precise.locked:
				precise.start(g,cell,target)
				precise.advance(g,dt,true)
				return
		if held: return
		if not pressed or (g.terrain.solid(cell) and g.Rules.required(g.terrain,cell)>g.Rules.equipped(g)): return
		prompt = ""
		point = target.position
		normal = target.normal
		g.tool.guided_cut = false
		if g.equipped==1 and g.terrain.fractures.has(cell):
			var cut = g.terrain.fractures[cell]
			for mark in [cut]+cut.get("history",[]):
				if same_notch(mark,point,normal):
					g.tool.guided_cut = true
					break
		elapsed = 0.0
		cycle = g.cut_interval(cell,g.Rules.required(g.terrain,cell))
		duration = cycle*[0.50,0.43,0.30,0.28][g.equipped]
		g.tool.cycle_scale = clampf(g.DELAYS[g.equipped]/cycle,0.65,2.0)
	else:
		if g.equipped==1 and elapsed<duration*0.56 and elapsed+dt>=duration*0.56:
			g.sound.sweep(g.equipped)
		elapsed += dt
	var phase = minf(1.0,elapsed/duration)
	g.tool.windup = phase
	g.tool.track_contact(point,normal)
	# Leave the terrain solid while the player drives the blade and levers
	# the handle. Only the validated stroke below can release a load.
	if planted and g.tool.reduced: clear_plant(g)
	if g.equipped==0 and phase>=0.39 and phase<1.0:
		if not scraping:
			scraping = true
			var cell = target_cell(g.terrain,point,normal)
			soil_water = maxf(g.Rules.moisture(g,cell),g.atmosphere.seepage.mud_at(point))
			g.tool.soil_drag = clampf((g.Rules.ground_drag(g,cell)-0.79)*1.35+0.31*soil_water,0,1)
		var pressure = g.tool.insertion(phase)
		var pry = smoothstep(0.65,1.0,phase)
		g.sound.scrape(pressure,pry,soil_water,g.tool.cycle_scale)
		if not g.tool.reduced:
			if not planted:
				planted = true
				blade_axis = g.camera.global_basis.x.slide(normal).normalized()
				if blade_axis.length_squared()<0.5: blade_axis = normal.cross(g.camera.global_basis.y).normalized()
				g.terrain.mat.set_shader_parameter("spade_axis",blade_axis)
				g.terrain.mat.set_shader_parameter("spade_normal",normal)
			g.mining.lift_soil(point,normal,blade_axis,pressure,pry)
			g.terrain.mat.set_shader_parameter("spade_pry",pry)
			g.terrain.mat.set_shader_parameter("spade_cut",Vector4(point.x,point.y,point.z,pressure))

	var hard = g.Rules.required(g.terrain,target_cell(g.terrain,point,normal))>g.Rules.SOFT
	if hard and progress==0 and phase>=0.48 and not g.tool.reduced:
		g.blasting.cracks(point,normal,0.17*smoothstep(0.45,0.93,phase))
	if phase<1.0: return
	clear_plant(g)
	duration = 0.0
	progress = 0.0
	g.tool.windup = 0.0
	g.blasting.clear_cracks()
	# A tap completes even after release. Never mine through a new obstruction
	# or redirect the pending blow to a different wall after a quick turn.
	var current = g.blasting.trace(4)
	if not current or current.position.distance_to(point)>0.68: return
	var eye = g.camera.global_position
	if eye.distance_to(point)>4.01: return
	# Reject glancing misses beyond the pick rig's lateral reach.
	if g.equipped==1:
		var local = g.tool.to_local(point)
		if local.z>=0 or Vector2(local.x,local.y).length()*1.32> -local.z*0.16: return
	var ray = PhysicsRayQueryParameters3D.create(eye,point-normal*0.025,1)
	var check = g.get_world_3d().direct_space_state.intersect_ray(ray)
	if not check or check.collider!=g.terrain or check.position.distance_to(point)>0.05: return
	g.dig(point-normal*0.35,normal,false,true)
	if g.cooldown>0:
		# Spend the remaining part of this same cycle extracting and returning.
		# The impact may have changed durability or stamina for the next stroke.
		g.cooldown = maxf(0.025,cycle-elapsed)
		g.stroke_time = g.cooldown
		if not g.haul.carried.is_empty(): g.haul.dump_left = g.stroke_time+dt
		g.guide.strike_interval = g.cooldown

func kick(tool,partial=false,ore=false,layer=1,face=Vector3.UP):
	if tool.reduced: return
	scooping = tool.kind==0
	frequency = [0.8,1.26,1.85,1.07,0.96,1.03,0.82,1.46][layer]
	lateral = clampf(face.dot(tool.global_basis.x.normalized()),-0.8,0.8)
	tool.ring_rate = frequency
	recoil = 0.16
	force = tool.resistance*[1.0,1.12,0.57,0.48][tool.kind]
	force *= 0.58 if partial else (1.18 if ore else 1.0)

func settle(camera,dt,quiet):
	if recoil<=0.0: return
	recoil = 0.0 if quiet else maxf(0.0,recoil-dt)
	var t = 1.0-recoil/0.16
	var pulse = force*sin(t*TAU*frequency)*(1.0-t)*(1.0-t)
	# Optical offset only. Physics rays and mouse look retain their aim.
	if scooping:
		camera.v_offset = 0.005*sin(PI*t)*sin(PI*t) if recoil>0 else 0.0
		camera.h_offset = 0.0
		return
	camera.v_offset = 0.019*pulse
	camera.h_offset = (-0.004+0.007*lateral)*pulse
