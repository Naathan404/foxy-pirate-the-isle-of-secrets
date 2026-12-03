class_name SilasSpineVisual
extends NpcVisual
## Fixed-foot Spine presentation shared by Silas's sleeping and talking poses.

signal clip_finished(clip: StringName)

const SKELETON_PATH := "res://assets/spine/silas/silas_skeleton.tres"
const SLEEP_CLIP := &"sleep_idle"
const OPEN_CLIP := &"wake_up"
const TALK_CLIP := &"talk_loop"
const CLOSE_CLIP := &"wake_to_sleep"
const REQUIRED_CLIPS: Array[StringName] = [SLEEP_CLIP, OPEN_CLIP, TALK_CLIP, CLOSE_CLIP]
const SPINE_PHYSICS_NONE := 0
const SPINE_SHADOW_DOUBLE_SIDED := 2

@export_range(0.0001, 0.02, 0.0001) var spine_pixel_size := 0.0025
@export_range(0.0, 0.5, 0.01, "suffix:s") var mix_seconds := 0.16

var _spine: Node3D
var _transition: StringName
var _prompt_anchor := Vector3.ZERO


func _ready() -> void:
	if not ClassDB.class_exists("SpineSprite3D"):
		push_error("SilasSpineVisual requires the spine-godot extension")
		return
	var skeleton_data: Resource = load(SKELETON_PATH)
	for clip in REQUIRED_CLIPS:
		if skeleton_data.find_animation(clip) == null:
			push_error("SilasSpineVisual: missing animation %s" % clip)
			return
	_spine = ClassDB.instantiate("SpineSprite3D") as Node3D
	_spine.name = "Spine"
	_spine.set("skeleton_data_res", skeleton_data)
	_spine.set("pixel_size", spine_pixel_size)
	_spine.set("shadow_casting", SPINE_SHADOW_DOUBLE_SIDED)
	add_child(_spine)
	SpineGroundDepth.apply_to(_spine)
	_spine.animation_completed.connect(_on_animation_completed)
	# Anchor once to the awake pose; sleep and wake must not recenter the chest.
	var state = _spine.get_animation_state()
	state.set_animation(TALK_CLIP, true, 0)
	state.apply(_spine.get_skeleton())
	_spine.get_skeleton().update_world_transform(SPINE_PHYSICS_NONE)
	var bounds: Rect2 = _spine.get_skeleton().get_bounds()
	_spine.position = Vector3(-bounds.get_center().x, bounds.end.y, 0.0) * spine_pixel_size
	_prompt_anchor = Vector3(bounds.get_center().x, -bounds.position.y, 0.0) * spine_pixel_size
	state.clear_tracks()
	_spine.get_skeleton().set_to_setup_pose()
	state.set_animation(SLEEP_CLIP, true, 0).set_mix_duration(0.0)
	state.apply(_spine.get_skeleton())
	_spine.get_skeleton().update_world_transform(SPINE_PHYSICS_NONE)
	_process(0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(_spine):
		return
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		_spine.global_basis = camera.global_basis.orthonormalized().scaled(global_basis.get_scale())


func get_interaction_anchor() -> Vector3:
	return _spine.to_global(_prompt_anchor) if is_instance_valid(_spine) else global_position


func play_transition(clip: StringName, resting_clip: StringName) -> bool:
	if not is_instance_valid(_spine):
		return false
	var state = _spine.get_animation_state()
	var entry = state.set_animation(clip, false, 0)
	if entry == null:
		return false
	entry.set_mix_duration(mix_seconds)
	state.add_animation(resting_clip, 0.0, true, 0).set_mix_duration(mix_seconds)
	_transition = clip
	return true


func _on_animation_completed(_sprite: Node, _state: RefCounted, entry: RefCounted) -> void:
	var clip := StringName(entry.get_animation().get_name())
	if clip == _transition:
		_transition = &""
		# Dispatch after the native callback; the resting loop is already queued.
		clip_finished.emit.call_deferred(clip)
