class_name SeraphinaIntroTalk
extends Node
## The first meeting with Seraphina: Foxy walks up, asks about the key, and the fight starts on
## Seraphina's last word. Neither side can be hurt until then. It plays once per run; on a retry
## or a rematch the fight starts as soon as Foxy enters, as `BossEncounter` does by itself.

signal intro_finished

const SEEN_FLAG := &"seraphina_intro_seen"
const TIMELINE := "res://dialog/bosses/seraphina/intro.dtl"
const WALK_TIMEOUT_SECONDS := 4.0
const FRAME_SECONDS := 0.9
const FRAME_FOV_SCALE := 0.86
## Where the shot centres, from Foxy (0) to Seraphina (1).
const FRAME_BOSS_BIAS := 0.6
const RELEASE_CAMERA_SECONDS := 0.7

@export var boss: SeraphinaBoss
@export var encounter: BossEncounter
@export var stage: BossCutsceneStage
## The scene starts when Foxy gets this close to Seraphina.
@export_range(5.0, 25.0, 0.5, "suffix:m") var trigger_radius_meters: float = 14.0
## Where Foxy stops to talk.
@export_range(3.0, 15.0, 0.5, "suffix:m") var talk_distance_meters: float = 9.5

var _player: Player
var _holding := false


func _ready() -> void:
	set_physics_process(false)
	if boss == null or encounter == null or stage == null:
		push_error("SeraphinaIntroTalk: assign the boss, the encounter and the stage.")
		return
	# BossEncounter, earlier in the tree, has already removed a beaten boss.
	if boss.is_queued_for_deletion() or encounter.is_rematch:
		return
	if get_node("/root/GameManager").has_story_flag(SEEN_FLAG):
		return
	encounter.starts_fight_on_entry = false
	_set_untouchable(true)
	encounter.player_entered.connect(_on_player_entered)
	boss.fight_started.connect(_on_fight_started)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player) or _player.dead or _player.is_gameplay_input_blocked():
		return
	var offset := _player.global_position - boss.global_position
	offset.y = 0.0
	if offset.length() <= trigger_radius_meters:
		set_physics_process(false)
		_play(offset)


func _on_player_entered(player: Player) -> void:
	if not _holding or stage.is_active():
		return
	_player = player
	set_physics_process(true)


func _play(from_boss: Vector3) -> void:
	var away := from_boss.normalized() if not from_boss.is_zero_approx() else Vector3.FORWARD
	var mark := boss.global_position + away * minf(from_boss.length(), talk_distance_meters)
	mark.y = _player.global_position.y
	stage.begin(_player)
	var shot := mark.lerp(boss.global_position, FRAME_BOSS_BIAS)
	shot.y = mark.y
	stage.frame_camera(shot, FRAME_FOV_SCALE, FRAME_SECONDS)
	stage.walk_player_to(mark, WALK_TIMEOUT_SECONDS)
	await stage.walk_finished
	if not _holding:
		return
	if stage.play_dialogue(TIMELINE):
		await stage.dialogue_finished
		if not _holding:
			return
		get_node("/root/GameManager").set_story_flag(SEEN_FLAG)
	stage.finish(RELEASE_CAMERA_SECONDS)
	if is_instance_valid(_player) and not _player.dead:
		boss.start_fight(_player)
	intro_finished.emit()


## Also runs when something else, such as a debug tool, starts the fight before the talk is over.
func _on_fight_started() -> void:
	if not _holding:
		return
	set_physics_process(false)
	_set_untouchable(false)
	if stage.is_active():
		stage.finish(RELEASE_CAMERA_SECONDS)


func _set_untouchable(held: bool) -> void:
	_holding = held
	if is_instance_valid(boss.hurtbox):
		boss.hurtbox.enabled = not held
		boss.hurtbox.set_deferred(&"monitorable", not held)
