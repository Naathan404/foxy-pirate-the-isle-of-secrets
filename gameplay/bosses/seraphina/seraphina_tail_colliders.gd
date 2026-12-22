extends RefCounted
## Fits movement blockers to the same rendered spans. The blockers are upright walls: a round
## one would press Foxy through the ground from above, or throw them up from below.

const EXTRA_RADIUS_METERS := 0.23
# Far taller than Foxy, so the shortest way out of a blocker is always sideways.
const WALL_HALF_HEIGHT_METERS := 6.0
const WALL_ARC_POINTS := 5
const WALK_UNDER_CLEARANCE_METERS := 1.75
const HURTBOX_START_SEGMENT := 12
const HURTBOX_STEP := 8
const HURTBOX_EXTRA_RADIUS_METERS := 0.32


class BodyHitProxy extends Node:
	var owner_chain: Node

	func receive_damage(damage: DamageContext) -> float:
		if (
			damage == null
			or damage.source_team != CombatTeams.PLAYER
			or not is_instance_valid(owner_chain)
		):
			return 0.0
		var cb: Callable = owner_chain.get("body_hit_callback")
		if not cb.is_valid():
			return 0.0
		var points: PackedVector3Array = owner_chain.call("get_segment_world_positions")
		if points.size() <= HURTBOX_START_SEGMENT:
			return 0.0
		var hit_origin := damage.origin
		if hit_origin.is_zero_approx():
			hit_origin = (
				(damage.source as Node3D).global_position
				if damage.source is Node3D
				else points[HURTBOX_START_SEGMENT]
			)
		var best_idx := HURTBOX_START_SEGMENT
		var best_dist_sq := INF
		for i: int in range(HURTBOX_START_SEGMENT, points.size()):
			var d_sq := points[i].distance_squared_to(hit_origin)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_idx = i
		return float(cb.call(damage, points[best_idx], best_idx))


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
	shape.shape = _build_wall(radius + EXTRA_RADIUS_METERS, spacing * step * 0.5)
	body.add_child(shape)
	owner.add_child(body)
	bodies.append(body)
	shapes.append(shape)


static func _build_wall(radius: float, half_length: float) -> ConvexPolygonShape3D:
	## Seen from above it is a capsule along the X axis.
	var corners := PackedVector3Array()
	for end: float in [1.0, -1.0]:
		for i: int in range(WALL_ARC_POINTS):
			var angle := PI * (float(i) / float(WALL_ARC_POINTS - 1) - 0.5)
			var x := end * (half_length + cos(angle) * radius)
			for height: float in [-WALL_HALF_HEIGHT_METERS, WALL_HALF_HEIGHT_METERS]:
				corners.append(Vector3(x, height, sin(angle) * radius))
	var wall := ConvexPolygonShape3D.new()
	wall.points = corners
	return wall


static func sync(
	bodies: Array[AnimatableBody3D], shapes: Array[CollisionShape3D],
	points: PackedVector3Array, radii: PackedFloat32Array, ground_y: float, facing: Vector3,
	enabled: bool, airborne: bool, step: int
) -> void:
	for collider_index: int in range(bodies.size()):
		var center := collider_index * step
		var body := bodies[collider_index]
		var shape := shapes[collider_index]
		var half_step := step >> 1
		var before := points[maxi(center - half_step, 0)]
		var after := points[mini(center + half_step, points.size() - 1)]
		var belly := minf(before.y, after.y) - radii[center] - EXTRA_RADIUS_METERS
		shape.disabled = (
			not enabled or airborne or belly > ground_y + WALK_UNDER_CLEARANCE_METERS
			or maxf(before.y, after.y) < ground_y
		)
		var along := Vector3(after.x - before.x, 0.0, after.z - before.z)
		if along.length_squared() < 0.001:
			along = Vector3(facing.x, 0.0, facing.z)
		along = Vector3.RIGHT if along.is_zero_approx() else along.normalized()
		var middle := before.lerp(after, 0.5)
		body.global_position = Vector3(middle.x, ground_y, middle.z)
		body.global_basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))


static func create_body_hurtbox(
	owner: Node3D,
	radii: PackedFloat32Array,
	spacing: float,
	shapes: Array[CollisionShape3D],
) -> HurtBox:
	var hurtbox := HurtBox.new()
	hurtbox.name = "TailBodyHurtBox"
	hurtbox.team = CombatTeams.ENEMY
	hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
	var proxy := BodyHitProxy.new()
	proxy.name = "BodyHitProxy"
	proxy.owner_chain = owner
	hurtbox.add_child(proxy)
	hurtbox.actor = proxy
	for i: int in range(HURTBOX_START_SEGMENT, radii.size(), HURTBOX_STEP):
		var shape := CollisionShape3D.new()
		shape.name = "BodyHurt%03d" % i
		var capsule := CapsuleShape3D.new()
		capsule.radius = radii[i] + HURTBOX_EXTRA_RADIUS_METERS
		capsule.height = spacing * HURTBOX_STEP + capsule.radius * 2.0
		shape.shape = capsule
		shape.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		hurtbox.add_child(shape)
		shapes.append(shape)
	owner.add_child(hurtbox)
	return hurtbox


static func sync_body_hurtbox(
	hurtbox: HurtBox,
	shapes: Array[CollisionShape3D],
	points: PackedVector3Array,
	ground_y: float,
	facing: Vector3,
	enabled: bool,
	airborne: bool,
) -> void:
	if not is_instance_valid(hurtbox):
		return
	var active := enabled and not airborne
	hurtbox.enabled = active
	hurtbox.monitorable = active
	var half_step := HURTBOX_STEP >> 1
	for idx: int in range(shapes.size()):
		var shape := shapes[idx]
		var center := HURTBOX_START_SEGMENT + idx * HURTBOX_STEP
		var before := points[maxi(center - half_step, 0)]
		var after := points[mini(center + half_step, points.size() - 1)]
		var capsule := shape.shape as CapsuleShape3D
		var belly := minf(before.y, after.y) - capsule.radius
		shape.disabled = (
			not active or belly > ground_y + WALK_UNDER_CLEARANCE_METERS
			or maxf(before.y, after.y) < ground_y
		)
		var tangent := (after - before).normalized()
		if tangent.length_squared() < 0.001:
			tangent = facing
		var reference := Vector3.UP if absf(tangent.y) < 0.9 else Vector3.RIGHT
		var side := tangent.cross(reference).normalized()
		shape.global_position = before.lerp(after, 0.5)
		shape.global_basis = Basis(tangent, side.cross(tangent), side)
