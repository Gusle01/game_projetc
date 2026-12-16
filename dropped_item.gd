extends RigidBody3D

var kind: int

func setup(id,visual,pos):
	kind = id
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
	shape.shape.radius = 0.19
	add_child(shape)
	visual.position = Vector3.ZERO
	add_child(visual)

func state():
	return [kind,transform,linear_velocity,angular_velocity]

func restore(data):
	transform = data[1]
	linear_velocity = data[2]
	angular_velocity = data[3]
