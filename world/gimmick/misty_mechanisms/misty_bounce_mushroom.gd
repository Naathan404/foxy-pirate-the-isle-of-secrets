class_name MistyBounceMushroom
extends Node3D
## A taut-capped mushroom by the water (Misty rooms 16, 28, 34, 39, 42). Foxy stepping on its cap
## is flung along a fixed arc to `landing` (another mushroom or the far bank), over water she
## cannot walk.
## Nothing can hit her in flight. Enemies do not use it.

const CAP_RADIUS_METERS := 0.9
const SQUASH_SECONDS := 0.12
const SQUASH_SCALE := Vector3(1.25, 0.7, 1.25)
const LANDING_RING_METERS := 1.6
const LANDING_RING_HEIGHT_METERS := 0.075
## After landing Foxy must step off the cap before it can fling her again.
const REARM_METERS := 1.2

## Where Foxy lands, relative to this mushroom.
@export var landing := Vector3(0.0, 0.0, -6.0)
@export_range(0.2, 3.0, 0.05, "suffix:s") var flight_seconds: float = 0.8
## The cap pressed flat as it throws Foxy. Same frame as the art on `Visual`.
@export var pressed_texture: Texture2D
@export_range(0.0, 10.0, 0.1, "suffix:m") var arc_height_meters: float = 3.0

var _armed := true
## While above 0 the mushroom stays disarmed whatever the distance: Foxy is still in the air.
var _hold_seconds := 0.0
var _flying := false
var _visual: Node3D
var _cap_texture: Texture2D
var _landing_ring: Sprite3D

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Node3D
	if _visual is Sprite3D:
		_cap_texture = (_visual as Sprite3D).texture
	_build_landing_ring()


func _physics_process(delta: float) -> void:
	if _flying:
		return
	if _hold_seconds > 0.0:
		_hold_seconds -= delta
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.dead:
		return
	# Another mushroom is flinging her over this one.
	if not player.is_physics_processing():
		return
	var offset := player.global_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	_landing_ring.visible = distance <= 5.0
	if not _armed:
		_armed = distance > REARM_METERS
		return
	if distance <= CAP_RADIUS_METERS:
		_fling(player)


func landing_point() -> Vector3:
	return global_position + global_transform.basis * landing


func _build_landing_ring() -> void:
	_landing_ring = GimmickCue.make_ring(LANDING_RING_METERS)
	_landing_ring.modulate = GimmickCue.STEP_COLOR
	_landing_ring.position = landing + Vector3.UP * LANDING_RING_HEIGHT_METERS
	_landing_ring.visible = false
	add_child(_landing_ring)


func _fling(player: Player) -> void:
	_flying = true
	_cue.count_use()
	_armed = false
	if _visual is Sprite3D and pressed_texture != null:
		(_visual as Sprite3D).texture = pressed_texture
		var release := create_tween()
		release.tween_interval(SQUASH_SECONDS * 2.0)
		release.tween_property(_visual, "texture", _cap_texture, 0.0)
	elif _visual != null:
		var squash := create_tween()
		squash.tween_property(_visual, "scale", SQUASH_SCALE, SQUASH_SECONDS)
		squash.tween_property(_visual, "scale", Vector3.ONE, SQUASH_SECONDS)
	var start := player.global_position
	var end := landing_point()
	end.y = start.y
	# A mushroom by the landing spot must not fling her on before she has stepped off it.
	for node: Node in get_tree().get_nodes_in_group(&"misty_bounce_mushroom"):
		var other := node as MistyBounceMushroom
		if (
			other != null
			and other != self
			and other.global_position.distance_to(end) <= REARM_METERS
		):
			other.disarm(flight_seconds)
	# Foxy's own movement and the island walls stay out of the flight.
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.set("_post_hit_invulnerability_remaining", flight_seconds + 0.2)
	var flight := create_tween()
	flight.tween_method(
		func(t: float) -> void:
			var point := start.lerp(end, t)
			point.y += sin(t * PI) * arc_height_meters
			player.global_position = point,
		0.0,
		1.0,
		flight_seconds
	)
	await flight.finished
	if is_instance_valid(player):
		player.global_position = end
		player.set_physics_process(true)
	_flying = false


## Stays off for `seconds`, then until Foxy steps more than REARM_METERS away.
func disarm(seconds: float = 0.0) -> void:
	_armed = false
	_hold_seconds = maxf(_hold_seconds, seconds)


func _enter_tree() -> void:
	add_to_group(&"misty_bounce_mushroom")
