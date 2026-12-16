class_name TortugaSpineVisual
extends NpcVisual
## Stationary Spine artwork. One fixed anchor preserves the authored tool movements.

signal clip_finished(clip: StringName)

const SKELETON_PATH := "res://assets/spine/master_tortuga/tortuga_skeleton.tres"
const HAMMER_TAPS: Array[AudioStream] = [
	preload("res://assets/audio/world/tortuga_anvil_1.wav"),
	preload("res://assets/audio/world/tortuga_anvil_2.wav"),
	preload("res://assets/audio/world/tortuga_anvil_3.wav"),
]
const AMBIENT_HAMMER_DB := -16.0
const HAMMER_PITCH_MIN := 0.9
const HAMMER_PITCH_MAX := 1.1
const FORGE_CLIP := &"forge"
const OPEN_CLIP := &"put_down_talk"
const TALK_CLIP := &"talk_idle"
const CLOSE_CLIP := &"talk_to_forge"
const REQUIRED_CLIPS: Array[StringName] = [FORGE_CLIP, OPEN_CLIP, TALK_CLIP, CLOSE_CLIP]
const SPINE_PHYSICS_NONE := 0
const SPINE_SHADOW_DOUBLE_SIDED := 2
const IMPACT_BONE := "fx_flash"
const IMPACT_TINT := Color(1.0, 0.65, 0.25)

@export_range(0.0001, 0.02, 0.0001) var spine_pixel_size: float = 0.004
@export_range(0.0, 0.5, 0.01, "suffix:s") var mix_seconds: float = 0.12
@export_group("Hammer Sound")
## Distance to Foxy at which the hammer is still at full volume.
@export_range(0.0, 20.0, 0.1, "suffix:m") var hammer_full_volume_radius := 3.0
## The hammer is silent from this distance outwards.
@export_range(0.1, 30.0, 0.1, "suffix:m") var hammer_hearing_radius := 7.0
@export_group("Hammer Shockwave")
@export var hammer_shockwave_enabled := true
@export_range(0.1, 1.0, 0.01, "suffix:s") var impact_duration := 0.36
@export_range(0.001, 0.02, 0.001) var impact_strength := 0.005
@export_range(20.0, 160.0, 1.0, "suffix:px") var impact_radius_pixels := 80.0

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
	if clip == FORGE_CLIP:
		# The authored forge clip starts on the hammer impact/flash, including each loop.
		_emit_forge_impact.call_deferred()
	return true


func _emit_forge_impact() -> void:
	if _clip != FORGE_CLIP or not is_visible_in_tree() or get_tree().paused:
		return
	_play_hammer_tap()
	if not hammer_shockwave_enabled:
		return
	var controller := get_node("/root/ShockwaveController")
	# Ambient hammer strikes must not replace a combat or reward shockwave.
	if controller.is_processing():
		return
	var bone = _spine.get_skeleton().find_bone(IMPACT_BONE)
	var pose = bone.get_applied_pose()
	var local := Vector3(pose.get_world_x(), -pose.get_world_y(), 0.0) * spine_pixel_size
	var impact := _spine.to_global(local)
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(impact):
		return
	var screen_position := camera.unproject_position(impact)
	if not get_viewport().get_visible_rect().has_point(screen_position):
		return
	controller.request_screen(
		screen_position, impact_duration, impact_strength, IMPACT_TINT, impact_radius_pixels
	)


func _play_hammer_tap() -> void:
	# Measured from Foxy: the camera listener sits too far back for 3D falloff.
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var distance := global_position.distance_to(player.global_position)
	if distance >= hammer_hearing_radius:
		return
	var loudness := clampf(
		inverse_lerp(hammer_hearing_radius, hammer_full_volume_radius, distance), 0.0, 1.0
	)
	get_node("/root/AudioManager").play_sfx(
		HAMMER_TAPS.pick_random(),
		AMBIENT_HAMMER_DB + linear_to_db(loudness),
		randf_range(HAMMER_PITCH_MIN, HAMMER_PITCH_MAX)
	)


func _on_animation_completed(_sprite: Node, _state: RefCounted, entry: RefCounted) -> void:
	if _clip == FORGE_CLIP and entry.get_animation().get_name() == String(FORGE_CLIP):
		_emit_forge_impact.call_deferred()
	if not _looping and entry.get_animation().get_name() == String(_clip):
		# Defer track changes until Spine has finished dispatching its native callbacks.
		clip_finished.emit.call_deferred(_clip)
