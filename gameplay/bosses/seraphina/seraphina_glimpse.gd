class_name SeraphinaGlimpse
extends Node3D
## A silent, harmless look at Seraphina's shape between the warning in room 29 and her arena.
## Place this node where Foxy should be when it starts. Plays once per run.

const BOSS_ID := &"seraphina"
## Once Foxy has met her there is no mystery left to keep up.
const MET_FLAG := &"seraphina_intro_seen"
const WALK_TIMEOUT_SECONDS := 2.5
const FRAME_SECONDS := 1.0
const FRAME_FOV_SCALE := 0.9
const RELEASE_CAMERA_SECONDS := 0.7

@export var shade: SeraphinaMistShade
## Holds Foxy and frames the shape while it is there. Leave empty to let Foxy keep moving.
@export var stage: BossCutsceneStage
@export var seen_flag: StringName
@export_range(1.0, 20.0, 0.5, "suffix:m") var trigger_radius_meters: float = 5.0
## With a stage, Foxy walks up until she is this close to the shape.
@export_range(2.0, 20.0, 0.5, "suffix:m") var stand_distance_meters: float = 8.0
## Where she slithers off to. Zero lets her fade where she stands.
@export var leave_direction := Vector3.LEFT
## She is already on the move when the mist parts, instead of standing still first.
@export var passes_by: bool = false
@export_range(0.1, 3.0, 0.1, "suffix:s") var gather_seconds: float = 0.9
@export_range(0.1, 3.0, 0.1, "suffix:s") var reveal_seconds: float = 0.8
@export_range(0.0, 5.0, 0.1, "suffix:s") var watch_seconds: float = 1.0
@export_range(0.5, 6.0, 0.1, "suffix:s") var leave_seconds: float = 3.0

var _player: Player

@onready var _manager: Node = get_node("/root/GameManager")


func _ready() -> void:
	set_physics_process(false)
	if shade == null or seen_flag.is_empty():
		push_error("SeraphinaGlimpse: assign the shade and its seen flag.")
		return
	if _is_over():
		_remove_scene()
		return
	_begin.call_deferred()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead or _player.is_gameplay_input_blocked():
		return
	if _flat_offset(global_position).length() <= trigger_radius_meters:
		set_physics_process(false)
		_play()


func _is_over() -> bool:
	return (
		_manager.has_story_flag(seen_flag)
		or _manager.has_story_flag(MET_FLAG)
		or bool(_manager.boss_encounters.get(BOSS_ID, {}).get("defeated", false))
	)


func _begin() -> void:
	shade.prewarm()
	while _manager.state != _manager.State.PLAYING:
		await _manager.state_changed
		if not is_inside_tree():
			return
	shade.hide_now()
	_player = _manager.player as Player
	set_physics_process(true)


func _play() -> void:
	_manager.set_story_flag(seen_flag)
	var offset := _flat_offset(shade.global_position)
	var toward_player := offset.normalized() if not offset.is_zero_approx() else Vector3.BACK
	if stage != null:
		_hold_player(offset, toward_player)
	if passes_by:
		shade.slither(leave_direction)
	await shade.gather(toward_player, gather_seconds, reveal_seconds)
	if watch_seconds > 0.0:
		await create_tween().tween_interval(watch_seconds).finished
	if leave_direction.is_zero_approx():
		await shade.fade(leave_seconds)
	else:
		await shade.leave(leave_direction, leave_seconds)
	if stage != null:
		stage.finish(RELEASE_CAMERA_SECONDS)


func _hold_player(offset: Vector3, toward_player: Vector3) -> void:
	var distance := minf(offset.length(), stand_distance_meters)
	var mark := shade.global_position + toward_player * distance
	mark.y = _player.global_position.y
	stage.begin(_player)
	stage.frame_camera(mark.lerp(shade.global_position, 0.5), FRAME_FOV_SCALE, FRAME_SECONDS)
	stage.walk_player_to(mark, WALK_TIMEOUT_SECONDS)


func _flat_offset(from: Vector3) -> Vector3:
	var offset := _player.global_position - from
	offset.y = 0.0
	return offset


func _remove_scene() -> void:
	shade.queue_free()
	if stage != null:
		stage.queue_free()
	queue_free()
