extends RefCounted

const Loc = preload("res://locales.gd")
const BRAKE = 10.0
const TOP = 7.5
var rail
var game
var line
var crossings = []
var stops = {}
var throttle = false
var brake = false
var look = 0.0
var pitch = -0.32
var phase = 0.0
var warning = false
var holding = true
var clearance = BoxShape3D.new()

func setup(owner):
	rail = owner
	game = owner.game
	clearance.size = Vector3(0.64,0.77,0.64)

func here(route):
	return route and not route.wreck and not route.pending and not route.broken and route.direction==0 and route.load==Vector2i.ZERO and game.player.position.distance_to(route.a if route.t==0 else route.b)<1.64

func toggle():
	if line:
		if absf(line.speed)>0.12:
			game.message(Loc.t("제동 후 하차하세요"))
			return
		leave()
		return
	if rail.start!=null or rail.pushing or not game.haul.available() or game.travel.climbing>=0: return
	var route = rail.stop_at(game.player.position)
	if not here(route):
		game.message(Loc.t("역에 정차한 빈 광차가 필요해요"))
		return
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = clearance
	query.collision_mask = 1|16
	query.exclude = [game.player.get_rid()]
	for p in route.path.points:
		query.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP*1.40)
		if not rail.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
			game.message(Loc.t("탑승 공간 부족 · 천장을 높이세요"))
			return
	route.direction = 1 if route.t==0 else -1
	board(route)

func board(route):
	line = route
	line.speed = 0.0
	holding = true
	throttle = false
	brake = false
	look = 0.0
	pitch = -0.32
	phase = 0
	game.strike.cancel(game)
	game.swing = 0.0
	game.player.velocity = Vector3.ZERO
	game.tool.hide()
	game.hint.text = ""
	game.hud.interaction = ""
	game.pickup_target = null
	game.sound.play("thud")
	for other in rail.lines:
		if other!=line: crossing(other)
	follow()

func leave():
	var route = line
	line = null
	for c in crossings: c.post.queue_free()
	crossings.clear()
	stops.clear()
	if not route.wreck:
		route.speed = 0.0
		if route.t==0 or route.t==1:
			route.direction = 0
			route.safe = false
		else:
			# An unattended cart rolls to its destination under automatic control.
			route.safe = true
	game.camera.position = Vector3(0,1.52,0)
	game.camera.rotation = Vector3(-0.14,0,0)
	game.tool.show()
	game.block_mouse = true
	game.player.velocity = Vector3.ZERO
	game.sound.play("thud")

func follow():
	var path = line.path
	var distance = path.length*line.t
	var forward = path.tangent(distance)*line.direction
	game.player.position = path.position_at(distance)
	game.player.rotation.y = atan2(-forward.x,-forward.z)+look
	var shake = 0.0 if game.tool.reduced else absf(line.speed)*0.0018
	game.camera.position = Vector3(0,1.36+shake*sin(phase*TAU),0.17)
	game.camera.rotation = Vector3(pitch+asin(forward.y)*0.8,0,shake*sin(phase*PI))
	game.tool.hide()

func input_tick():
	throttle = game.keys.down(KEY_W)
	brake = game.keys.down(KEY_S) or game.keys.down(KEY_SPACE)

# Find the closest sampled pair once per crossing on boarding. Both paths
# use <= 28 cm steps and construction already rejects parallel overlaps.
func crossing(other):
	var best = 0.32*0.32
	var pair = []
	var p = line.path
	var q = other.path
	for i in p.points.size():
		for j in q.points.size():
			var dist = p.points[i].distance_squared_to(q.points[j])
			if dist<best:
				best = dist
				pair = [i,j]
	if pair.is_empty(): return
	var d = p.distances[pair[0]]
	var post = Node3D.new()
	rail.add_child(post)
	post.transform = p.frame(d)
	var foot = Vector3(0.81*line.direction,0,0.56*line.direction)
	rail.art.rod(post,foot,foot+Vector3.UP*1.35,0.044,"38434d")
	rail.art.box(post,foot+Vector3.UP*1.23,Vector3(0.22,0.46,0.16),"202733")
	var lamps = []
	for i in 2:
		var color = "ff4637" if i else "4bfaae"
		var m = rail.art.material(color)
		m.emission_enabled = true
		m.emission = Color(color)
		m.emission_energy_multiplier = 1.6
		lamps.append(rail.art.box(post,foot+Vector3.UP*(1.13+0.2*i),Vector3(0.14,0.14,0.19),color))
	crossings.append({"other":other,"d":d,"e":q.distances[pair[1]],"post":post,"lamps":lamps,"priority":0})

func signals():
	stops.clear()
	for c in crossings:
		var other = c.other
		var a = (c.d-line.t*line.path.length)*line.direction
		var b = (c.e-other.t*other.path.length)*other.direction
		if other.wreck or other.direction==0 or a< -1.85 or b< -1.85:
			c.priority = 0
		elif a>2.15 and absf(line.speed)<0.1 and not throttle:
			c.priority = -1 if b<5.0 else 0
		elif c.priority==0 and minf(a,b)<5.0:
			c.priority = 1 if a<=b else -1
		var red = c.priority==-1
		c.lamps[0].visible = not red
		c.lamps[1].visible = red
		if c.priority!=0:
			var yielding = line if red else other
			var gap = (a if red else b)-1.95
			stops[yielding.track] = minf(stops.get(yielding.track,INF),maxf(0,gap))

func limit(route,dt):
	if not stops.has(route.track): return
	var gap = stops[route.track]
	if gap<0.001: gap = 0.0
	var cap = minf(gap/dt,sqrt(2.0*BRAKE*gap))
	route.speed = route.direction*clampf(route.speed*route.direction,0,cap)

func drive(dt):
	var path = line.path
	var d = path.length*line.t
	var remaining = path.length-d if line.direction>0 else d
	var speed = maxf(0,line.speed*line.direction)
	if throttle: holding = false
	if brake or holding:
		speed = move_toward(speed,0,dt*BRAKE)
		if speed==0: holding = true
	else:
		var slope = path.tangent(d).y*line.direction
		speed = clampf(speed+dt*((6.4 if throttle else 0.0)-0.68-9.81*slope),0,TOP)
	line.speed = line.direction*minf(speed,sqrt(2*BRAKE*remaining))
	limit(line,dt)
	var travel = absf(line.speed)*dt
	var before = floori(phase)
	phase += travel/0.54
	if floori(phase)!=before:
		game.sound.players.rail_roll.pitch_scale = 0.76+absf(line.speed)*0.075
		game.sound.play("rail_roll")
	line.t = clampf(line.t+line.speed*dt/path.length,0,1)
	warning = false
	for i in 7:
		var ahead = d+line.direction*i*0.45
		var turn = path.tangent(ahead-0.34).cross(path.tangent(ahead+0.34)).y
		# Account for the speed we could reach before the curve.
		var projected = speed*speed+2.0*5.72*i*0.45 if throttle and not brake else speed*speed
		if absf(turn)*minf(TOP*TOP,maxf(projected,15.0))/0.68>8.5:
			warning = true
			break
	follow()
	rail.Incident.check_curve(rail,line,line.t*path.length)
	if line and line.wreck: leave()

func draw(h):
	var keys = game.keys
	var red = stops.has(line.track)
	var state = "정지 신호" if red else ("급커브 · 감속" if warning else ("제동" if brake or holding else "진행"))
	var tint = "ff907c" if red else ("ffc973" if warning else "81f1cf")
	h.draw_style_box(h.panel,Rect2(359,477,562,85))
	h.fit_caption(380,505,163,"%.1f km/h"%(absf(line.speed)*3.6),tint,22)
	h.fit_caption(532,505,250,Loc.t(state),tint,18)
	var left = line.path.length*((1-line.t) if line.direction>0 else line.t)
	h.fit_caption(818,505,88,"%.1f m"%left,"fff2d5",18)
	h.draw_rect(Rect2(380,514,520,4),Color("384858"))
	h.draw_rect(Rect2(380,514,520*absf(line.speed)/TOP,4),Color(tint))
	var controls = "[%s] %s     [%s / %s] %s     [%s] %s"%[keys.key(KEY_W),Loc.t("가속"),keys.key(KEY_S),keys.key(KEY_SPACE),Loc.t("제동"),keys.key(KEY_F8),Loc.t("하차")]
	h.fit_caption(380,546,520,controls,"fff2d5",16)
