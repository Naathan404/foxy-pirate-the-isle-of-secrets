class_name SeraphinaRingBody
extends RefCounted
## A temporary, anchored body pose used only while the thorn ring is cast.

const FORM_END := 0.20
const RETRACT_START := 0.70
const BODY_CIRCLE_TURNS := 1.55
const BODY_WAVE_CYCLES := 2.0
const BODY_WAVE_AMPLITUDE_METERS := 2.4
const BODY_WAVE_TRAVEL_CYCLES := 0.7
const THRUST_START := 0.56
const THRUST_END := 0.80
const THRUST_DISTANCE_METERS := 2.8
const ANCHOR_BLEND_START := 0.86
const POSE_SPEED_METERS_PER_SECOND := 28.0

var _initial := PackedVector3Array()
var _center := Vector3.ZERO
var _radius := 0.0
var _direction := 1.0


func begin(points: PackedVector3Array, center: Vector3, radius: float, direction: float) -> void:
	_initial = points.duplicate()
	_center = center
	_radius = radius
	_direction = 1.0 if direction >= 0.0 else -1.0


func advance(
	points: PackedVector3Array, head: Vector3, progress: float, delta: float
) -> PackedVector3Array:
	if points.size() != _initial.size() or points.size() < 2:
		return points
	var result := points.duplicate()
	var head_angle := atan2(head.z - _center.z, head.x - _center.x)
	var form := smoothstep(0.0, FORM_END, progress)
	var retract := smoothstep(RETRACT_START, 1.0, progress)
	var sweep := TAU * BODY_CIRCLE_TURNS * smoothstep(0.0, RETRACT_START, progress)
	sweep *= 1.0 - retract
	var thrust_phase := clampf((progress - THRUST_START) / (THRUST_END - THRUST_START), 0.0, 1.0)
	var thrust := sin(thrust_phase * PI) * THRUST_DISTANCE_METERS
	var head_radius := Vector2(head.x - _center.x, head.z - _center.z).length()
	var tip := _initial[_initial.size() - 1]
	for i: int in range(1, points.size() - 1):
		var fraction := float(i) / float(points.size() - 1)
		var angle := head_angle - _direction * sweep * fraction
		var radius := lerpf(head_radius, _radius, fraction)
		var wave_phase := TAU * (BODY_WAVE_CYCLES * fraction - BODY_WAVE_TRAVEL_CYCLES * progress)
		radius += sin(wave_phase) * sin(fraction * PI) * BODY_WAVE_AMPLITUDE_METERS * form
		radius -= thrust * sin(fraction * PI)
		var goal := Vector3(
			_center.x + cos(angle) * radius, _initial[i].y,
			_center.z + sin(angle) * radius
		)
		goal = goal.lerp(tip, smoothstep(ANCHOR_BLEND_START, 1.0, fraction))
		goal = _initial[i].lerp(goal, form * (1.0 - retract))
		result[i] = points[i].move_toward(goal, POSE_SPEED_METERS_PER_SECOND * delta)
	result[0] = Vector3(head.x, points[0].y, head.z)
	result[result.size() - 1] = tip
	return result
