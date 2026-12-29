extends RefCounted

# Only player input winds up. Scripted digs and blasting still resolve directly.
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

func clear_plant(g):
	if planted:
		g.terrain.mat.set_shader_parameter("spade_cut",Vector4.ZERO)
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

func chip(g,cell,level,hit,face):
	var cuts = g.terrain.fractures
	var damage = cuts.get(cell,{}).get("damage",0)+strength(g)
	if damage>=1+level: return false
	# A dent can move the contact plane inward. Compare lateral distance
	# so a second hit in the same notch deepens it instead of duplicating it.
	var site = hit+face*0.35
	var marks = []
	if cuts.has(cell):
		var prior = cuts[cell]
		marks = prior.get("history",[]).duplicate()
		marks.push_front({"point":prior.point,"normal":prior.normal,"fraction":prior.get("fraction",0.4)})
	var previous = 0.0
	for i in marks.size():
		var mark = marks[i]
		if mark.normal.dot(face)<0.84: continue
		var offset = site-mark.point
		if absf(offset.dot(face))<0.24 and offset.slide(face).length_squared()<0.0121:
			site = mark.point
			face = mark.normal
			previous = mark.fraction
			marks.remove_at(i)
			break
	if marks.size()>2: marks.resize(2)
	cuts[cell] = {"damage":damage,"point":site,"normal":face,
		"fraction":damage/float(1+level),"history":marks}
	g.terrain.remember_cut(cell)
	# Finish this physics tick before replacing the collider under the ray.
	g.terrain.indent.call_deferred(cell)
	var mat = g.terrain.mat
	if wave and wave.is_valid(): wave.kill()
	mat.set_shader_parameter("split_origin",site)
	var start = 0.35+0.96*previous if previous>0 else 0.08
	mat.set_shader_parameter("split_front",2.0 if g.tool.reduced else start)
	if not g.tool.reduced:
		wave = g.terrain.create_tween()
		wave.tween_property(mat,"shader_parameter/split_front",1.36,0.22)
	show_cut(g,cell)
	return true

func cancel(g):
	clear_plant(g)
	g.tool.drilling = false
	progress = 0.0
	prompt = ""
	duration = 0.0
	g.tool.windup = 0.0
	g.tool.aim_offset = Vector3.ZERO
	g.tool.slope_roll = 0.0
	g.blasting.clear_cracks()
	if recoil<=0: return
	recoil = 0.0
	g.camera.h_offset = 0.0
	g.camera.v_offset = 0.0

func advance(g,dt,pressed):
	g.tool.drilling = pressed and g.equipped>=2 and (duration>0 or (g.tool.drilling and g.cooldown>0))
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
		if not pressed or (g.terrain.solid(cell) and g.Rules.required(g.terrain,cell)>g.Rules.equipped(g)): return
		prompt = ""
		g.tool.drilling = g.equipped>=2
		point = target.position
		normal = target.normal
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
	if g.equipped==0 and phase>=0.39 and phase<1.0 and not g.tool.reduced:
		if not planted:
			planted = true
			g.sound.players.soil.pitch_scale = 0.79
			g.sound.play("soil")
			var across = g.camera.global_basis.x.slide(normal).normalized()
			g.terrain.mat.set_shader_parameter("spade_axis",across)
			g.terrain.mat.set_shader_parameter("spade_normal",normal)
		var pressure = smoothstep(0.39,0.74,phase)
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
