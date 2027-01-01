extends EnemySpineVisual
## Coral Skeleton art: one Spine skeleton with a front, side and back view, each with its own
## clips (`front_walk`, `side_walk`, `up_walk`...). The AnimationPlayer only times the death.

const VIEW_FRONT := &"front"
const VIEW_SIDE := &"side"
const VIEW_BACK := &"up"
## How far one screen axis must lead before the view turns, so diagonals do not flicker.
const VIEW_SWITCH_MARGIN := 0.15
const DEATH_ANIMATION := &"coral_death"
## Length of the Spine death clip.
const DEATH_DURATION := 1.12
const BONE_CURL_DURATION := 0.75
const BONE_REASSEMBLE_DURATION := 0.75
## Time of the `shoot` event (muzzle flash) inside the Spine shoot clips.
const SHOT_CLIP_SECONDS := 0.32
## The wind-up holds just short of the flash until the bullet really leaves.
const SHOT_HOLD_MARGIN_SECONDS := 0.02

@export_group("Sleep indicator")
@export var show_sleep_indicator := true
@export_range(2, 3, 1) var sleep_indicator_count := 3
@export_range(0.3, 10.0, 0.1, "suffix:s") var sleep_indicator_lifetime := 2.4
@export_range(0.0, 5.0, 0.1, "suffix:m") var sleep_indicator_rise := 1.0
@export_range(-2.0, 2.0, 0.05, "suffix:m") var sleep_indicator_drift := 0.4
@export_range(0.1, 3.0, 0.05) var sleep_indicator_start_scale := 0.65
@export_range(0.1, 3.0, 0.05) var sleep_indicator_end_scale := 1.45

var action: StringName = &"idle"
var elapsed := 0.0
var _view: StringName = VIEW_FRONT
var _side_faces_left := false
var _awaiting_shot := false
var _sleep_indicators: Array[Label3D] = []
var _sleep_indicator_origin := Vector3.ZERO
var _sleep_indicator_base_color := Color.WHITE
@onready var sleep_indicator: Label3D = get_node_or_null(^"SleepIndicator") as Label3D


func _ready() -> void:
	super()
	# The collapsed bones stay full size while they fade.
	_death_shrink_scale = 1.0
	if is_instance_valid(sleep_indicator):
		_sleep_indicator_origin = sleep_indicator.position
		_sleep_indicator_base_color = sleep_indicator.modulate
		_sleep_indicators.append(sleep_indicator)
		for index in 2:
			var indicator := sleep_indicator.duplicate() as Label3D
			indicator.name = "SleepIndicator%d" % (index + 2)
			indicator.visible = false
			add_child(indicator)
			_sleep_indicators.append(indicator)
	# EnemyDeath uses AnimationPlayer's completion signal before freeing the enemy.
	var library := AnimationLibrary.new()
	var animation := Animation.new()
	animation.length = DEATH_DURATION
	library.add_animation(DEATH_ANIMATION, animation)
	if animation_player.has_animation_library(&""):
		animation_player.remove_animation_library(&"")
	animation_player.add_animation_library(&"", library)
	_refresh_view()
	_play_action()


func play_directional(next_action: StringName, direction: Vector3, restart: bool = false) -> bool:
	var changed := action != next_action or restart
	if changed:
		elapsed = 0.0
	action = next_action
	set_facing(direction)
	if action == &"death":
		animation_player.play(DEATH_ANIMATION)
	# A hit keeps the current pose under the flash and squash.
	if _refresh_view() or (changed and action != &"hit"):
		_play_action()
	return true


## The bullet left: jump to the muzzle flash of the shoot clip.
func show_fire() -> void:
	if action != &"shoot" or not is_instance_valid(_spine):
		return
	_awaiting_shot = false
	_play_spine(_clip("shoot"), false, SHOT_CLIP_SECONDS)
	var entry = _spine.get_animation_state().get_track(0)
	entry.set_mix_duration(0.0)


func _process(delta: float) -> void:
	elapsed += maxf(0.0, delta)
	_update_sleep_indicators()
	if _refresh_view():
		_play_action()
	_hold_wind_up()
	super(delta)
	_rest_on_ground()


func _is_mirrored() -> bool:
	# The side view is drawn facing right.
	return _view == VIEW_SIDE and _side_faces_left


## Raises the art only as far as the pose reaches under its feet (a dipping step, the bone
## pile), so the floor never cuts it. `ground_depth_enabled` would fix that too, but its
## material casts no shadow.
func _rest_on_ground() -> void:
	if not is_instance_valid(_spine):
		return
	var bounds: Rect2 = _spine.get_skeleton().get_bounds()
	if not bounds.has_area():
		return
	# Spine's y axis points down, and the billboard leans back with the camera.
	var depth := maxf(0.0, bounds.end.y) * spine_pixel_size
	var camera := get_viewport().get_camera_3d()
	var upright_share := camera.global_basis.y.y if is_instance_valid(camera) else 1.0
	_spine.position.y = lift_meters + depth * upright_share


## Picks the view from the facing on screen. Returns true when the clips must change.
func _refresh_view() -> bool:
	var direction := _get_screen_direction()
	var margin := -VIEW_SWITCH_MARGIN if _view == VIEW_SIDE else VIEW_SWITCH_MARGIN
	var next_view := VIEW_FRONT
	if absf(direction.x) > absf(direction.z) + margin:
		next_view = VIEW_SIDE
		_side_faces_left = direction.x < 0.0
	elif direction.z < 0.0:
		next_view = VIEW_BACK
	if next_view == _view:
		return false
	_view = next_view
	if is_instance_valid(_spine):
		# Each view shows its own slots, so nothing of the previous one may remain.
		_spine.get_animation_state().clear_tracks()
		_spine.get_skeleton().set_to_setup_pose()
		_spine_clip = ""
	return true


func _play_action() -> void:
	if not is_instance_valid(_spine):
		return
	_awaiting_shot = false
	match action:
		&"shoot":
			var charge := _get_wind_up_seconds()
			_awaiting_shot = elapsed < charge
			if _awaiting_shot:
				_play_timed("shoot", SHOT_CLIP_SECONDS / maxf(0.01, charge), elapsed)
			else:
				_play_spine(_clip("shoot"), false, SHOT_CLIP_SECONDS)
		&"death":
			_play_timed("death", 1.0, elapsed)
		&"bone_curl":
			var curl := _get_revive_duration(&"curl_duration", BONE_CURL_DURATION)
			_play_timed("death", DEATH_DURATION / curl, elapsed)
		&"bone_dormant":
			# Past the end of a clip that does not loop, the bone pile is held.
			_play_timed("death", 1.0, DEATH_DURATION)
		&"bone_revive":
			var reassemble := _get_revive_duration(&"reassemble_duration", BONE_REASSEMBLE_DURATION)
			var entry = _play_timed("revive", 1.0, 0.0)
			if entry != null:
				entry.set_time_scale(entry.get_animation().get_duration() / reassemble)
		&"sleep", &"walk":
			_play_spine(_clip(String(action)), true)
		_:
			_play_spine(_clip("idle"), true)


## Plays a one-shot clip at its own speed. `elapsed_seconds` is gameplay time already spent.
func _play_timed(clip_action: String, speed: float, elapsed_seconds: float) -> Variant:
	var clip := _clip(clip_action)
	_play_spine(clip, false, elapsed_seconds * speed)
	var entry = _spine.get_animation_state().get_track(0)
	if entry != null:
		entry.set_time_scale(speed)
	return entry


## How long the attack winds up before `show_fire`; the shoot clip is stretched to fit.
func _get_wind_up_seconds() -> float:
	var skeleton := get_parent() as CoralSkeleton
	return skeleton.fire_delay if is_instance_valid(skeleton) else SHOT_CLIP_SECONDS


func _hold_wind_up() -> void:
	if not _awaiting_shot or not is_instance_valid(_spine):
		return
	var entry = _spine.get_animation_state().get_track(0)
	if entry != null and entry.get_track_time() >= SHOT_CLIP_SECONDS - SHOT_HOLD_MARGIN_SECONDS:
		entry.set_time_scale(0.0)


func _clip(clip_action: String) -> String:
	return "%s_%s" % [_view, clip_action]


func _update_sleep_indicators() -> void:
	var count := clampi(sleep_indicator_count, 2, 3)
	var duration := maxf(0.3, sleep_indicator_lifetime)
	for index in _sleep_indicators.size():
		var indicator := _sleep_indicators[index]
		var local_time := elapsed - float(index) * duration / float(count)
		indicator.visible = (
			show_sleep_indicator and action == &"sleep" and index < count and local_time >= 0.0
		)
		if not indicator.visible:
			continue
		var progress := fposmod(local_time, duration) / duration
		indicator.position = _sleep_indicator_origin + Vector3(
			sleep_indicator_drift * progress, sleep_indicator_rise * progress, 0.0
		)
		var size := lerpf(sleep_indicator_start_scale, sleep_indicator_end_scale, progress)
		indicator.scale = Vector3.ONE * size
		var fade_in := clampf(progress / 0.12, 0.0, 1.0)
		var fade_out := clampf((1.0 - progress) / 0.35, 0.0, 1.0)
		indicator.modulate = _sleep_indicator_base_color
		indicator.modulate.a *= minf(fade_in, fade_out)


func _get_revive_duration(property_name: StringName, fallback: float) -> float:
	var owner_node := get_parent()
	if not is_instance_valid(owner_node):
		return fallback
	var revive_node := owner_node.get_node_or_null(^"States/Revive")
	if is_instance_valid(revive_node):
		var value: Variant = revive_node.get(property_name)
		if value is float or value is int:
			return maxf(0.05, float(value))
	return fallback
