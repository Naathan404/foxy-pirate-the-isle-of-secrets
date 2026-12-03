extends Control
## Animated shop portrait, framed once so breathing never changes its size.

const SKELETON_PATH := "res://assets/spine/silas/silas_skeleton.tres"
const TALK_CLIP := &"talk_loop"
const PORTRAIT_MARGIN := 0.96
const BOUNDS_SAMPLES := 12
const SPINE_PHYSICS_NONE := 0

var _spine: Node2D
var _bounds: Rect2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	if not ClassDB.class_exists("SpineSprite"):
		push_error("Silas portrait requires the spine-godot extension")
		return
	_spine = ClassDB.instantiate("SpineSprite") as Node2D
	_spine.name = "Spine"
	_spine.set("skeleton_data_res", load(SKELETON_PATH))
	add_child(_spine)
	var state = _spine.get_animation_state()
	var entry = state.set_animation(TALK_CLIP, true, 0)
	entry.set_mix_duration(0.0)
	var skeleton = _spine.get_skeleton()
	for sample in BOUNDS_SAMPLES:
		entry.set_track_time(entry.get_animation().get_duration() * sample / BOUNDS_SAMPLES)
		state.apply(skeleton)
		skeleton.update_world_transform(SPINE_PHYSICS_NONE)
		var bounds: Rect2 = skeleton.get_bounds()
		_bounds = bounds if sample == 0 else _bounds.merge(bounds)
	entry.set_track_time(0.0)
	state.apply(skeleton)
	skeleton.update_world_transform(SPINE_PHYSICS_NONE)
	resized.connect(_fit_portrait)
	visibility_changed.connect(_update_playback)
	_fit_portrait()
	_update_playback()


func _fit_portrait() -> void:
	if not is_instance_valid(_spine) or _bounds.size.x <= 0.0 or _bounds.size.y <= 0.0:
		return
	var fit_scale := minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * PORTRAIT_MARGIN
	_spine.scale = Vector2.ONE * fit_scale
	_spine.position = size * 0.5 - _bounds.get_center() * fit_scale


func _update_playback() -> void:
	if is_instance_valid(_spine):
		_spine.process_mode = (
			Node.PROCESS_MODE_ALWAYS if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED
		)
