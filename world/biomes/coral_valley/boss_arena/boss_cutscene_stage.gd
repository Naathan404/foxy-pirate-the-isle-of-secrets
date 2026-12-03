class_name BossCutsceneStage
extends Node
## Shared staging for in-fight cutscenes: holds Foxy, draws letterbox bars, drives the camera,
## walks her to a mark, runs a Dialogic timeline in the NPC dialogue style and shows banners.
## `finish()` hands control back; leaving the tree does the same at once.

signal walk_finished
signal dialogue_finished

const DIALOGUE_STYLE_PATH := "res://dialog/ui/pirate_dialogue_style.tres"
const DIALOGUE_LAYOUT_KEEP_HIDDEN := 1
const TITLE_FONT := preload("res://dialog/ui/dialogue_title_font.tres")
const BAR_HEIGHT_RATIO := 0.09
const BAR_SECONDS := 0.4
const WALK_ARRIVAL_METERS := 0.35
const WALK_SPEED_SCALE := 0.6
const BANNER_FADE_SECONDS := 0.45
const TITLE_FONT_SIZE := 54
const SUBTITLE_FONT_SIZE := 24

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
		_camera.begin_dialogue_override()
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
	ProjectSettings.set_setting("dialogic/layout/default_style", DIALOGUE_STYLE_PATH)
	ProjectSettings.set_setting("dialogic/layout/end_behaviour", DIALOGUE_LAYOUT_KEEP_HIDDEN)
	var styles: Node = dialogic.call(&"get_subsystem", "Styles")
	if is_instance_valid(styles):
		styles.call(&"change_style", DIALOGUE_STYLE_PATH)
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
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.anchor_bottom = 0.5
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.modulate.a = 0.0
	_banner_layer.add_child(column)
	column.add_child(_banner_label(title, TITLE_FONT_SIZE, color))
	column.add_child(_banner_label(subtitle, SUBTITLE_FONT_SIZE, Color(0.96, 0.92, 0.84)))
	var tween := _banner_layer.create_tween()
	tween.tween_property(column, "modulate:a", 1.0, BANNER_FADE_SECONDS)
	tween.tween_interval(hold_seconds)
	tween.tween_property(column, "modulate:a", 0.0, BANNER_FADE_SECONDS)
	tween.tween_callback(_banner_layer.queue_free)


func _banner_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", TITLE_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.04, 0.95))
	label.add_theme_constant_override("outline_size", 10)
	return label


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
