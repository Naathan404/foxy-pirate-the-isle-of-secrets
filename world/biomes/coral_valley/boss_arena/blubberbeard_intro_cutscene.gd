class_name BlubberbeardIntroCutscene
extends Node
## Opening of the Blubberbeard fight. Entering the arena only seals it; once Foxy walks in
## towards the captain she is taken over for a face-to-face talk, then the captain powers up
## while his health bar fills. Neither side can be hurt until the bar is full.
## The talk plays once per run; a retry skips straight from the approach to the power-up.

signal approach_started
signal intro_finished

enum Step { WAITING, ARMED, APPROACH, TALK, CHARGE, DONE }

const WALK_TIMEOUT_SECONDS := 4.0
const FRAME_SECONDS := 0.9
const FRAME_FOV_SCALE := 0.86
## Where the shot centres, from Foxy (0) to the captain (1).
const FRAME_BOSS_BIAS := 0.6
const RELEASE_CAMERA_SECONDS := 0.7
const PULSE_COUNT := 4

@export var boss: BlubberbeardBoss
@export var encounter: BossEncounter
@export var stage: BossCutsceneStage
@export_file("*.dtl") var timeline: String = "res://dialog/bosses/blubberbeard/intro.dtl"
@export var seen_flag: StringName = &"blubberbeard_intro_seen"
## The cutscene starts when Foxy gets this close to the captain.
@export_range(5.0, 25.0, 0.5, "suffix:m") var trigger_radius_meters: float = 13.0
## Where Foxy stops to talk.
@export_range(3.0, 15.0, 0.5, "suffix:m") var talk_distance_meters: float = 6.5
@export_range(0.5, 8.0, 0.1, "suffix:s") var charge_seconds: float = 3.0

var step: Step = Step.WAITING

var _player: Player
var _pulses := 0
var _charge_tween: Tween


func _ready() -> void:
	set_physics_process(false)
	if (
		not is_instance_valid(boss)
		or boss.is_queued_for_deletion()
		or encounter == null
		or stage == null
	):
		step = Step.DONE
		return
	# Claimed here rather than in the room scene: this node is what starts the fight instead.
	encounter.starts_fight_on_entry = false
	boss.activation_enabled = false
	boss.hold_for_cutscene()
	encounter.player_entered.connect(_on_player_entered)
	boss.fight_started.connect(_on_fight_started)


func _physics_process(_delta: float) -> void:
	if step != Step.ARMED or not is_instance_valid(boss):
		return
	if not is_instance_valid(_player) or _player.dead or _player.is_gameplay_input_blocked():
		return
	var offset := _player.global_position - boss.global_position
	offset.y = 0.0
	if offset.length() <= trigger_radius_meters:
		_begin_approach(offset)


func _on_player_entered(player: Player) -> void:
	if step != Step.WAITING:
		return
	_player = player
	step = Step.ARMED
	set_physics_process(true)


func _begin_approach(from_boss: Vector3) -> void:
	step = Step.APPROACH
	approach_started.emit()
	set_physics_process(false)
	var away := from_boss.normalized() if not from_boss.is_zero_approx() else Vector3.LEFT
	var mark := boss.global_position + away * talk_distance_meters
	mark.y = _player.global_position.y
	stage.begin(_player)
	boss.face_point(mark)
	var shot := mark.lerp(boss.global_position, FRAME_BOSS_BIAS)
	shot.y = mark.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	stage.walk_finished.connect(_on_walk_finished, CONNECT_ONE_SHOT)
	stage.walk_player_to(mark, WALK_TIMEOUT_SECONDS)


func _on_walk_finished() -> void:
	if step != Step.APPROACH:
		return
	step = Step.TALK
	if not get_node("/root/GameManager").has_story_flag(seen_flag):
		stage.dialogue_finished.connect(_on_dialogue_finished, CONNECT_ONE_SHOT)
		if stage.play_dialogue(timeline):
			return
		stage.dialogue_finished.disconnect(_on_dialogue_finished)
	_begin_charge()


func _on_dialogue_finished() -> void:
	if step != Step.TALK:
		return
	get_node("/root/GameManager").set_story_flag(seen_flag)
	_begin_charge()


func _begin_charge() -> void:
	step = Step.CHARGE
	stage.finish(RELEASE_CAMERA_SECONDS)
	_pulses = 0
	boss.play_health_intro(charge_seconds)
	_charge_tween = create_tween()
	_charge_tween.tween_method(_charge, 0.0, 1.0, charge_seconds)
	_charge_tween.tween_callback(_start_fight)


func _charge(progress: float) -> void:
	if not is_instance_valid(boss):
		return
	boss.show_power_up(progress)
	if progress * PULSE_COUNT >= _pulses:
		_pulses += 1
		boss.feedback.emit_skill_cue(&"power_up", boss.global_position, progress)


func _start_fight() -> void:
	if not is_instance_valid(boss) or boss.dead:
		return
	if not is_instance_valid(_player) or _player.dead:
		return
	step = Step.DONE
	boss.release_from_cutscene()
	boss.start_fight(_player)
	intro_finished.emit()


# Something else started the fight (debug tools): drop the cutscene and free both sides.
func _on_fight_started() -> void:
	if step == Step.DONE:
		return
	step = Step.DONE
	set_physics_process(false)
	if _charge_tween != null and _charge_tween.is_valid():
		_charge_tween.kill()
	stage.finish(0.0)
	boss.release_from_cutscene()
