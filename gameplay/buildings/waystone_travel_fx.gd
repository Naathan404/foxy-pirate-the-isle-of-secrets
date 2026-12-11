class_name WaystoneTravelFx
extends Node3D
## A charge and a landing share the same sigil, light and camera framing.

const CHARGE_SECONDS := 0.78
const COVER_SECONDS := 0.23
const REVEAL_SECONDS := 0.42
const LANDING_HOLD_SECONDS := 0.3
const LANDING_SECONDS := 0.9
const CAMERA_DISTANCE_RATIO := 0.83
const MAX_LIGHT_ENERGY := 3.2

var _camera: BoundedFollowCamera3D
var _camera_process_mode: Node.ProcessMode
var _camera_distance_scale := 1.0
var _actor_animator: AnimationPlayer
var _actor_animator_mode := Node.PROCESS_MODE_INHERIT
var _actor_spine: Node
var _actor_spine_mode := Node.PROCESS_MODE_INHERIT

@onready var _seal: MeshInstance3D = $Seal
@onready var _column: MeshInstance3D = $Column
@onready var _lantern: OmniLight3D = $Light
@onready var _sparks: CPUParticles3D = $Sparks


func _exit_tree() -> void:
	_restore_camera()
	_restore_actor()


func charge(player: Player) -> Tween:
	_begin(player)
	_sparks.restart()
	var motion := _animate(0.0, 1.0, CHARGE_SECONDS)
	if is_instance_valid(_camera):
		motion.parallel().tween_property(
			_camera,
			"follow_distance_scale",
			_camera_distance_scale * CAMERA_DISTANCE_RATIO,
			CHARGE_SECONDS
		)
	return motion


func land(player: Player) -> Tween:
	_begin(player)
	if is_instance_valid(_camera):
		_camera.zoom_follow_distance(_camera_distance_scale * CAMERA_DISTANCE_RATIO)
		_camera.snap_to_follow()
	_sparks.restart()
	var motion := _animate(1.0, 0.0, LANDING_SECONDS, LANDING_HOLD_SECONDS)
	if is_instance_valid(_camera):
		(
			motion
			. parallel()
			. tween_property(
				_camera, "follow_distance_scale", _camera_distance_scale, LANDING_SECONDS
			)
			. set_delay(LANDING_HOLD_SECONDS)
		)
	return motion


## Prepare the idle pose while the destination is still covered and gameplay is paused.
func prepare_arrival(player: Player) -> void:
	if not is_instance_valid(player.visual):
		return
	var visual := player.visual
	_actor_animator = visual.animation_player
	if is_instance_valid(_actor_animator):
		_actor_animator_mode = _actor_animator.process_mode
		_actor_animator.process_mode = Node.PROCESS_MODE_ALWAYS
	_actor_spine = visual.get_node_or_null("SpineIdlePreview")
	if is_instance_valid(_actor_spine):
		_actor_spine_mode = _actor_spine.process_mode
		_actor_spine.process_mode = Node.PROCESS_MODE_ALWAYS
	visual.play_cinematic_idle_down(player.camera)
	if is_instance_valid(_actor_animator):
		_actor_animator.advance(0.0)


func release() -> void:
	_restore_camera()
	_restore_actor()
	queue_free()


func _begin(player: Player) -> void:
	global_position = player.global_position
	_camera = player.camera as BoundedFollowCamera3D
	if is_instance_valid(_camera):
		_camera_distance_scale = _camera.follow_distance_scale
		_camera_process_mode = _camera.process_mode
		_camera.zoom_follow_distance(_camera_distance_scale)
		_camera.process_mode = Node.PROCESS_MODE_ALWAYS


func _restore_camera() -> void:
	if is_instance_valid(_camera):
		_camera.zoom_follow_distance(_camera_distance_scale)
		_camera.process_mode = _camera_process_mode
		_camera = null


func _restore_actor() -> void:
	if is_instance_valid(_actor_animator):
		_actor_animator.process_mode = _actor_animator_mode
	if is_instance_valid(_actor_spine):
		_actor_spine.process_mode = _actor_spine_mode
	_actor_animator = null
	_actor_spine = null


func _animate(from: float, to: float, seconds: float, delay_seconds := 0.0) -> Tween:
	_set_energy(from)
	var motion := create_tween().set_ignore_time_scale(true)
	motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(_set_energy, from, to, seconds).set_delay(delay_seconds)
	return motion


func _set_energy(energy: float) -> void:
	(_seal.material_override as ShaderMaterial).set_shader_parameter(&"energy", energy)
	(_column.material_override as ShaderMaterial).set_shader_parameter(&"energy", energy)
	_lantern.light_energy = MAX_LIGHT_ENERGY * energy * energy
