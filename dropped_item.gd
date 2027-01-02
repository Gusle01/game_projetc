extends RigidBody3D

var kind: int
var grade = 0
var pickup_key
var origin_cell = null
enum { NORMAL, CHIPPED, INTACT }
var cut = NORMAL
var brushed = 0.0
var model

# Outer dimensions include the host rock. Assays retain the mass of the lot.
func size_factor():
	return [1.0,0.89,1.12][cut]

func appraisal(world):
	var assay = preload("res://assay.gd")
	if not assay.FEED.has(kind): return cut
	var tag = assay.serial(origin_cell)*assay.STRIDE+cut
	if brushed>=1: tag += 3*assay.premium(assay.sample(world,kind,grade,origin_cell),cut)
	return tag

func focus(active):
	for part in [model]+model.get_children():
		if part.material_override is ShaderMaterial:
			part.set_instance_shader_parameter("target_light",1.0 if active else 0.0)

func clean_to(value):
	brushed = clampf(value,0.0,1.0)
	for part in [model]+model.get_children():
		if part.material_override is ShaderMaterial:
			part.set_instance_shader_parameter("damage",[0.35,1.0,0.0][cut])
			part.set_instance_shader_parameter("brushed",brushed)

signal landed(point,normal,speed,kg)
var incoming = Vector3.ZERO
var next_hit = 0

func _integrate_forces(state):
	# The solver has already applied the impulse. Use the preceding approach
	# speed along the contact normal, ignoring glancing slides and resting jitter.
	var frame = Engine.get_physics_frames()
	if frame>=next_hit and incoming.length_squared()>2.25:
		var speed = 1.5
		var index = -1
		for i in state.get_contact_count():
			if state.get_contact_collider_object(i) is RigidBody3D: continue
			var approach = -incoming.dot(state.get_contact_local_normal(i))
			if approach>speed:
				speed = approach
				index = i
		if index>=0:
			next_hit = frame+ceili(0.12/state.step)
			landed.emit(state.get_contact_collider_position(index),state.get_contact_local_normal(index),speed,mass)
	incoming = state.linear_velocity

func setup(id,visual,pos,hull=null):
	kind = id
	model = visual
	position = pos
	# Layer 1 is the world, 2 is loose loot, 4 is the player.
	collision_layer = 2
	collision_mask = 3
	continuous_cd = true
	angular_damp = 2.5
	gravity_scale = 18.0 / ProjectSettings.get_setting("physics/3d/default_gravity")
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.82
	physics_material_override.bounce = 0.16
	var shape = CollisionShape3D.new()
	if hull:
		shape.shape = hull
		max_contacts_reported = 4
		physics_material_override.bounce = 0.08
	else:
		shape.shape = SphereShape3D.new()
		shape.shape.radius = 0.19*visual.scale.x
	add_child(shape)
	visual.position = Vector3.ZERO
	add_child(visual)

func use_sphere():
	var sphere = SphereShape3D.new()
	sphere.radius = 0.19*model.scale.x
	get_child(0).shape = sphere
	max_contacts_reported = 0

func add_aim_shape(mesh_shape):
	var area = Area3D.new()
	area.collision_layer = 8
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = false
	var target = CollisionShape3D.new()
	target.shape = mesh_shape
	area.add_child(target)
	add_child(area)

func state():
	return [kind,transform,linear_velocity,angular_velocity,grade,cut,brushed,origin_cell]

func restore(data):
	transform = data[1]
	linear_velocity = data[2]
	angular_velocity = data[3]
	if data.size()>6 and data[6]>0: clean_to(data[6])
