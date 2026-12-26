extends CanvasLayer
## A short, automatic reward shot. The altar owns the grant; this node only presents it.

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const ABSORB: AudioStream = preload("res://assets/audio/ui/charm_absorb.wav")
const PEARL_EFFECTS := preload("res://world/gimmick/progression/tide_pearl_vfx.gd")
const PLAYER_FOCUS_OFFSET := Vector3.UP
const MIN_TIME_SCALE := 0.01
const LIFT_PIXELS := 58.0
const ICON_PULSE := 0.04
const ICON_BOB_PIXELS := 4.0
const RECEIPT_SHAKE_PIXELS := 2.0
const RECEIPT_SHAKE_SECONDS := 0.2

@export_group("Text")
@export var heading_key := "GAME_TEXT_0104"
@export var title_key := "GAME_TEXT_0836"
## Holds one %d for the tally.
@export var count_key := "TIDE_PEARL_COUNT"
@export_group("Timeline")
@export_range(0.1, 2.0, 0.05, "suffix:s") var focus_seconds := 0.65
@export_range(0.1, 2.0, 0.05, "suffix:s") var lift_seconds := 0.65
@export_range(0.1, 3.0, 0.05, "suffix:s") var hold_seconds := 0.9
@export_range(0.1, 2.0, 0.05, "suffix:s") var absorb_seconds := 0.7
@export_range(0.1, 2.0, 0.05, "suffix:s") var return_seconds := 0.75
@export_group("Framing")
@export_range(0.5, 1.0, 0.01) var zoom_ratio := 0.72
@export_range(64.0, 240.0, 1.0, "suffix:px") var icon_size_pixels := 150.0

var _player: Player
var _camera: Camera3D
var _start_world := Vector3.ZERO
var _base_position := Vector3.ZERO
var _focus_position := Vector3.ZERO
var _base_zoom := 0.0
var _elapsed := 0.0
var _started := false
var _restored := false
var _revealed := false
var _absorbed := false
var _previous_pause := false
var _animator: AnimationPlayer
var _animator_mode := Node.PROCESS_MODE_INHERIT
var _animator_callback := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
var _spine: Node
var _spine_mode := Node.PROCESS_MODE_INHERIT

@onready var _surface: Control = $Surface
@onready var _effects: PEARL_EFFECTS = $Surface/Effects
@onready var _icon: TextureRect = $Surface/Icon
@onready var _heading: RewardHeading = $Surface/Heading
@onready var _caption: Label = $Surface/Caption
@onready var _veil: ColorRect = $Surface/Veil


func begin(player: Player, start_world: Vector3, item: BaseItem, count: int) -> void:
	if _started:
		return
	_player = player
	_camera = player.camera if is_instance_valid(player.camera) else get_viewport().get_camera_3d()
	_start_world = start_world
	_previous_pause = get_tree().paused
	_started = true
	if is_instance_valid(_camera):
		_base_position = _camera.global_position
		_base_zoom = (
			_camera.size if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL else _camera.fov
		)
		var target := start_world.lerp(player.global_position + PLAYER_FOCUS_OFFSET, 0.5)
		var local_target := _camera.to_local(target)
		_focus_position = (
			_base_position
			+ _camera.global_basis.x * local_target.x
			+ _camera.global_basis.y * local_target.y
		)
	_icon.texture = item.icon
	_heading.setup(TEXT.text(heading_key), TEXT.text(title_key))
	_caption.text = TEXT.text(count_key) % count
	_player.clear_gameplay_input()
	_prepare_idle()
	_player.tree_exiting.connect(_finish, CONNECT_ONE_SHOT)
	get_tree().paused = true
	AudioManager.play_ui(UI_SOUNDS.CHARM_AWAKEN, -8.0)
	_update_presentation()


## Replaces the bag icon and the colour of the effects; call after `begin`.
func set_look(icon: Texture2D, accent: Color) -> void:
	_icon.texture = icon
	_effects.accent = accent


func _process(delta: float) -> void:
	if not _started or _restored:
		return
	if not is_instance_valid(_player) or _player.dead or _player.is_queued_for_deletion():
		_finish()
		return
	var seconds := delta / maxf(Engine.time_scale, MIN_TIME_SCALE)
	if is_instance_valid(_animator):
		_animator.advance(seconds)
	_elapsed += seconds
	if _elapsed >= _return_start() + return_seconds:
		_finish()
		return
	if not _revealed and _elapsed >= focus_seconds + lift_seconds:
		_revealed = true
		AudioManager.play_ui(UI_SOUNDS.CHARM_REVEAL, -9.0)
	if not _absorbed and _elapsed >= _return_start():
		_absorbed = true
		AudioManager.play_ui(ABSORB, -8.0)
		get_node("/root/ScreenShakeController").request(RECEIPT_SHAKE_PIXELS, RECEIPT_SHAKE_SECONDS)
	_update_presentation()


func _input(event: InputEvent) -> void:
	if _started and not _restored and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	_restore()


func _absorb_start() -> float:
	return focus_seconds + lift_seconds + hold_seconds


func _return_start() -> float:
	return _absorb_start() + absorb_seconds


func _update_presentation() -> void:
	var release := smoothstep(_return_start(), _return_start() + return_seconds, _elapsed)
	var focus := smoothstep(0.0, focus_seconds, _elapsed) * (1.0 - release)
	if is_instance_valid(_camera):
		_camera.global_position = _base_position.lerp(_focus_position, focus)
		var zoom := lerpf(_base_zoom, _base_zoom * zoom_ratio, focus)
		if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			_camera.size = zoom
		else:
			_camera.fov = zoom
	var origin := _surface.size * Vector2(0.5, 0.48)
	var destination := _surface.size * Vector2(0.5, 0.65)
	if is_instance_valid(_camera):
		origin = _camera.unproject_position(_start_world)
		destination = _camera.unproject_position(_player.global_position + PLAYER_FOCUS_OFFSET)
	var lift := smoothstep(focus_seconds, focus_seconds + lift_seconds, _elapsed)
	var flight := smoothstep(_absorb_start(), _return_start(), _elapsed)
	var alpha := smoothstep(0.0, focus_seconds, _elapsed) * (1.0 - flight)
	var high := origin - Vector2(0.0, LIFT_PIXELS * lift)
	_effects.center = high
	_effects.destination = destination
	_effects.reveal = lift
	_effects.flight = flight
	_effects.opacity = alpha
	_effects.clock = _elapsed
	_effects.impact = (
		clampf((_elapsed - _return_start()) / return_seconds, 0.0, 1.0) if _absorbed else -1.0
	)
	_effects.queue_redraw()
	var icon_scale := lerpf(0.4, 1.0, lift) * (1.0 - flight)
	icon_scale *= 1.0 + sin(_elapsed * 4.0) * ICON_PULSE * (1.0 - flight)
	_icon.size = Vector2.ONE * icon_size_pixels
	_icon.pivot_offset = _icon.size * 0.5
	_icon.position = _effects.flight_point(flight) - _icon.pivot_offset
	_icon.position.y += sin(_elapsed * 2.5) * ICON_BOB_PIXELS * lift * (1.0 - flight)
	_icon.scale = Vector2.ONE * icon_scale
	_icon.modulate.a = alpha
	var text_alpha := smoothstep(focus_seconds, focus_seconds + lift_seconds, _elapsed)
	text_alpha *= 1.0 - smoothstep(_absorb_start(), _return_start(), _elapsed)
	_heading.modulate.a = text_alpha
	_caption.modulate.a = text_alpha
	(_veil.material as ShaderMaterial).set_shader_parameter("strength", focus)


func _prepare_idle() -> void:
	var visual := _player.get_node_or_null("Visual") as PlayerVisual
	if visual == null or not is_instance_valid(visual.animation_player):
		return
	_animator = visual.animation_player
	_animator_mode = _animator.process_mode
	_animator_callback = _animator.callback_mode_process
	_animator.process_mode = Node.PROCESS_MODE_ALWAYS
	_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_spine = visual.get_node_or_null("SpineIdlePreview")
	if is_instance_valid(_spine):
		_spine_mode = _spine.process_mode
		_spine.process_mode = Node.PROCESS_MODE_ALWAYS
	visual.play_cinematic_idle_down(_camera)
	visual.play_receive()


func _finish() -> void:
	if _restored:
		return
	_restore()
	queue_free()


func _restore() -> void:
	if not _started or _restored:
		return
	_restored = true
	if is_instance_valid(_camera):
		_camera.global_position = _base_position
		if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			_camera.size = _base_zoom
		else:
			_camera.fov = _base_zoom
	if is_instance_valid(_animator):
		_animator.process_mode = _animator_mode
		_animator.callback_mode_process = _animator_callback
	if is_instance_valid(_spine):
		_spine.process_mode = _spine_mode
	if is_instance_valid(_player):
		_player.clear_gameplay_input()
	get_tree().paused = _previous_pause
