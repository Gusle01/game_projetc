extends RigidBody3D

var kind: int
var grade = 0
var pickup_key
enum { NORMAL, CHIPPED, INTACT }
var cut = NORMAL
var brushed = 0.0
var model

# Outer dimensions include the host rock. Assays retain the mass of the lot.
func size_factor():
	return [1.0,0.89,1.12][cut]

func clean_to(value):
	brushed = clampf(value,0.0,1.0)
	for part in [model]+model.get_children():
		if part.material_override is ShaderMaterial:
			part.set_instance_shader_parameter("brushed",brushed)

func setup(id,visual,pos):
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
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.19*visual.scale.x
	add_child(shape)
	visual.position = Vector3.ZERO
	add_child(visual)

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
	return [kind,transform,linear_velocity,angular_velocity,grade,cut,brushed]

func restore(data):
	transform = data[1]
	linear_velocity = data[2]
	angular_velocity = data[3]
	if data.size()>6 and data[6]>0: clean_to(data[6])
