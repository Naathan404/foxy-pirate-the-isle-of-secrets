@tool
extends RefCounted
## Shapes the stacked coil: how high each ring rests, how it compresses, and how it flies.

const INNER_RADIUS_METERS := 2.10
# Each ring leans on the outer one below it, so the coil is a wide, low mound. Together the
# two distances must stay near one body thickness (1.72 m), or the rings sink into each other.
const RING_SPACING_METERS := 1.45
const RISE_PER_TURN_METERS := 0.92
const FULL_TURNS := 2.10
const FULL_HEIGHT_METERS := FULL_TURNS * RISE_PER_TURN_METERS
const FIRST_RING_CLIMB_START := 0.30
# Slope of the head as it climbs onto its own body or slides down from it.
const CLIMB_SLOPE := 0.45
# Half a turn left on top of the tail no longer looks like a coil.
const UNCOILED_HEIGHT_METERS := RISE_PER_TURN_METERS * 0.5
# With this much left the body reads as a loose loop, so the next skill may start.
const LOOSE_HEIGHT_METERS := RISE_PER_TURN_METERS * 1.5
const FRONT_CLEARANCE_METERS := 0.32
const FRONT_CLEARANCE_LENGTH := 3.8

const CHARGE_SQUASH_RATIO := 0.58
const CHARGE_SQUASH_START := 0.70
const CHARGE_SQUASH_END := 0.94
const CHARGE_TREMBLE_RATIO := 0.02
const CHARGE_TREMBLE_RADIANS := 260.0
const LANDING_SQUASH := 0.42
const LANDING_DAMPING_PER_SECOND := 1.4
# Compressed again after 0.38 s, exactly when a chained leap takes off.
const LANDING_BOUNCES_PER_SECOND := 3.29
const REBOUND_PROGRESS := 0.16
const REBOUND_OVERSHOOT := 0.30

# One stomp: the pressed coil springs up, hangs for a moment, and drops. It touches the ground
# at this share of the move and is pressed down again, ready for the next one.
const STOMP_CONTACT := 0.80
const STOMP_RELEASE := 0.22
const STOMP_APEX := 0.52
const STOMP_LIFT_METERS := 3.0
const STOMP_STRETCH := 0.22
const STOMP_TAIL_DELAY := 0.05
const FLIGHT_HEIGHT_METERS := 23.5
const FLIGHT_TAIL_DELAY := 0.22
const FLIGHT_AXIS_POINTS := 60


static func charge_scale(progress: float) -> float:
	## Presses the coil down, then holds it trembling just before the release.
	var squash := lerpf(
		1.0, CHARGE_SQUASH_RATIO, smoothstep(CHARGE_SQUASH_START, CHARGE_SQUASH_END, progress)
	)
	var tension := smoothstep(CHARGE_SQUASH_END - 0.1, 1.0, progress)
	return squash + sin(progress * CHARGE_TREMBLE_RADIANS) * CHARGE_TREMBLE_RATIO * tension


static func landing_scale(seconds: float) -> float:
	var swing := sin(TAU * LANDING_BOUNCES_PER_SECOND * seconds)
	return 1.0 - LANDING_SQUASH * exp(-LANDING_DAMPING_PER_SECOND * seconds) * swing


static func stomp_scale(progress: float) -> float:
	## Starts and ends pressed down, and stretches on the way up.
	if progress >= STOMP_CONTACT:
		return lerpf(
			1.0, CHARGE_SQUASH_RATIO, smoothstep(STOMP_CONTACT, 1.0, progress)
		)
	var stretch := STOMP_STRETCH * sin(PI * clampf(progress / STOMP_CONTACT, 0.0, 1.0))
	return lerpf(CHARGE_SQUASH_RATIO, 1.0, smoothstep(0.0, STOMP_RELEASE, progress)) + stretch


static func stomp_lift(progress: float, fraction: float) -> float:
	## Height above the ground. The tail leaves last, but the whole coil lands at once.
	var start := STOMP_RELEASE * 0.5 + fraction * STOMP_TAIL_DELAY
	if progress <= start or progress >= STOMP_CONTACT:
		return 0.0
	if progress < STOMP_APEX:
		var rise := (progress - start) / (STOMP_APEX - start)
		return STOMP_LIFT_METERS * smoothstep(0.0, 1.0, rise)
	var fall := (progress - STOMP_APEX) / (STOMP_CONTACT - STOMP_APEX)
	return STOMP_LIFT_METERS * (1.0 - fall * fall)


static func stack_height(turns: float) -> float:
	## The first ring stays on the ground until it has to climb over its own start.
	if turns < 1.0:
		return RISE_PER_TURN_METERS * smoothstep(FIRST_RING_CLIMB_START, 1.0, turns)
	return RISE_PER_TURN_METERS * turns


static func rest_y(
	index: int, ground_y: float, radii: PackedFloat32Array, clearance: float, spacing: float
) -> float:
	var front := 1.0 - smoothstep(0.0, FRONT_CLEARANCE_LENGTH, float(index) * spacing)
	var radius := radii[mini(index, radii.size() - 1)]
	return ground_y + clearance + radius + FRONT_CLEARANCE_METERS * front


static func wind(
	head: Vector3, outward: Vector3, radii: PackedFloat32Array,
	clearance: float, spacing: float, count: int
) -> PackedVector3Array:
	## A finished coil with the head on top and the tail in the outer ring.
	var radius := INNER_RADIUS_METERS
	var start_angle := atan2(outward.z, outward.x)
	var angle := start_angle
	var center := head - outward * radius
	var guide := PackedVector3Array()
	for i: int in range(count):
		var point := center + Vector3(cos(angle), 0.0, sin(angle)) * radius
		var turns_below := maxf(0.0, FULL_TURNS - (angle - start_angle) / TAU)
		point.y = rest_y(i, head.y, radii, clearance, spacing) + stack_height(turns_below)
		guide.append(point)
		angle += spacing / radius
		radius += spacing * RING_SPACING_METERS / (TAU * radius)
	return guide


static func fly(
	coil: PackedVector3Array, launch: Vector3, landing: Vector3, progress: float,
	radii: PackedFloat32Array, clearance: float, spacing: float, launch_scale: float
) -> PackedVector3Array:
	## The head leaves first and pulls the rings after it. A compressed coil overshoots its
	## resting height on the way up and has its full height back before it lands.
	var release := smoothstep(0.0, REBOUND_PROGRESS, progress)
	var recoil := sin(PI * clampf(progress / (REBOUND_PROGRESS * 2.0), 0.0, 1.0))
	var height := lerpf(1.0, 1.0 / launch_scale, release)
	height += recoil * REBOUND_OVERSHOOT * (1.0 - launch_scale)
	var axis := Vector3.ZERO
	var axis_count := mini(FLIGHT_AXIS_POINTS, coil.size())
	for i: int in range(axis_count):
		axis += coil[i] / float(axis_count)
	var shift := landing - launch
	coil = coil.duplicate()
	var guide := coil.duplicate()
	_continue_ring(coil, radii.size(), axis, spacing)
	for i: int in range(guide.size()):
		var delay := float(i) / float(guide.size() - 1) * FLIGHT_TAIL_DELAY
		var t := clampf((progress - delay) / (1.0 - delay), 0.0, 1.0)
		var rise := sin(t * PI)
		var glide := smoothstep(0.15, 0.78, t)
		var rest := rest_y(i, launch.y, radii, clearance, spacing)
		guide[i] = Vector3(
			coil[i].x + shift.x * glide,
			rest + maxf(0.0, coil[i].y - rest) * height + rise * FLIGHT_HEIGHT_METERS,
			coil[i].z + shift.z * glide
		)
	return guide


static func _continue_ring(
	coil: PackedVector3Array, body_count: int, axis: Vector3, spacing: float
) -> void:
	## Behind the tip lies the old route, which may turn back on itself. A ring drawn in is
	## shorter than the body, so the tip reaches that part. Let it run on around the coil.
	if coil.size() <= body_count:
		return
	var end := coil[body_count - 1]
	var arm := Vector3(end.x - axis.x, 0.0, end.z - axis.z)
	var link := end - coil[body_count - 2]
	var turn := spacing / maxf(arm.length(), INNER_RADIUS_METERS)
	turn *= 1.0 if arm.cross(link).y >= 0.0 else -1.0
	for i: int in range(body_count, coil.size()):
		arm = arm.rotated(Vector3.UP, turn)
		coil[i] = Vector3(axis.x + arm.x, end.y, axis.z + arm.z)
