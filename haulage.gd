extends Node3D

const Loc = preload("res://locales.gd")
const LIMIT = 12
const REACH = 3.6
# x is soil, y is rock. Store quantities, never scene nodes, in the save.
const Spoil = preload("res://spoil.gd")
var dampness = {}
var cargo_wet = 0.0
var cargo = Vector2i.ZERO:
	set(value):
		cargo = value
		if cargo.x==0: cargo_wet = 0.0

func water(value):
	return clampf(value,0,1) if typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(value) else 0.0

func blend(count,prior,added,wet):
	return (prior*count+wet*added)/maxi(1,count+added)

func load_cart(amount,wet):
	cargo_wet = blend(cargo.x,cargo_wet,amount.x,wet)
	cargo += amount

func kilograms():
	return (5.3+1.8*cargo_wet)*cargo.x+9.0*cargo.y

var piles = {}
var pending = []
var carried = []
var airborne = []
var dump_left = 0.0
var ready_to_settle = []
# Index by depth so aiming and merging never scan the entire 500 m shaft.
var levels = {}
var models = {}
var meshes = {}
var target = null
var floor_hit = {}
var game

func setup(owner_game):
	game = owner_game
	game.terrain.dug.connect(undercut)
	game.tool.soil_released.connect(release_load)

func units(v):
	return v.x+v.y

# Carrying capacity is unchanged. Rock weighs more per occupied slot.
func load_ratio():
	return clampf(kilograms()/(9.0*LIMIT),0,1)

var weight_key = Vector3i.ZERO
var ore_grams = 0

func ore_weight():
	var key = Vector3i(game.deposits.world_seed,game.bag.hash(),game.quality.bag.hash()^game.quality.specimens.hash())
	if key!=weight_key:
		weight_key = key
		ore_grams = 0
		var grades = game.quality.bag
		for kind in game.bag:
			ore_grams += game.deposits.grams(kind,0)
		for kind in grades:
			for q in grades[kind]:
				ore_grams += game.deposits.grams(kind,q)-game.deposits.grams(kind,0)
		for pair in game.quality.specimens:
			for tag in game.quality.specimens[pair]:
				var cell = game.assay.source(tag)
				if cell!=null:
					ore_grams += game.assay.sample(game.deposits.world_seed,pair.x,pair.y,cell).x-game.deposits.grams(pair.x,pair.y)
	return ore_grams*0.001

func cart_target():
	var rail = game.rail
	if game.equipped!=0 or not rail.parked or units(cargo)>=LIMIT: return null
	var center = rail.barrow.body.global_position+Vector3.UP*0.92
	if game.player.to_local(center).z>0.1 or not rail.in_reach(): return null
	return center

func catch_load(dest,amount,fallback,wet=0.0):
	var rail = game.rail
	if rail.parked and (rail.barrow.body.global_position+Vector3.UP*0.92).distance_to(dest)<0.12:
		var soil = mini(amount.x,LIMIT-units(cargo))
		load_cart(Vector2i(soil,0),wet)
		amount.x -= soil
	if units(amount)>0: pending.append([fallback,amount,wet])

func value():
	return cargo.x+2*cargo.y

func state():
	var entries = pending+ready_to_settle
	for flight in airborne: entries.append([flight.fallback,flight.amount,flight.wet])
	for load in carried: entries.append([load[0],load[1],load[5]])
	for pos in piles: entries.append([pos,piles[pos],dampness[pos]])
	return {"cargo":cargo,"entries":entries,"wet":cargo_wet}

func valid(v):
	return v is Vector2i and v.x>=0 and v.y>=0 and v.x<=100000 and v.y<=100000

func restore(data):
	if not data is Dictionary: return
	var v = data.get("cargo")
	if valid(v) and units(v)<=LIMIT:
		cargo = v
		if v.x>0: cargo_wet = water(data.get("wet",0.0))
	if not data.get("entries") is Array: return
	for item in data.entries:
		if item is Array and item.size() in [2,3] and item[0] is Vector3 and item[0].is_finite() and valid(item[1]) and units(item[1])>0:
			pending.append([item[0],item[1],water(item[2]) if item.size()==3 else 0.0])

func release_load(origin=Vector3.ZERO,velocity=Vector3.ZERO,tint=Color.WHITE):
	if carried.is_empty() and velocity!=Vector3.ZERO:
		game.mining.dump_soil(origin,velocity,tint)
	# Query after the excavated section has re-entered the physics world.
	var space = get_world_3d().direct_space_state
	for load in carried:
		var point = load[0]
		var to = load[3]
		var check = PhysicsRayQueryParameters3D.create(load[2],to,1|16)
		var down = PhysicsRayQueryParameters3D.create(to,to+Vector3.DOWN*2.4,1)
		if not space.intersect_ray(check):
			var floor_hit = space.intersect_ray(down)
			if floor_hit and floor_hit.collider==game.terrain and floor_hit.normal.y>0.58:
				point = floor_hit.position
		var dest = load[4]
		var current = cart_target() if dest!=null else null
		var into_cart = current!=null and dest.distance_to(current)<0.12
		var fallback = point
		if into_cart and game.tool.reduced:
			catch_load(dest,load[1],fallback,load[5])
			continue
		if into_cart: point = current
		if velocity==Vector3.ZERO or origin.distance_to(point)>5.0:
			pending.append([fallback,load[1],load[5]])
			continue
		# Aim for the selected floor, then sweep each step in case a wall
		# or a newly exposed ledge intercepts the load.
		var time = clampf(origin.distance_to(point)/3.8,0.39,0.82)
		var launch = (point-origin)/time+Vector3.UP*4.905*time
		airborne.append({"pos":origin,"velocity":launch,"target":point,"amount":load[1],"left":time,"cart":into_cart,"fallback":fallback,"wet":load[5]})
		game.mining.dump_soil(origin,launch,tint,true,load[5],time if into_cart else 0.0)
	carried.clear()

func advance_soil(dt):
	var space = get_world_3d().direct_space_state
	for i in range(airborne.size()-1,-1,-1):
		var f = airborne[i]
		var step = minf(dt,f.left)
		var end = f.pos+f.velocity*step+Vector3.DOWN*4.905*step*step
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(f.pos,end,1|16))
		f.velocity.y -= 9.81*step
		f.left -= step
		f.pos = end
		if not hit and f.left>0.00001: continue
		var landing = hit.position+hit.normal*0.035 if hit else f.target
		if f.cart and not hit: catch_load(f.target,f.amount,f.fallback,f.wet)
		else: pending.append([landing,f.amount,f.wet])
		airborne.remove_at(i)
		game.sound.players.earth_fall.pitch_scale = clampf(1.12-0.025*units(f.amount),0.76,1.1)
		game.sound.play("earth_fall")

func collect_cut(cells,hit,by_hand=false):
	if cells.is_empty(): return
	var amount = Vector2i.ZERO
	var moisture = 0.0
	var origin = cells[0]
	for cell in cells:
		if Vector3(cell).distance_squared_to(hit)<Vector3(origin).distance_squared_to(hit): origin = cell
		if cell.y>=-5 or game.terrain.bed(cell.y)!=game.terrain.ROCK:
			amount.x += 1
			moisture += game.Rules.moisture(game,cell)
		else: amount.y += 1
	moisture /= maxi(1,amount.x)
	# Keep a fallback inside the cut when the left side is blocked.
	var offset = -game.player.basis.x*0.27 if game.equipped==0 else Vector3.ZERO
	if by_hand:
		# Prefer a pile to the left of the cut, but never throw through a wall.
		var from = game.camera.global_position
		var to = hit-game.player.basis.x*1.04+Vector3.UP*0.82
		var dest = cart_target() if amount.x>0 else null
		game.tool.cart_side = 0.0 if dest==null else (1.0 if game.player.to_local(dest).x>0 else -1.0)
		carried.append([Vector3(origin)+offset,amount,from,to,dest,moisture])
		dump_left = 0.0 if game.tool.reduced else game.stroke_time*0.45
		return
	pending.append([Vector3(origin)+offset,amount,moisture])

func band(height):
	return floori(height/8.0)

func nearby(bottom,top):
	var positions = []
	for i in range(band(bottom),band(top)+1):
		if levels.has(i): positions.append_array(levels[i].keys())
	return positions

func remove_pile(pos):
	levels[band(pos.y)].erase(pos)
	piles.erase(pos)
	dampness.erase(pos)
	if models.has(pos):
		models[pos].queue_free()
		models.erase(pos)
	if target==pos: target = null

func undercut(cells):
	# Only piles whose support changed need another floor query.
	if piles.is_empty(): return
	var box = AABB(Vector3(cells[0]),Vector3.ZERO)
	for cell in cells: box = box.expand(Vector3(cell))
	box = box.grow(1.45)
	for pos in nearby(box.position.y,box.end.y):
		if box.has_point(pos):
			pending.append([pos,piles[pos],dampness[pos]])
			remove_pile(pos)

func add_pile(pos,v,wet=0.0,normal=Vector3.UP):
	for near in nearby(pos.y-0.45,pos.y+0.45):
		if absf(near.y-pos.y)<0.45 and near.distance_squared_to(pos)<0.85:
			pos = near
			break
	var level = band(pos.y)
	if not levels.has(level): levels[level] = {}
	levels[level][pos] = true
	var previous = models[pos].scale if models.has(pos) else Vector3(0.42,0.04,0.42)
	var old = piles.get(pos,Vector2i.ZERO)
	dampness[pos] = blend(old.x,dampness.get(pos,0.0),v.x,wet)
	piles[pos] = old+v
	render_pile(pos)
	# Seat the skirt on the support plane, keeping the crown near vertical.
	if normal.y>0.58 and old==Vector2i.ZERO:
		var tilt = Quaternion(Vector3.UP,normal.normalized())
		var model = models[pos]
		var span = model.scale
		model.basis = Basis(Quaternion.IDENTITY.slerp(tilt,0.82))*Basis(Vector3.UP,fmod(pos.x*7.7+pos.z*4.3,TAU))
		model.scale = span
	if not game.tool.reduced and game.player.position.distance_squared_to(pos)<64:
		var pile = models[pos]
		var target_size = pile.scale
		pile.scale = previous
		var rise = pile.create_tween()
		pile.set_meta("rise",rise)
		rise.tween_property(pile,"scale",target_size,0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

const FLOOR_BUDGET = 24
func settle():
	# Terrain collision is rebuilt during excavation. Resolve on the following
	# physics frame, including any unfinished transfers restored from a save.
	var space = get_world_3d().direct_space_state
	# Repeated loads at the same source need one ray and one mesh change.
	var batches = {}
	while not ready_to_settle.is_empty() and batches.size()<FLOOR_BUDGET:
		var entry = ready_to_settle.pop_back()
		var key = entry[0]
		var wet = entry[2] if entry.size()>2 else 0.0
		if not batches.has(key):
			batches[key] = [key,entry[1],wet]
		else:
			var batch = batches[key]
			batch[2] = blend(batch[1].x,batch[2],entry[1].x,wet)
			batch[1] += entry[1]
	for item in batches.values():
		var from = item[0]+Vector3.UP*0.14
		# A straight shaft may span many sections. Bound the ray to the first
		# occupied sample, so a stale physics shape cannot skip to another cave.
		var below = Vector3i(from.round())
		while below.y> -game.terrain.LIMIT-1 and not game.terrain.solid(below):
			below.y -= 1
		var to = Vector3(from.x,below.y-1,from.z)
		var ray = PhysicsRayQueryParameters3D.create(from,to,1)
		var result = space.intersect_ray(ray)
		var pos = result.position if result else Vector3(from.x,minf(item[0].y,below.y+0.5),from.z)
		add_pile(pos,item[1],item[2],result.normal if result else Vector3.UP)

func _physics_process(dt):
	if game.inspection.visible: return
	if not airborne.is_empty() and not game.menu.visible: advance_soil(dt)
	# Switching tools or skipping an animation must not lose the soil.
	if not carried.is_empty() and not game.menu.visible:
		dump_left -= dt
		if game.equipped!=0 or game.tool.reduced or dump_left<=0: release_load()
	if not ready_to_settle.is_empty(): settle()
	if ready_to_settle.is_empty() and not pending.is_empty():
		ready_to_settle = pending
		pending = []

func size_for(v):
	return minf(1.45,0.53+0.23*pow(float(units(v)),0.38))

func render_pile(pos):
	var v = piles[pos]
	var model = models.get(pos)
	if model==null:
		model = MeshInstance3D.new()
		add_child(model)
		model.position = pos
		model.rotation.y = fmod(pos.x*7.7+pos.z*4.3,TAU)
		model.visibility_range_end = 22
		models[pos] = model
	if model.has_meta("rise"):
		model.get_meta("rise").kill()
		model.remove_meta("rise")
	var mix = roundi(4.0*v.y/units(v))
	if not meshes.has(mix): meshes[mix] = mound(mix)
	model.mesh = meshes[mix]
	var wet = dampness[pos]
	var stone = v.y/float(units(v))
	Spoil.dress(model,wet,stone,1.85)
	var size = size_for(v)
	# Let repeated dumps build a higher crown while keeping shafts clear.
	var spread = size*lerpf(1.13,0.95,maxf(stone,wet))
	var height = size*(0.91+0.34*wet+0.21*stone+0.32*smoothstep(2,24,units(v)))
	model.scale = Vector3(spread,height,spread)

# Five shared low-poly meshes. A granular skirt joins the floor and angular
# fragments break up the silhouette. These low heaps never seal a ladder shaft.
func mound(mix):
	var rng = RandomNumberGenerator.new()
	rng.seed = 7154+mix
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var earth = Color(0.87,0,0)
	var last = []
	for ring in 7:
		var rim = []
		for i in 24:
			var angle = TAU*i/24
			var radius = [0.57,0.52,0.41,0.31,0.20,0.10,0.0][ring]*rng.randf_range(0.94,1.06)
			var h = [-0.16,0.014,0.069,0.13,0.192,0.233,0.254][ring]
			var bias = 0.058*ring/6.0
			rim.append(Vector3(cos(angle)*radius+bias,h+(rng.randf_range(-0.014,0.014) if ring<6 else 0.0),sin(angle)*radius))
		if ring>0:
			for i in 24:
				var j = (i+1)%24
				st.set_color(earth)
				for p in [last[i],last[j],rim[i]]: st.add_vertex(p)
				if ring<6:
					for p in [rim[i],last[j],rim[j]]: st.add_vertex(p)
		last = rim
	st.set_smooth_group(-1)
	var shard = Spoil.pebble().get_faces()
	for i in 32:
		var r = sqrt(rng.randf())*0.48
		var center = Vector3(r,0.264-r*0.47,0).rotated(Vector3.UP,i*2.4)
		var stone = i%4<mix
		var color = Color(1,0,1 if stone else 0)
		var basis = Basis.from_euler(Vector3(rng.randf(),i,0.4))
		var scale_factor = rng.randf_range(0.92,1.73) if stone else rng.randf_range(0.2,0.68)
		color.r -= rng.randf_range(0,0.27)
		st.set_color(color)
		for p in shard: st.add_vertex(center+basis*p*scale_factor)
	st.generate_normals()
	return st.commit()

func at_buyer():
	return game.player.position.y>=0 and game.nearby()==0

func available():
	return not game.lodge.inside and not game.blasting.armed and game.building.selecting<0 and game.recall<=0 and not game.release_to_dig and game.travel.trip==null

func focus():
	target = null
	floor_hit = {}
	if not available() or (piles.is_empty() and cargo==Vector2i.ZERO): return
	var eye = game.camera.global_position
	var direction = -game.camera.global_basis.z
	var ray = PhysicsRayQueryParameters3D.create(eye,eye+direction*REACH,1)
	var face = get_world_3d().direct_space_state.intersect_ray(ray)
	var nearest = eye.distance_to(face.position)+0.04 if face else REACH
	if face and face.collider==game.terrain and face.normal.y>0.58 and absf(face.position.x)<6.5 and absf(face.position.z)<6.5:
		floor_hit = face
	for pos in nearby(eye.y-REACH-1,eye.y+REACH+1):
		var delta = pos-eye
		if absf(delta.y)>REACH+1: continue
		var s = size_for(piles[pos])
		delta.y += 0.12*s
		var depth = delta.dot(direction)
		if depth<0 or depth>nearest: continue
		var off = delta-direction*depth
		off.y *= 1.8
		if off.length_squared()>pow(0.49*s,2): continue
		target = pos
		nearest = depth

func use():
	if not available() or game.rail.tipping: return
	if not game.rail.in_reach() and cargo==Vector2i.ZERO: game.rail.stow_empty()
	if not game.rail.in_reach():
		game.message(Loc.t("적재한 손수레로 돌아가세요"))
		return
	focus()
	if at_buyer() and units(cargo)>0:
		var gain = value()
		game.cash += gain
		cargo = Vector2i.ZERO
		game.sound.play("sale")
		game.message(Loc.t("토사 납품 완료   +%s")%game.hud.money(gain))
	elif game.rail.pushing and units(cargo)>0 and target==null:
		game.rail.tip()
	elif target!=null:
		var v = piles[target]
		var free = LIMIT-units(cargo)
		if free<=0:
			game.message(Loc.t("손수레 가득 참 · 빈 바닥에 내리거나 매입소에 납품하세요"))
			return
		var take = Vector2i(mini(v.x,free),0)
		take.y = mini(v.y,free-take.x)
		load_cart(take,dampness[target])
		if v==take: remove_pile(target)
		else:
			piles[target] -= take
			if piles[target].x==0: dampness[target] = 0.0
			render_pile(target)
	elif units(cargo)>0 and not floor_hit.is_empty():
		add_pile(floor_hit.position,cargo,cargo_wet,floor_hit.normal)
		cargo = Vector2i.ZERO
	else:
		game.message(Loc.t("더미를 겨냥해 싣고 광산의 평평한 바닥에 내리세요"))
		return
	game.hud.queue_redraw()

func label(v):
	return Loc.t("흙 %d  ·  암석 %d")%[v.x,v.y]

func draw_cart(h,o):
	var steel = Color("cfdbdf")
	var wood = Color("bb8249")
	var fill = Color("d79358").lerp(Color("9aaebf"),float(cargo.y)/units(cargo))
	for x in [-11,11]:
		h.draw_circle(o+Vector2(x,13),6,steel)
		h.draw_circle(o+Vector2(x,13),3,Color("193143"))
	h.draw_line(o+Vector2(-19,9),o+Vector2(19,9),steel,3,true)
	var top = -4-units(cargo)
	h.draw_colored_polygon(PackedVector2Array([o+Vector2(-17,-4),o+Vector2(-6,top),o+Vector2(6,top+1),o+Vector2(17,-4)]),fill)
	h.draw_colored_polygon(PackedVector2Array([o+Vector2(-20,-5),o+Vector2(20,-5),o+Vector2(14,7),o+Vector2(-14,7)]),wood)
	h.draw_line(o+Vector2(-21,-5),o+Vector2(21,-5),steel,3,true)
	h.draw_line(o+Vector2(-16,1),o+Vector2(16,1),Color("633f26"),2,true)

func draw_hud(h):
	if not available(): return
	var count = units(cargo)
	if (not game.rail.in_reach() and count>0) or (count==0 and target==null): return
	var key = "["+game.keys.key(KEY_O)+"] "
	var text = ""
	if count>0:
		var box = Rect2(884,508,371,81)
		h.draw_style_box(h.panel,box)
		draw_cart(h,Vector2(919,548))
		h.fit_caption(951,534,282,Loc.t("손수레  %d/%d")%[count,LIMIT]+"    "+label(cargo),"ffda88",17)
		h.draw_rect(Rect2(952,544,284,4),Color("445661"))
		h.draw_rect(Rect2(952,544,284*count/float(LIMIT),4),Color("78dfc4"))
		var offset = game.player.to_local(game.shops[0])
		var arrow = ["↑","↗","→","↘","↓","↙","←","↖"][posmod(roundi(atan2(offset.x,-offset.z)*4/PI),8)]
		var info = arrow+"  "+Loc.t("매입소  %.0fm")%offset.length()
		h.fit_caption(951,574,285,info+"   ·   %.1f kg   ·   "%kilograms()+h.money(value()),"d1ebe8",16)
		if at_buyer(): text = key+Loc.t("매입소 납품")
		elif game.rail.tipping: return
		elif game.rail.pushing and target==null: text = key+Loc.t("손수레 앞으로 쏟기")
		elif target==null and not floor_hit.is_empty(): text = key+Loc.t("여기에 내리기")
	if text=="" and target!=null and piles.has(target):
		text = key+Loc.t("손수레에 싣기")+"   ·   "+label(piles[target]) if count<LIMIT else Loc.t("손수레 가득 참 · 빈 바닥에 내리거나 매입소에 납품하세요")
	if text=="" or game.pickup_target!=null: return
	var w = minf(560,h.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+40)
	h.draw_style_box(h.panel,Rect2(640-w/2,446,w,36))
	h.fit_caption(658-w/2,470,w-36,text,"91efd1",17)
