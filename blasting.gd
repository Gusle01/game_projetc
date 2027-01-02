extends Node3D

const Loc = preload("res://locales.gd")

const PRICE = 180
const RADIUS = 3.2
const RANGE = 7.0
const MAX_DEBRIS = 42
var game
var stock = 0
var armed = false
var pending = false
var ready_to_fire = false
var status = ""
var cracking = false
var debris = Node3D.new()

func _ready():
	game = get_parent()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(debris)

func bundle_cost(batches):
	return game.store_cost(1,PRICE,batches)

func buy(batches=1):
	if batches not in game.SHOP_BATCHES: return
	if game.menu.shop!=1 or not game.pay(bundle_cost(batches)): return
	stock += batches
	game.sound.play("sale")
	game.menu.refresh()
	game.menu.info.text = game.keys.text(Loc.t("폭약 %d개 보유   ·   지하에서 X로 범위 확인") % stock)
	game.SaveData.write(game)

func toggle():
	if armed:
		cancel()
		return
	if stock<=0:
		game.message(Loc.t("폭약이 없어요   ·   철물점에서 구입하세요"))
		return
	if game.lodge.inside or game.player.position.y>=0:
		game.message(Loc.t("폭약은 지하에서만 사용할 수 있어요"))
		return
	armed = true
	game.block_mouse = game.keys.down(game.keys.DIG)
	clear_cracks()

func cancel():
	game.strike.cancel(game)
	if armed:
		game.terrain.mat.set_shader_parameter("blast_radius",0.0)
	armed = false
	pending = false
	ready_to_fire = false

func clear_cracks():
	if cracking:
		game.terrain.mat.set_shader_parameter("fracture",0.0)
		cracking = false

func trace(reach):
	var eye = game.camera.global_position
	var ray = PhysicsRayQueryParameters3D.create(eye,eye-game.camera.global_basis.z*reach,1)
	var result = game.get_world_3d().direct_space_state.intersect_ray(ray)
	return result if result and result.collider==game.terrain else {}

func cracks(point,normal,amount):
	game.terrain.mat.set_shader_parameter("aim",point)
	game.terrain.mat.set_shader_parameter("face_normal",normal)
	game.terrain.mat.set_shader_parameter("fracture",amount)
	cracking = true

func tick():
	var fire = pending
	pending = false
	var hit = trace(RANGE)
	var point = Vector3.ZERO
	status = ""
	if not hit: status = Loc.t("7m 안의 지형을 조준하세요")
	else:
		point = hit.position-hit.normal*0.35
		var cell = Vector3i(point.round())
		if point.y> -3.5 or game.player.position.y>=0: status = Loc.t("지하 4m 아래를 조준하세요")
		elif abs(cell.x)>6 or abs(cell.z)>6 or cell.y< -game.terrain.LIMIT: status = Loc.t("채굴 구역 밖이에요")
		elif game.sites.indoors() or game.terrain.protected_cells.has(cell): status = Loc.t("보호 구역이에요")
		elif game.terrain.solid(cell) and game.Rules.required(game.terrain,cell)>game.Rules.STONE:
			status = Loc.t("발파 불가 · 단단한 광맥은 도구로 채굴하세요")
		elif game.cooldown>0 or game.release_to_dig or game.block_mouse: status = Loc.t("잠시 기다려 주세요")
	ready_to_fire = status.is_empty()
	game.terrain.mat.set_shader_parameter("aim",point)
	game.terrain.mat.set_shader_parameter("blast_radius",RADIUS if ready_to_fire else 0.0)
	if fire and ready_to_fire and stock>0:
		game.block_mouse = true
		game.dig(point,hit.normal,true)

func detonate(point,normal,removed):
	game.guide.strike_interval = 0.0
	stock -= 1
	cancel()
	game.sound.play("blast")
	game.message(Loc.t("발파 완료   ·   %d칸 채굴   ·   남은 폭약 %d개") % [removed.size(),stock])
	for body in game.deposits.loose.values():
		var offset = body.position-point
		if offset.length()>RADIUS: continue
		body.sleeping = false
		body.apply_central_impulse((offset.normalized()+Vector3.UP*0.6)*2.6)
	if game.tool.reduced or DisplayServer.get_name()=="headless": return
	var origin = point+normal*0.5
	game.mining.spray(origin,normal,3,Color("df9854"),40,6.8,true,false)
	game.mining.spray(origin,normal,2,Color("ffe391"),26,7.5,true,true)
	var flash = OmniLight3D.new()
	add_child(flash)
	flash.position = origin
	flash.omni_range = 6
	flash.light_color = Color("ff9139")
	flash.light_energy = 4.5
	var fade = flash.create_tween()
	fade.tween_property(flash,"light_energy",0.0,0.32)
	fade.tween_callback(flash.queue_free)

func collapse(cells):
	if cells.is_empty(): return
	game.sound.play("gravel")
	for p in cells:
		if debris.get_child_count()>=MAX_DEBRIS: break
		var sand = game.terrain.bed(p.y)==game.terrain.SAND
		var tint = "daaf6b" if sand else "908883"
		for i in (1 if game.tool.reduced else 3):
			if debris.get_child_count()>=MAX_DEBRIS: break
			var body = RigidBody3D.new()
			body.collision_layer = 0
			body.collision_mask = 1
			body.gravity_scale = 18.0/ProjectSettings.get_setting("physics/3d/default_gravity")
			body.position = Vector3(p)+Vector3(0.25*(i-1),-0.24,0.16*sin(p.x+i))
			body.angular_velocity = Vector3(2+i,4,2-i)
			body.linear_velocity = Vector3((i-1)*0.74,-0.32,0.55*sin(p.x*2+p.z+i))
			body.continuous_cd = true
			body.physics_material_override = PhysicsMaterial.new()
			body.physics_material_override.bounce = 0.09 if sand else 0.24
			body.physics_material_override.friction = 0.86 if sand else 0.65
			var shape = CollisionShape3D.new()
			shape.shape = SphereShape3D.new()
			shape.shape.radius = 0.11 if sand else 0.16
			body.add_child(shape)
			debris.add_child(body)
			var mesh = MeshInstance3D.new()
			mesh.mesh = game.mining.shard(3 if sand else 5)
			mesh.scale = Vector3.ONE*shape.shape.radius*15.0
			mesh.material_override = preload("res://finishes.gd").aged(tint,false)
			body.add_child(mesh)
			var fade = body.create_tween()
			mesh.visibility_range_begin = 0.38
			fade.tween_interval(0.85)
			fade.tween_property(mesh,"scale",Vector3.ONE*0.01,0.35)
			fade.tween_callback(body.queue_free)
