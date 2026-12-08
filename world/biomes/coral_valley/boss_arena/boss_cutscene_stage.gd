class_name BossCutsceneStage
extends Node
## Shared staging for in-fight cutscenes: holds Foxy, draws letterbox bars, drives the camera,
## walks her to a mark, runs a Dialogic timeline in the NPC dialogue style and shows banners.
## `finish()` hands control back; leaving the tree does the same at once.

signal walk_finished
signal dialogue_finished

const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const DIALOGUE_LAYOUT_WARMUP := preload("res://gameplay/ui/dialogue_layout_warmup.gd")
const DIALOGUE_LAYOUT_KEEP_HIDDEN := 1
const PHASE_BANNER := preload("res://gameplay/bosses/boss_phase_banner.tscn")
const BAR_HEIGHT_RATIO := 0.09
const BAR_SECONDS := 0.4
const WALK_ARRIVAL_METERS := 0.35
const WALK_SPEED_SCALE := 0.6

## Edge-of-room reveals can show a road beyond the normal gameplay camera bounds.
@export var constrain_camera_to_room := true

var _player: Player
var _was_blocked := false
var _camera: BoundedFollowCamera3D
var _camera_fov := 0.0
var _camera_tween: Tween
var _walking := false
var _walk_target := Vector3.ZERO
var _walk_seconds_left := 0.0
var _talking := false
var _bar_layer: CanvasLayer
var _bars: Array[ColorRect] = []
var _banner_layer: CanvasLayer


func _ready() -> void:
	# Build the dialogue box while the room loads, not on the first line of the cutscene.
	DIALOGUE_LAYOUT_WARMUP.prepare.call_deferred(get_node_or_null("/root/Dialogic"))


func _physics_process(delta: float) -> void:
	if not _walking:
		return
	_walk_seconds_left -= delta
	if not is_instance_valid(_player) or _player.dead:
		_stop_walk()
		return
	var offset := _walk_target - _player.global_position
	offset.y = 0.0
	if offset.length() <= WALK_ARRIVAL_METERS or _walk_seconds_left <= 0.0:
		_stop_walk()
		return
	_player.scripted_move_direction = offset.normalized() * WALK_SPEED_SCALE


func _exit_tree() -> void:
	_end_dialogue()
	finish(0.0)


func is_active() -> bool:
	return is_instance_valid(_player)


func begin(player: Player) -> void:
	if is_active() or not is_instance_valid(player):
		return
	_player = player
	_was_blocked = player.blocked
	player.blocked = true
	player.hold_for_dialogue()
	_camera = player.camera as BoundedFollowCamera3D
	if is_instance_valid(_camera):
		_camera_fov = _camera.fov
		_camera.begin_dialogue_override(constrain_camera_to_room)
	_show_bars()


## Frames `world_point`, narrowing the field of view by `fov_scale`.
func frame_camera(world_point: Vector3, fov_scale: float, seconds: float) -> void:
	if not is_instance_valid(_camera):
		return
	_stop_camera_tween()
	_camera_tween = create_tween().set_parallel(true)
	_camera_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera_tween.tween_method(
		_camera.set_bounded_global_position,
		_camera.global_position,
		_camera.get_target_follow_position(world_point),
		seconds
	)
	_camera_tween.tween_property(_camera, "fov", _camera_fov * fov_scale, seconds)


## Walks the held Foxy to `world_point`; `walk_finished` fires on arrival or after the timeout.
func walk_player_to(world_point: Vector3, timeout_seconds: float) -> void:
	if not is_active():
		return
	_walk_target = world_point
	_walk_seconds_left = timeout_seconds
	_walking = true


## Returns false when the dialogue cannot start, so the caller can carry on without it.
func play_dialogue(timeline_path: String) -> bool:
	var dialogic := get_node_or_null("/root/Dialogic")
	if (
		dialogic == null
		or dialogic.get("current_timeline") != null
		or not ResourceLoader.exists(timeline_path)
	):
		push_warning("BossCutsceneStage: cannot play dialogue %s" % timeline_path)
		return false
	ProjectSettings.set_setting("dialogic/layout/default_style", UI_STYLES.DIALOGUE_STYLE_PATH)
	ProjectSettings.set_setting("dialogic/layout/end_behaviour", DIALOGUE_LAYOUT_KEEP_HIDDEN)
	var styles: Node = dialogic.call(&"get_subsystem", "Styles")
	if is_instance_valid(styles):
		styles.call(&"change_style", UI_STYLES.DIALOGUE_STYLE_PATH)
	_talking = true
	dialogic.connect(&"timeline_ended", _on_timeline_ended, CONNECT_ONE_SHOT)
	dialogic.call(&"start", timeline_path)
	return true


## Releases Foxy and eases the camera back over `seconds`.
func finish(seconds: float) -> void:
	_walking = false
	_hide_bars(seconds > 0.0)
	_stop_camera_tween()
	if is_instance_valid(_camera):
		_camera.restore_cinematic(_camera_fov, seconds)
	_camera = null
	if is_instance_valid(_player):
		_player.scripted_move_direction = Vector3.ZERO
		_player.blocked = _was_blocked
	_player = null


func show_banner(title: String, subtitle: String, color: Color, hold_seconds: float) -> void:
	if is_instance_valid(_banner_layer):
		_banner_layer.queue_free()
	_banner_layer = CanvasLayer.new()
	_banner_layer.layer = 12
	add_child(_banner_layer)
	var banner := PHASE_BANNER.instantiate()
	_banner_layer.add_child(banner)
	banner.finished.connect(_banner_layer.queue_free, CONNECT_ONE_SHOT)
	banner.play(title, subtitle, color, hold_seconds)


func _stop_walk() -> void:
	_walking = false
	if is_instance_valid(_player):
		_player.scripted_move_direction = Vector3.ZERO
		_player.hold_for_dialogue()
	walk_finished.emit()


func _on_timeline_ended() -> void:
	_talking = false
	dialogue_finished.emit()


func _end_dialogue() -> void:
	if not _talking:
		return
	_talking = false
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic == null:
		return
	if dialogic.is_connected(&"timeline_ended", _on_timeline_ended):
		dialogic.disconnect(&"timeline_ended", _on_timeline_ended)
	dialogic.call(&"end_timeline")


func _stop_camera_tween() -> void:
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = null


# Layer 0 keeps the bars beneath the dialogue box.
func _show_bars() -> void:
	_hide_bars(false)
	_bar_layer = CanvasLayer.new()
	_bar_layer.layer = 0
	add_child(_bar_layer)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0
		bar.anchor_bottom = bar.anchor_top
		_bar_layer.add_child(bar)
		_bars.append(bar)
		var edge := BAR_HEIGHT_RATIO if top else 1.0 - BAR_HEIGHT_RATIO
		var property := "anchor_bottom" if top else "anchor_top"
		bar.create_tween().tween_property(bar, property, edge, BAR_SECONDS)


func _hide_bars(animated: bool) -> void:
	var layer := _bar_layer
	var bars := _bars.duplicate()
	_bar_layer = null
	_bars.clear()
	if not is_instance_valid(layer):
		return
	if not animated or bars.size() < 2:
		layer.queue_free()
		return
	var tween := layer.create_tween().set_parallel(true)
	tween.tween_property(bars[0], "anchor_bottom", 0.0, BAR_SECONDS)
	tween.tween_property(bars[1], "anchor_top", 1.0, BAR_SECONDS)
	tween.chain().tween_callback(layer.queue_free)
