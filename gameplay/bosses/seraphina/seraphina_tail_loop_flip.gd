class_name SeraphinaTailLoopFlip
extends RefCounted
## Lifts one small self-crossing at a time by rotating its upper arc.

const FIRST_FREE_JOINT := 5
const MIN_LOOP_GAP := 20
const MAX_LOOP_GAP := 64
const ARC_RADIUS_JOINTS := 24
const SCAN_INTERVAL_SECONDS := 0.25
const FLIP_DURATION_SECONDS := 1.0
const COOLDOWN_SECONDS := 0.6
const MAX_CROSSING_HEIGHT_DIFFERENCE_METERS := 0.25
const MAX_FLIP_SPEED_METERS_PER_SECOND := 0.45
const FLIP_ANGULAR_SPEED_RADIANS_PER_SECOND := 0.45
const MIN_CROSS_PRODUCT := 0.0001

var _scan_wait := 0.0
var _remaining := 0.0
var _arc_first := -1
var _arc_last := -1
var _arc_center := -1


func reset() -> void:
	_scan_wait = 0.0
	_remaining = 0.0
	_arc_first = -1
	_arc_last = -1
	_arc_center = -1


func advance(points: PackedVector3Array, delta: float) -> PackedVector3Array:
	if delta <= 0.0 or points.size() < MIN_LOOP_GAP + FIRST_FREE_JOINT + 2:
		return points
	if _remaining <= 0.0:
		_scan_wait -= delta
		if _scan_wait > 0.0:
			return points
		_scan_wait = SCAN_INTERVAL_SECONDS
		if not _find_crossing(points):
			return points
		_remaining = FLIP_DURATION_SECONDS
	_remaining = maxf(0.0, _remaining - delta)
	if _remaining <= 0.0:
		_scan_wait = COOLDOWN_SECONDS
	if _arc_last >= points.size() or _arc_first < FIRST_FREE_JOINT:
		_remaining = 0.0
		return points
	var pivot := points[_arc_first]
	var radial := points[_arc_center] - pivot
	radial.y = 0.0
	if radial.length_squared() < MIN_CROSS_PRODUCT:
		return points
	radial = radial.normalized()
	var axis := Vector3(-radial.z, 0.0, radial.x)
	var result := points.duplicate()
	for i: int in range(_arc_first + 1, _arc_last):
		var progress := float(i - _arc_first) / float(_arc_last - _arc_first)
		var angle := FLIP_ANGULAR_SPEED_RADIANS_PER_SECOND * delta * sin(progress * PI)
		var rotated := pivot + Basis(axis, angle) * (points[i] - pivot)
		result[i] += (rotated - points[i]).limit_length(MAX_FLIP_SPEED_METERS_PER_SECOND * delta)
	return result


func _find_crossing(points: PackedVector3Array) -> bool:
	for gap: int in range(MIN_LOOP_GAP, MAX_LOOP_GAP + 1):
		for first: int in range(FIRST_FREE_JOINT, points.size() - gap - 1):
			var second := first + gap
			var a := Vector2(points[first].x, points[first].z)
			var b := Vector2(points[first + 1].x, points[first + 1].z)
			var c := Vector2(points[second].x, points[second].z)
			var d := Vector2(points[second + 1].x, points[second + 1].z)
			var ab := b - a
			var cd := d - c
			var determinant := ab.cross(cd)
			if absf(determinant) < MIN_CROSS_PRODUCT:
				continue
			var along_ab := (c - a).cross(cd) / determinant
			var along_cd := (c - a).cross(ab) / determinant
			if along_ab < 0.0 or along_ab > 1.0 or along_cd < 0.0 or along_cd > 1.0:
				continue
			var height_a := lerpf(points[first].y, points[first + 1].y, along_ab)
			var height_b := lerpf(points[second].y, points[second + 1].y, along_cd)
			if absf(height_a - height_b) > MAX_CROSSING_HEIGHT_DIFFERENCE_METERS:
				continue
			_arc_center = first if height_a >= height_b else second
			_arc_first = maxi(FIRST_FREE_JOINT, _arc_center - ARC_RADIUS_JOINTS)
			_arc_last = mini(points.size() - 1, _arc_center + ARC_RADIUS_JOINTS)
			return _arc_last > _arc_first + 1
	return false
