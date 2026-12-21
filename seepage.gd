extends RefCounted

# Only one falling drop and one fresh splash are needed at this cadence.
var drop = MeshInstance3D.new()
var game
var index = 0
var wait = 0.75
var origin = Vector3.ZERO
var floor_point = Vector3.ZERO
var age = 0.0
var flight = 0.0
var splash_age = -1.0
var revision = -1
const GRAVITY = 9.81

func setup(owner,parent):
	game = owner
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

func clear():
	drop.hide()
	if splash_age>=0:
		splash_age = -1.0
		game.terrain.mat.set_shader_parameter("splash",Vector4.ZERO)

func update(dt,enabled):
	if not enabled:
		if drop.visible or splash_age>=0: clear()
		return
	if dt<=0: return
	if splash_age>=0 and revision!=game.terrain.revision:
		revision = game.terrain.revision
		var support = trace(floor_point+Vector3.UP*0.09,floor_point+Vector3.DOWN*0.09)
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
		drop.scale = Vector3(0.037,0.053+0.052*t,0.037)*smoothstep(0.0,0.23,age)
		drop.global_position = origin+Vector3.DOWN*(0.018+0.5*GRAVITY*t*t)
		if t>=flight:
			drop.hide()
			# A player may have dug out the floor during the fall.
			var hit = trace(origin+Vector3.DOWN*0.035,floor_point+Vector3.DOWN*0.09)
			if hit and hit.collider==game.terrain and hit.normal.y>0.72:
				floor_point = hit.position
				revision = game.terrain.revision
				game.sound.players.drip.pitch_scale = clampf(1.2-0.21*flight,0.86,1.15)
				game.sound.play("drip")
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
	return game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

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
	game.terrain.mat.set_shader_parameter("splash",Vector4(floor_point.x,floor_point.y,floor_point.z,1.25-splash_age))
