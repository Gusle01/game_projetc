extends RefCounted

# Only one falling drop and one fresh splash are needed at this cadence.
var drop = MeshInstance3D.new()
var beads = []
var game
var index = 0
var wait = 0.75
var origin = Vector3.ZERO
var floor_point = Vector3.ZERO
var ripple = Vector3.ZERO
var age = 0.0
var flight = 0.0
var splash_age = -1.0
var revision = -1
var query = PhysicsRayQueryParameters3D.new()
const GRAVITY = 9.81

func setup(owner,parent):
	game = owner
	query.collision_mask = 1
	var mesh = SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("92b9bf")
	mat.roughness = 0.09
	mat.rim_enabled = true
	mat.rim = 0.65
	mesh.material = mat
	drop.mesh = mesh
	drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drop.hide()
	parent.add_child(drop)
	for i in 5:
		var bead = MeshInstance3D.new()
		bead.mesh = mesh
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bead.hide()
		parent.add_child(bead)
		beads.append(bead)

func clear():
	drop.hide()
	for bead in beads: bead.hide()
	if splash_age>=0:
		splash_age = -1.0
		game.terrain.mat.set_shader_parameter("splash",Vector4.ZERO)

func update(dt,enabled):
	if not enabled:
		if drop.visible or splash_age>=0: clear()
		return
	if dt<=0: return
	basins(dt)
	if splash_age>=0 and revision!=game.terrain.revision:
		revision = game.terrain.revision
		var support = trace(ripple+Vector3.UP*0.09,ripple+Vector3.DOWN*0.09)
		if not support or support.collider!=game.terrain: clear()
	if splash_age>=0:
		splash_age += dt
		if splash_age>=1.25:
			clear()
		else:
			mark()
	if drop.visible:
		age += dt
		var t = maxf(0.0,age-0.23)
		# A suspended bead stretches at the neck and rounds out after release.
		var neck = smoothstep(0.12,0.23,age)*(1.0-smoothstep(0.0,0.09,t))
		var stretch = 1.0+0.74*neck+0.13*sin(35*t)*exp(-4.0*t)
		var width = 0.041/sqrt(stretch)
		drop.scale = Vector3(width,0.050*stretch,width)*smoothstep(0.0,0.23,age)
		drop.global_position = origin+Vector3.DOWN*(0.018+0.5*GRAVITY*t*t)
		if t>=flight:
			drop.hide()
			# A player may have dug out the floor during the fall.
			var hit = trace(origin+Vector3.DOWN*0.035,floor_point+Vector3.DOWN*0.09)
			if hit and hit.collider==game.terrain and hit.normal.y>0.72:
				floor_point = hit.position
				ripple = floor_point
				accumulate(floor_point)
				revision = game.terrain.revision
				game.sound.drip_at(floor_point,clampf(1.2-0.21*flight,0.86,1.15))
				splash_age = 0.0
				mark()
		return
	wait -= dt
	if wait<=0:
		index += 1
		var eye = game.camera.global_position
		var offset = Vector3(sin(index*2.3)*0.94,0,-1.58-0.43*(index%4))
		wait = 1.55+0.17*(index%5) if start(eye,eye+game.player.global_basis*offset) else 0.53

func trace(a,b):
	query.from = a
	query.to = b
	return game.get_world_3d().direct_space_state.intersect_ray(query)

func start(eye,p):
	if trace(eye,p): return false
	var roof = trace(p,p+Vector3.UP*4.5)
	if not roof or roof.collider!=game.terrain or roof.normal.y> -0.54: return false
	var floor_hit = trace(p,p+Vector3.DOWN*6.0)
	if not floor_hit or floor_hit.collider!=game.terrain or floor_hit.normal.y<0.72: return false
	origin = roof.position
	floor_point = floor_hit.position
	age = 0.0
	flight = sqrt(2.0*(origin.y-floor_point.y)/GRAVITY)
	drop.global_position = origin
	drop.scale = Vector3.ONE*0.001
	drop.show()
	return true

func mark():
	for i in beads.size():
		var t = splash_age
		var rise = (0.72+0.12*i)*t-0.5*GRAVITY*t*t
		var bead = beads[i]
		bead.visible = game.graphics.quality==2 and rise>0.0
		if bead.visible:
			var angle = i*2.4+index
			bead.global_position = ripple+Vector3(0.56*t*cos(angle),rise,0.56*t*sin(angle))
			bead.scale = Vector3(0.016,0.022,0.016)
	game.terrain.mat.set_shader_parameter("splash",Vector4(ripple.x,ripple.y,ripple.z,1.25-splash_age))

# Six shallow basins near the player, represented by centre and radius.
# Merge by area, not diameter. A broken floor drains into the next shelf.
const MAX_POOLS = 6
var pools = []
var pool_revision = -1
var pool_clock = 0.0
var last_step = Vector3.INF

func publish():
	var data = PackedVector4Array()
	data.resize(MAX_POOLS)
	for i in pools.size():
		var p = pools[i]
		data[i] = Vector4(p.center.x,p.center.y,p.center.z,p.radius)
	game.terrain.mat.set_shader_parameter("puddles",data)
	game.terrain.mat.set_shader_parameter("puddle_count",pools.size())

func accumulate(point):
	for p in pools:
		if absf(p.center.y-point.y)>0.15 or p.center.distance_to(point)>p.radius+0.38: continue
		p.radius = minf(1.27,sqrt(p.radius*p.radius+0.14))
		p.life = 54.0
		publish()
		return
	if pools.size()>=MAX_POOLS:
		var oldest = pools[0]
		for p in pools:
			if p.life<oldest.life: oldest = p
		pools.erase(oldest)
	pools.append({"center":point,"radius":0.39,"life":54.0})
	publish()

# Only the most recent wet cut feeds a spring. Re-trace each pulse
# because a later swing may have removed the shelf beneath it.
var source = Vector3.ZERO
var pulses = 0
var next_pulse = 0.0
var film_time = 0.0

func publish_film():
	game.terrain.mat.set_shader_parameter("spring",Vector4(source.x,source.y,source.z,smoothstep(0.0,2.0,film_time)))

func expose(cells):
	for cell in cells:
		if cell.y>=-8 or game.Rules.moisture(game,cell)<0.78: continue
		source = Vector3(cell)
		pulses = 4+roundi(2.0*smoothstep(18.0,360.0,-source.y))
		film_time = 6.0
		publish_film()
		next_pulse = 0.18
		return

func flow(dt,active):
	if pulses<=0 and film_time<=0: return
	if not active or game.player.position.distance_squared_to(source)>100:
		pulses = 0
		film_time = 0.0
		publish_film()
		return
	if film_time>0:
		film_time = maxf(0.0,film_time-dt)
		if film_time<2.0: publish_film()
	if pulses<=0: return
	next_pulse -= dt
	if next_pulse>0: return
	var bed = trace(source,source+Vector3.DOWN*5)
	if not bed or bed.collider!=game.terrain or bed.normal.y<0.72:
		pulses = 0
		return
	accumulate(bed.position)
	if bed.position.y<=-18: game.building.inflow(bed.position)
	pulses -= 1
	next_pulse = 0.68
	if not game.tool.reduced:
		ripple = bed.position
		splash_age = 0
		revision = game.terrain.revision
		mark()
	game.sound.drip_at(bed.position,0.94+0.03*(pulses%3))

func mud_at(feet):
	var drag = 0.0
	for p in pools:
		if absf(feet.y-p.center.y)>0.19: continue
		var offset = feet-p.center
		var distance = Vector2(offset.x,offset.z).length()
		drag = maxf(drag,1.0-smoothstep(p.radius*0.62,p.radius,distance))
	return drag

func basins(dt):
	if pools.is_empty(): return
	pool_clock += dt
	var changed = pool_revision!=game.terrain.revision
	if pool_clock<0.18 and not changed: return
	pool_revision = game.terrain.revision
	var feet = game.player.global_position
	var dirty = false
	for i in range(pools.size()-1,-1,-1):
		var p = pools[i]
		p.life -= pool_clock
		if p.life<=0 or feet.distance_squared_to(p.center)>225:
			pools.remove_at(i)
			dirty = true
			continue
		if changed:
			var bed = trace(p.center+Vector3.UP*0.19,p.center+Vector3.DOWN*5)
			if not bed or bed.collider!=game.terrain or bed.normal.y<0.72:
				pools.remove_at(i)
				dirty = true
				continue
			if bed.position.y<p.center.y-0.18:
				p.radius *= 0.71
				p.life *= 0.72
			p.center = bed.position
			dirty = true
		if p.life<12.0:
			p.radius = maxf(0.01,p.radius*p.life/(p.life+pool_clock))
			dirty = true
		if feet.distance_to(p.center)<p.radius and absf(feet.y-p.center.y)<0.16 and feet.distance_to(last_step)>0.68:
			last_step = feet
			ripple = feet
			splash_age = 0.0
			revision = pool_revision
			game.sound.drip_at(feet,0.76)
			mark()
	pool_clock = 0.0
	if dirty: publish()
