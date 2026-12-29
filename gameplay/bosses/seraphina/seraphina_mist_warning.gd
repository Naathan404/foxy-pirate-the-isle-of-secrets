class_name SeraphinaMistWarning
extends Node
## Foxy's first steps into Misty Swamp: a shape in the mist tells her to turn back and slithers
## off, Pico flies down to talk it away, and only once he has left do the room's enemies climb out
## of the ground. Plays once per run; later visits find the enemies in place.

const SEEN_FLAG := &"seraphina_mist_warning_seen"
## Runs that already went past this room do not get its opening afterwards.
const PASSED_FLAGS: Array[StringName] = [
	SEEN_FLAG,
	&"pico_misty_plants_taught",
	&"seraphina_intro_seen",
]
const BOSS_ID := &"seraphina"
const WARNING_TIMELINE := "res://dialog/bosses/seraphina/mist_warning.dtl"
const AFTER_TIMELINE := "res://dialog/bosses/seraphina/mist_warning_after.dtl"
const BURST_EFFECT := preload("res://world/gimmick/raid/ground_burst_effect.tscn")
const BURROW_SOUND := preload("res://assets/audio/world/stone_break.wav")
const BURROW_VOLUME_DB := -17.0

const WALK_TIMEOUT_SECONDS := 4.0
const GATHER_SECONDS := 1.3
const REVEAL_SECONDS := 1.1
const LEAVE_SECONDS := 4.0
## Foxy speaks up once she is on her way, not after the mist is gone.
const LAST_LINE_DELAY_SECONDS := 1.9
const FRAME_SECONDS := 1.2
const FRAME_FOV_SCALE := 0.9
const RELEASE_CAMERA_SECONDS := 0.7

const CRACK_SECONDS := 1.0
const RISE_STAGGER_SECONDS := 0.3
const RISE_SECONDS := 0.45
const RISE_DEPTH_METERS := 1.2
const RISE_SQUASH_SCALE := Vector3(1.25, 0.55, 1.25)
## An enemy waits in its open crack while Foxy stands on it.
const RISE_CLEARANCE_METERS := 1.6
const CRACK_SHAKE_PIXELS := 1.5
const RISE_SHAKE_PIXELS := 3.0
const SHAKE_SECONDS := 0.3

@export var shade: SeraphinaMistShade
@export var stage: BossCutsceneStage
@export var enemies_root: Node3D
@export var pico_guide: PicoMistyPlantsGuide
## The scene starts when Foxy gets this close to the shape's spot.
@export_range(5.0, 25.0, 0.5, "suffix:m") var trigger_radius_meters: float = 13.5
@export_range(3.0, 20.0, 0.5, "suffix:m") var talk_distance_meters: float = 9.0
## Where she slithers off to, deeper into the swamp.
@export var leave_direction := Vector3.LEFT

var _player: Player
var _hidden_enemies: Array[EnemyBase] = []

@onready var _manager: Node = get_node("/root/GameManager")


func _ready() -> void:
	set_physics_process(false)
	if shade == null or stage == null or enemies_root == null or pico_guide == null:
		push_error("SeraphinaMistWarning: assign the shade, stage, enemies and Pico's guide.")
		return
	if _has_passed():
		_remove_scene()
		return
	_hide_enemies()
	_begin.call_deferred()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead or _player.is_gameplay_input_blocked():
		return
	if _offset_from_shade().length() <= trigger_radius_meters:
		set_physics_process(false)
		_play()


func _has_passed() -> bool:
	for flag in PASSED_FLAGS:
		if _manager.has_story_flag(flag):
			return true
	return bool(_manager.boss_encounters.get(BOSS_ID, {}).get("defeated", false))


func _begin() -> void:
	shade.prewarm()
	while _manager.state != _manager.State.PLAYING:
		await _manager.state_changed
		if not is_inside_tree():
			return
	shade.hide_now()
	_player = _manager.player as Player
	# Coming back from deeper in the swamp there is no one left to turn away.
	if not is_instance_valid(_player) or _offset_from_shade().dot(leave_direction) > 0.0:
		_show_enemies_in_place()
		_remove_scene()
		return
	set_physics_process(true)


func _play() -> void:
	var offset := _offset_from_shade()
	var toward_player := offset.normalized() if not offset.is_zero_approx() else -leave_direction
	var mark := shade.global_position + toward_player * minf(offset.length(), talk_distance_meters)
	mark.y = _player.global_position.y
	stage.begin(_player)
	stage.frame_camera(mark.lerp(shade.global_position, 0.5), FRAME_FOV_SCALE, FRAME_SECONDS)
	stage.walk_player_to(mark, WALK_TIMEOUT_SECONDS)
	await shade.gather(toward_player, GATHER_SECONDS, REVEAL_SECONDS)
	if stage.play_dialogue(WARNING_TIMELINE):
		await stage.dialogue_finished
	_manager.set_story_flag(SEEN_FLAG)
	shade.leave(leave_direction, LEAVE_SECONDS)
	await create_tween().tween_interval(LAST_LINE_DELAY_SECONDS).finished
	if stage.play_dialogue(AFTER_TIMELINE):
		await stage.dialogue_finished
	if is_instance_valid(shade):
		await shade.tree_exited
	if not is_inside_tree():
		return
	# Pico takes hold of Foxy in the same frame, so she never gets loose in between.
	stage.finish(RELEASE_CAMERA_SECONDS)
	await pico_guide.play_after_warning()
	if not is_inside_tree():
		return
	for enemy in _hidden_enemies:
		_raise(enemy)
		await create_tween().tween_interval(RISE_STAGGER_SECONDS).finished


func _offset_from_shade() -> Vector3:
	var offset := _player.global_position - shade.global_position
	offset.y = 0.0
	return offset


func _remove_scene() -> void:
	shade.queue_free()
	stage.queue_free()
	queue_free()


## Off the "enemy" group too, so nothing aims at or waits for an enemy still underground.
func _hide_enemies() -> void:
	for child in enemies_root.get_children():
		var enemy := child as EnemyBase
		if enemy == null:
			continue
		enemy.visible = false
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		enemy.hurtbox.enabled = false
		enemy.remove_from_group(&"enemy")
		_hidden_enemies.append(enemy)


func _show_enemies_in_place() -> void:
	for enemy in _hidden_enemies:
		enemy.add_to_group(&"enemy")
		enemy.visible = true
		_wake(enemy)


func _raise(enemy: EnemyBase) -> void:
	enemy.add_to_group(&"enemy")
	var crack := BURST_EFFECT.instantiate() as GroundBurstEffect
	enemies_root.add_child(crack)
	crack.global_position = enemy.global_position
	crack.play(false, CRACK_SECONDS)
	get_node("/root/AudioManager").play_sfx_3d(
		BURROW_SOUND, enemy.global_position, BURROW_VOLUME_DB
	)
	_shake(CRACK_SHAKE_PIXELS)
	await create_tween().tween_interval(CRACK_SECONDS).finished
	while _is_foxy_on(enemy.global_position):
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	crack.erupt()
	_shake(RISE_SHAKE_PIXELS)
	var visual := enemy.visual as Node3D
	var rest_position := visual.position
	var rest_scale := visual.scale
	visual.position += Vector3.DOWN * RISE_DEPTH_METERS
	visual.scale *= RISE_SQUASH_SCALE
	# The body stays frozen until it is out, but its idle animation already plays.
	visual.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy.visible = true
	var rise := visual.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	rise.tween_property(visual, "position", rest_position, RISE_SECONDS).set_trans(Tween.TRANS_BACK)
	rise.tween_property(visual, "scale", rest_scale, RISE_SECONDS).set_trans(Tween.TRANS_ELASTIC)
	await rise.finished
	visual.process_mode = Node.PROCESS_MODE_INHERIT
	_wake(enemy)


func _wake(enemy: EnemyBase) -> void:
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	enemy.hurtbox.enabled = true


func _is_foxy_on(point: Vector3) -> bool:
	if not is_instance_valid(_player) or _player.dead:
		return false
	var offset := _player.global_position - point
	return Vector2(offset.x, offset.z).length() < RISE_CLEARANCE_METERS


func _shake(pixels: float) -> void:
	get_node("/root/ScreenShakeController").request(pixels, SHAKE_SECONDS)
