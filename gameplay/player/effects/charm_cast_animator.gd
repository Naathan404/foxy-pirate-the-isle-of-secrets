class_name CharmCastAnimator
extends Node3D
## Poses Foxy's Spine skeleton for Charm casts without changing combat state or timing.
##
## It only tracks which move is playing and bends the bones it is handed; PlayerVisual decides
## which way Foxy faces, and the Spine preview calls `apply_pose` after each idle clip update.

signal finished

const POSES := preload("res://gameplay/player/charm_pose_library.gd")
const RIG := preload("res://gameplay/player/weapon_spine_animator.gd")
## Once a Charm has let go of Foxy, running replaces its follow-through after this long.
const RUN_BREAKOUT_SECONDS := 0.2
const TREMBLE_RADIANS_PER_SECOND := 55.0

@export var actor: Node3D

## World direction of the current cast.
var direction: Vector3 = Vector3.BACK

var _charm_id: StringName
var _clip_name: StringName
var _clip: Dictionary = {}
var _from := PackedVector2Array()
var _elapsed: float = 0.0
var _duration: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if is_instance_valid(actor) and bool(actor.get("dead")):
		stop()
		return
	if get_node("/root/HitstopController").is_frozen(actor):
		return
	_elapsed += delta
	if _elapsed >= _duration and not bool(_clip.held):
		stop()


func play(
	charm_id: StringName, phase: StringName, cast_direction: Vector3, duration_seconds: float = 0.0
) -> bool:
	var clip_name: StringName = POSES.get_clip_name(charm_id, phase)
	if clip_name.is_empty():
		return false
	_from = _current_pose() if is_playing() else POSES.rest_pose()
	_charm_id = charm_id
	_clip_name = clip_name
	_clip = POSES.get_clip(clip_name)
	_elapsed = 0.0
	_duration = float(_clip.seconds)
	if duration_seconds > 0.0 and bool(_clip.stretches):
		_duration = duration_seconds
	direction = cast_direction
	set_process(true)
	return true


func stop(charm_id: StringName = &"") -> void:
	if not is_playing() or (not charm_id.is_empty() and _charm_id != charm_id):
		return
	_charm_id = &""
	set_process(false)
	finished.emit()


func is_playing() -> bool:
	return not _charm_id.is_empty()


func is_playing_charm(charm_id: StringName) -> bool:
	return is_playing() and _charm_id == charm_id


func can_yield_to_movement() -> bool:
	if not is_playing() or _elapsed < RUN_BREAKOUT_SECONDS:
		return false
	return not (actor is Player and (actor as Player).is_charm_casting())


## Bends freshly applied idle bones; `suffix` picks the bones of the shown skin.
func apply_pose(skeleton: Object, suffix: String = "") -> void:
	if not is_playing():
		return
	var pose := _current_pose()
	var lift: Vector2 = pose[POSES.Part.LIFT]
	var hop := Vector2(0.0, lift.x)
	_move_bone(skeleton, "center" + suffix, pose[POSES.Part.HIP] + hop)
	_move_bone(skeleton, "IK_leg_l" + suffix, pose[POSES.Part.FRONT_FOOT] + hop)
	_move_bone(skeleton, "IK_leg_r" + suffix, pose[POSES.Part.BACK_FOOT] + hop)
	var tilt: Vector2 = pose[POSES.Part.TILT]
	var body = skeleton.find_bone("body" + suffix).get_pose()
	body.set_rotation(body.get_rotation() - tilt.x)
	# Neck and torso are siblings in this rig: carry the neck along with the lean.
	var turned := RIG.NECK_OFFSET.rotated(-deg_to_rad(tilt.x)) - RIG.NECK_OFFSET
	_move_bone(skeleton, "Neck" + suffix, turned)
	var neck = skeleton.find_bone("Neck" + suffix).get_pose()
	neck.set_rotation(neck.get_rotation() - tilt.x * RIG.HEAD_LEAN_SHARE - tilt.y)
	_turn_bone(skeleton, "ear_l1" + suffix, -lift.y)
	_turn_bone(skeleton, "ear_r1" + suffix, lift.y)

	skeleton.update_world_transform(RIG.PHYSICS_NONE)
	var weight: Vector2 = pose[POSES.Part.ARM_WEIGHT]
	_reach(skeleton, "l", suffix, pose[POSES.Part.ARM_FRONT], weight.x)
	_reach(skeleton, "r", suffix, pose[POSES.Part.ARM_BACK], weight.y)


func _current_pose() -> PackedVector2Array:
	var progress := 1.0 if _duration <= 0.0 else clampf(_elapsed / _duration, 0.0, 1.0)
	var pose: PackedVector2Array = POSES.sample(_clip_name, _from, progress)
	var strength := float(_clip.tremble) * progress
	if strength > 0.0:
		var angle := _elapsed * TREMBLE_RADIANS_PER_SECOND
		pose[POSES.Part.HIP].x += sin(angle) * strength
		pose[POSES.Part.ARM_FRONT].x += sin(angle * 1.3) * strength
		pose[POSES.Part.ARM_BACK].x += cos(angle) * strength
	return pose


func _reach(skeleton: Object, side: String, suffix: String, arm: Vector2, weight: float) -> void:
	var upper = skeleton.find_bone("arm_" + side + suffix)
	var lower = skeleton.find_bone("forearm_" + side + suffix)
	var shoulder = upper.get_applied_pose()
	var elbow = lower.get_pose()
	var forearm_length: float = lower.get_data().get_length()
	var length := Vector2(elbow.get_x(), elbow.get_y()).length() + forearm_length
	# Skeleton world space points down; poses are authored upward.
	var aim := Vector2.from_angle(deg_to_rad(-arm.x))
	var target := Vector2(shoulder.get_world_x(), shoulder.get_world_y())
	target += aim * length * minf(arm.y, 1.0)
	RIG.solve_arm(skeleton, side, target, weight, suffix)
	# Set outright, not multiplied: the idle clips do not key arm scale.
	upper.get_pose().set_scale_x(lerpf(1.0, maxf(arm.y, 1.0), weight))


func _move_bone(skeleton: Object, bone_name: String, offset: Vector2) -> void:
	var pose = skeleton.find_bone(bone_name).get_pose()
	pose.set_x(pose.get_x() + offset.x)
	pose.set_y(pose.get_y() + offset.y)


func _turn_bone(skeleton: Object, bone_name: String, degrees: float) -> void:
	var pose = skeleton.find_bone(bone_name).get_pose()
	pose.set_rotation(pose.get_rotation() + degrees)
