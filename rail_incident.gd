extends RefCounted

# Normal travel is constrained to the track. Transfer the same visible cart
# to a dynamic body centred on its hopper when the wheel flanges lose contact.
const CENTER = Vector3(0,0.56,0)
const Loc = preload("res://locales.gd")

static func release(rail,line,side,saved={}):
	if line.wreck!=null: return
	rail.place_car(line)
	var pose = line.car.body.global_transform
	var body = RigidBody3D.new()
	body.mass = rail.mass(line)
	body.collision_layer = 1<<12
	body.collision_mask = 1|16|(1<<12)
	body.continuous_cd = true
	body.linear_damp = 1.1
	body.angular_damp = 0.95
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(0.91,0.88,1.06)
	body.add_child(collider)
	line.track.add_child(body)
	body.global_transform = saved.get("pose",pose.translated_local(CENTER))
	line.car.body.reparent(body,false)
	line.car.body.transform = Transform3D(Basis.IDENTITY,-CENTER)
	body.linear_velocity = saved.get("velocity",-pose.basis.z*line.speed*0.52+pose.basis.x*side*1.95+Vector3.UP*1.25)
	body.angular_velocity = saved.get("spin",pose.basis.z*(-side*3.9)+pose.basis.x*0.8)
	line.wreck = body
	line.speed = 0.0
	line.wait_time = 0.0
	if saved.is_empty():
		rail.game.sound.play("thud")
		rail.game.message(Loc.t("광차 탈선 · 차량 또는 역에서 복구하세요"))

static func snapshot(line):
	var data = {"safe":line.safe,"selected":line.path==line.branch}
	if line.branch:
		data.end = line.branch.points[-1]
		data.supports = line.branch.supports
	if line.wreck:
		data.wreck = {"pose":line.wreck.global_transform,"velocity":line.wreck.linear_velocity,"spin":line.wreck.angular_velocity}
	return data

static func recover(rail,line):
	if line.broken or line.pending:
		rail.game.message(Loc.t("레일 지반 손상"))
		return
	var p = line.path.position_at(line.t*line.path.length)
	for other in rail.lines:
		if other!=line and other.car.body.global_position.distance_to(p)<rail.DIAMETER:
			rail.game.message(Loc.t("다른 광차가 지나간 뒤 복구하세요"))
			return
	line.car.body.reparent(line.track,false)
	line.wreck.queue_free()
	line.wreck = null
	line.safe = true
	rail.place_car(line)
	rail.game.sound.play("thud")
	rail.game.message(Loc.t("복구 완료 · 저속 운행 재개"))

static func check_curve(rail,line,d):
	if line.safe or absf(line.speed)<3.1: return
	var path = line.path
	var before = path.tangent(d-0.34)
	var after = path.tangent(d+0.34)
	var turn = before.cross(after).y
	var lateral = absf(turn)*line.speed*line.speed/0.68
	if lateral>11.0-0.21*rail.game.haul.units(line.load):
		release(rail,line,signf(turn))
