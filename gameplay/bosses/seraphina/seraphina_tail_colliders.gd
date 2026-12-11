extends RefCounted
## Builds and updates the tail's non-damaging movement blockers.

const EXTRA_RADIUS_METERS := 0.10
const CENTER_HEIGHT_METERS := 0.55
const MAX_LIFT_METERS := 1.85


static func create(
	owner: Node3D, index: int, radius: float, spacing: float, step: int,
	bodies: Array[AnimatableBody3D], shapes: Array[CollisionShape3D]
) -> void:
	var body := AnimatableBody3D.new()
	body.name = "TailCollider%03d" % index
	body.sync_to_physics = false
	body.collision_layer = CombatLayers.ENEMY_BODY
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius + EXTRA_RADIUS_METERS
	capsule.height = spacing * step + capsule.radius * 2.0
	shape.shape = capsule
	shape.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	body.add_child(shape)
	owner.add_child(body)
	bodies.append(body)
	shapes.append(shape)


static func sync(
	bodies: Array[AnimatableBody3D], shapes: Array[CollisionShape3D],
	points: PackedVector3Array, ground_y: float, facing: Vector3, enabled: bool,
	airborne: bool, start_index: int, step: int, ground_height: Callable
) -> void:
	for collider_index: int in range(bodies.size()):
		var segment_index := start_index + collider_index * step
		var body := bodies[collider_index]
		var shape := shapes[collider_index]
		if not is_instance_valid(body) or not is_instance_valid(shape):
			continue
		var pos := points[segment_index]
		var min_y: float = ground_height.call(segment_index, ground_y)
		var on_ground := not airborne and pos.y <= min_y + MAX_LIFT_METERS
		shape.disabled = not enabled or not on_ground
		if shape.disabled:
			continue
		var tangent := points[segment_index - 1] - pos if segment_index > 0 else facing
		tangent.y = 0.0
		if tangent.length_squared() < 0.001:
			tangent = facing
		body.global_position = Vector3(pos.x, ground_y + CENTER_HEIGHT_METERS, pos.z)
		body.global_basis = (
			Basis(tangent.normalized(), Vector3.UP, tangent.normalized().cross(Vector3.UP))
			.orthonormalized()
		)
