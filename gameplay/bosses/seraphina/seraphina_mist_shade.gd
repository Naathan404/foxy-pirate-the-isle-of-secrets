class_name SeraphinaMistShade
extends Node3D
## Seraphina seen only as a dark shape: a bank of mist gathers, she stands in it, then she
## slithers off and takes the mist with her. Looks only; nothing here can hit or be hit.

const VISUAL_STATE := SeraphinaVisualBridge.VisualState

@export var body: SeraphinaVisualBridge
@export var fog: DenseFogZone
## Thick enough to hide her while she appears.
@export_range(0.1, 1.5, 0.05) var hiding_density: float = 1.4
## What is left while she stands there: her shape shows, her details do not.
@export_range(0.1, 1.5, 0.05) var veil_density: float = 0.6
@export_range(1.0, 20.0, 0.5, "suffix:m/s") var slither_speed_mps: float = 9.0
## Side-to-side sway of her path when she leaves.
@export_range(0.0, 60.0, 1.0, "suffix:deg") var slither_sway_degrees: float = 24.0
@export_range(0.1, 3.0, 0.1, "suffix:Hz") var slither_sway_hz: float = 0.6

## The mist trails behind her at this share of her speed, so it still covers her tail.
@export_range(0.0, 1.0, 0.05) var mist_follow_ratio: float = 0.45

var _velocity := Vector3.ZERO
var _leave_direction := Vector3.ZERO
var _leave_seconds := 0.0
var _mist_follow := 1.0


func _ready() -> void:
	body.is_shrouded = true
	body.set_tail_colliders_enabled(false)
	body.play_state(VISUAL_STATE.COILED_IDLE, Vector3.RIGHT)
	body.reset_tail(global_position, Vector3.RIGHT)
	fog.density = 0.0
	# Scenery, not a fog area: Foxy's screen must not haze over when it touches her.
	fog.remove_from_group(DenseFogZone.FOG_ZONE_GROUP)
	_set_shown(false)


func _physics_process(delta: float) -> void:
	if not _leave_direction.is_zero_approx():
		_leave_seconds += delta
		var sway := deg_to_rad(slither_sway_degrees) * sin(TAU * slither_sway_hz * _leave_seconds)
		_velocity = _leave_direction.rotated(Vector3.UP, sway) * slither_speed_mps
		global_position += _velocity * delta
		fog.global_position -= _velocity * (1.0 - _mist_follow) * delta
		body.play_state(VISUAL_STATE.PATROL_SLITHER, _velocity)
	body.update_tail_path(global_position, _velocity, 0.0, delta)


## Draws her once behind a black screen, so the first glimpse does not stall on shaders.
func prewarm() -> void:
	_set_shown(true)
	fog.density = hiding_density


func hide_now() -> void:
	fog.density = 0.0
	_set_shown(false)


## The mist rolls in, then thins just enough to show someone standing in it.
func gather(facing: Vector3, gather_seconds: float, reveal_seconds: float) -> void:
	if _leave_direction.is_zero_approx():
		body.play_state(VISUAL_STATE.COILED_IDLE, facing)
	body.shroud_reveal = 0.0
	body.shroud_dissolve = 1.0
	body.visible = true
	fog.visible = true
	set_physics_process(true)
	var tween := create_tween()
	tween.tween_property(fog, "density", hiding_density, gather_seconds)
	tween.tween_property(body, "shroud_reveal", 1.0, reveal_seconds)
	tween.parallel().tween_property(body, "shroud_dissolve", 0.0, reveal_seconds * 0.7)
	tween.parallel().tween_property(fog, "density", veil_density, reveal_seconds)
	await tween.finished


## She turns and slithers off along `direction`; the mist closes around her and follows. Her
## body is too long to clear the screen, so what is left of it breaks up into the mist. The node
## frees itself after `seconds`.
func leave(direction: Vector3, seconds: float) -> void:
	slither(direction)
	_mist_follow = mist_follow_ratio
	await fade(seconds)


## Sets her moving along `direction` inside her mist, before or after it has parted.
func slither(direction: Vector3) -> void:
	if _leave_direction.is_zero_approx():
		_leave_seconds = 0.0
	_leave_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	_mist_follow = 1.0
	# Still unseen, so her tail can already trail behind her instead of lying coiled.
	if not body.visible:
		body.play_state(VISUAL_STATE.PATROL_SLITHER, _leave_direction)
		body.reset_tail(global_position, _leave_direction)


## The mist closes over her and thins out with nobody left in it. Frees the node.
func fade(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(fog, "density", hiding_density, seconds * 0.25)
	tween.tween_property(fog, "density", 0.0, seconds * 0.75)
	var dissolve := create_tween()
	dissolve.tween_interval(seconds * 0.25)
	dissolve.tween_property(body, "shroud_dissolve", 1.0, seconds * 0.45)
	# Slithering off takes the rest of her out of view; standing still, it has to fade as well.
	if _leave_direction.is_zero_approx():
		dissolve.parallel().tween_property(body, "shroud_reveal", 0.0, seconds * 0.6)
	await tween.finished
	queue_free()


func _set_shown(shown: bool) -> void:
	body.visible = shown
	fog.visible = shown
	set_physics_process(shown)
