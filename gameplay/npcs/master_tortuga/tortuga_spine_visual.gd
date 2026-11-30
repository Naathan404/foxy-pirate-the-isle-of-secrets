class_name TortugaSpineVisual
extends NpcVisual
## Stationary Spine artwork. One fixed anchor preserves the authored tool movements.

signal clip_finished(clip: StringName)

const SKELETON_PATH := "res://assets/spine/master_tortuga/tortuga_skeleton.tres"
const FORGE_CLIP := &"forge"
const OPEN_CLIP := &"put_down_talk"
const TALK_CLIP := &"talk_idle"
const CLOSE_CLIP := &"talk_to_forge"
const REQUIRED_CLIPS: Array[StringName] = [FORGE_CLIP, OPEN_CLIP, TALK_CLIP, CLOSE_CLIP]
const SPINE_PHYSICS_NONE := 0
const SPINE_SHADOW_DOUBLE_SIDED := 2

@export_range(0.0001, 0.02, 0.0001) var spine_pixel_size: float = 0.004
@export_range(0.0, 0.5, 0.01, "suffix:s") var mix_seconds: float = 0.12

var _spine: Node3D
var _clip: StringName
var _looping := false
var _prompt_anchor := Vector3.ZERO


func _ready() -> void:
	if not ClassDB.class_exists("SpineSprite3D"):
		push_error("TortugaSpineVisual requires the spine-godot extension")
		return
	var skeleton_data: Resource = load(SKELETON_PATH)
	for clip in REQUIRED_CLIPS:
		if skeleton_data.find_animation(clip) == null:
			push_error("TortugaSpineVisual: missing animation %s" % clip)
			return
	_spine = ClassDB.instantiate("SpineSprite3D") as Node3D
	_spine.name = "Spine"
	_spine.set("skeleton_data_res", skeleton_data)
	_spine.set("pixel_size", spine_pixel_size)
	_spine.set("shadow_casting", SPINE_SHADOW_DOUBLE_SIDED)
	add_child(_spine)
	SpineGroundDepth.apply_to(_spine)
	_spine.animation_completed.connect(_on_animation_completed)
	play_clip(FORGE_CLIP, true)
	_spine.get_animation_state().apply(_spine.get_skeleton())
	_spine.get_skeleton().update_world_transform(SPINE_PHYSICS_NONE)
	var bounds: Rect2 = _spine.get_skeleton().get_bounds()
	_spine.position = Vector3(-bounds.get_center().x, bounds.end.y, 0) * spine_pixel_size
	_prompt_anchor = Vector3(bounds.get_center().x, -bounds.position.y, 0) * spine_pixel_size


func _process(_delta: float) -> void:
	if not is_instance_valid(_spine):
		return
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		_spine.global_basis = camera.global_basis.orthonormalized()


func get_interaction_anchor() -> Vector3:
	if not is_instance_valid(_spine):
		return global_position
	# Use the initial forge bounds so swinging tools do not shake the prompt.
	return _spine.to_global(_prompt_anchor)


func play_clip(clip: StringName, loop: bool = false) -> bool:
	if not is_instance_valid(_spine):
		return false
	var entry = _spine.get_animation_state().set_animation(clip, loop, 0)
	if entry == null:
		push_error("TortugaSpineVisual: could not play %s" % clip)
		return false
	entry.set_mix_duration(mix_seconds)
	_clip = clip
	_looping = loop
	return true


func _on_animation_completed(_sprite: Node, _state: RefCounted, entry: RefCounted) -> void:
	if not _looping and entry.get_animation().get_name() == String(_clip):
		# Defer track changes until Spine has finished dispatching its native callbacks.
		clip_finished.emit.call_deferred(_clip)
