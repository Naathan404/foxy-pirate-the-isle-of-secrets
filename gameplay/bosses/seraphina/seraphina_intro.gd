extends Node
## Stages the first meeting and skips the dialogue on a retry.

const INTRO_FLAG := &"seraphina_intro_seen"
const TIMELINE := "res://dialog/bosses/seraphina/seraphina_intro.dtl"
const TRIGGER_RADIUS_METERS := 13.0
const CAMERA_FRAME_SECONDS := 0.9
const CAMERA_RELEASE_SECONDS := 0.7
const CAMERA_FOV_SCALE := 0.86
const CAMERA_BOSS_BIAS := 0.6
const HEALTH_FILL_SECONDS := 1.2

@export var boss: SeraphinaBoss
@export var encounter: BossEncounter
@export var stage: BossCutsceneStage

var _player: Player
var _armed := false
var _started := false
var _health_tween: Tween


func _ready() -> void:
	set_physics_process(false)
	if not is_instance_valid(boss) or boss.is_queued_for_deletion():
		return
	if not is_instance_valid(encounter) or not is_instance_valid(stage):
		push_error("Seraphina intro requires its boss, encounter and cutscene stage")
		return
	encounter.starts_fight_on_entry = false
	boss._set_hurtbox_enabled(false)
	encounter.player_entered.connect(_on_player_entered)
	boss.fight_started.connect(_on_fight_started)


func _physics_process(_delta: float) -> void:
	if not _armed or not is_instance_valid(_player) or not is_instance_valid(boss):
		return
	if _player.dead or _player.is_gameplay_input_blocked():
		return
	var offset := _player.global_position - boss.global_position
	offset.y = 0.0
	if offset.length() > TRIGGER_RADIUS_METERS:
		return
	_armed = false
	set_physics_process(false)
	var away := offset.normalized() if not offset.is_zero_approx() else Vector3.FORWARD
	stage.begin(_player)
	boss.get_visual_bridge().play_state(SeraphinaVisualBridge.VisualState.COILED_IDLE, away)
	var focus := _player.global_position.lerp(boss.global_position, CAMERA_BOSS_BIAS)
	stage.frame_camera(focus, CAMERA_FOV_SCALE, CAMERA_FRAME_SECONDS)
	_start_dialogue_or_fight()


func _on_player_entered(player: Player) -> void:
	if _started or _armed:
		return
	_player = player
	_armed = true
	set_physics_process(true)


func _start_dialogue_or_fight() -> void:
	if _started:
		return
	var is_first_meeting: bool = not get_node("/root/GameManager").has_story_flag(INTRO_FLAG)
	if is_first_meeting and not encounter.is_rematch:
		stage.dialogue_finished.connect(_on_dialogue_finished, CONNECT_ONE_SHOT)
		if stage.play_dialogue(TIMELINE):
			return
		stage.dialogue_finished.disconnect(_on_dialogue_finished)
	_begin_fight_intro()


func _on_dialogue_finished() -> void:
	get_node("/root/GameManager").set_story_flag(INTRO_FLAG)
	_begin_fight_intro()


func _begin_fight_intro() -> void:
	if _started or not is_instance_valid(boss):
		return
	_started = true
	stage.finish(CAMERA_RELEASE_SECONDS)
	boss.play_health_intro(HEALTH_FILL_SECONDS)
	_health_tween = create_tween()
	_health_tween.tween_interval(HEALTH_FILL_SECONDS)
	_health_tween.tween_callback(_start_fight)


func _start_fight() -> void:
	if is_instance_valid(boss) and not boss.dead and is_instance_valid(_player) and not _player.dead:
		boss._set_hurtbox_enabled(true)
		boss.start_fight(_player)


func _on_fight_started() -> void:
	_armed = false
	_started = true
	set_physics_process(false)
	if _health_tween != null and _health_tween.is_valid():
		_health_tween.kill()
	stage._end_dialogue()
	stage.finish(0.0)
	boss._set_hurtbox_enabled(true)
