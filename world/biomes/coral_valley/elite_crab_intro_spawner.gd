extends RaidGroundSpawner
## Room 02's first elite reveal. The emergence completes before combat is released.

const CUTSCENE_STAGE := preload("res://world/biomes/coral_valley/boss_arena/boss_cutscene_stage.gd")
const INTRO_TIMELINE := "res://dialog/world/room_02/elite_crab_intro.dtl"
const CAMERA_PAN_SECONDS := 0.8
const CAMERA_RETURN_SECONDS := 0.75
const CAMERA_FOV_SCALE := 0.75
const CAMERA_FOCUS_HEIGHT_METERS := 1.5
const CUTSCENE_STATE_PRIORITY := 100

var _introduced := false
var _introducing := false
var _stage: BossCutsceneStage
var _held_enemies: Array[Dictionary] = []
var _previous_process_mode: ProcessMode


func _ready() -> void:
	super()
	_stage = CUTSCENE_STAGE.new()
	# The spawner and its pending wave wait, but the camera and idle art keep playing.
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_stage)
	_stage.dialogue_finished.connect(_return_to_combat)


func _exit_tree() -> void:
	_introducing = false
	_release_enemies()
	if is_instance_valid(_stage):
		_stage.finish(0.0)


func _finish_emerge(enemy: EnemyBase) -> void:
	if _introduced or not enemy is EliteCrab:
		super(enemy)
		return
	var player := get_node("/root/GameManager").player as Player
	if not is_instance_valid(player) or player.dead:
		super(enemy)
		return
	_introduced = true
	_introducing = true
	_previous_process_mode = process_mode
	process_mode = Node.PROCESS_MODE_DISABLED
	# Other survivors cannot attack Foxy while the camera is looking away.
	for candidate in get_tree().get_nodes_in_group(&"enemy"):
		if candidate is EnemyBase and not candidate.dead:
			_hold_enemy(candidate)
	_stage.begin(player)
	_stage.frame_camera(
		enemy.global_position + Vector3.UP * CAMERA_FOCUS_HEIGHT_METERS,
		CAMERA_FOV_SCALE,
		CAMERA_PAN_SECONDS
	)
	await _stage.create_tween().tween_interval(CAMERA_PAN_SECONDS).finished
	if not _stage.play_dialogue(INTRO_TIMELINE):
		_return_to_combat()


func _hold_enemy(enemy: EnemyBase) -> void:
	var held := {
		"enemy": enemy,
		"process_mode": enemy.process_mode,
		"visual_process_mode": enemy.visual.process_mode,
		"hurtbox_enabled": enemy.hurtbox.enabled,
		"state": enemy.fsm.next_state,
	}
	_held_enemies.append(held)
	enemy.request_state(&"idle", CUTSCENE_STATE_PRIORITY)
	enemy.fsm._update(0.0)
	enemy.velocity = Vector3.ZERO
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.visual.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy.play_directional_animation(&"idle")
	enemy.hurtbox.enabled = false


func _return_to_combat() -> void:
	if not _introducing:
		return
	_introducing = false
	var player := get_node("/root/GameManager").player as Player
	if is_instance_valid(player):
		_stage.frame_camera(player.global_position, 1.0, CAMERA_RETURN_SECONDS)
	await _stage.create_tween().tween_interval(CAMERA_RETURN_SECONDS).finished
	_stage.finish(0.0)
	_release_enemies()
	process_mode = _previous_process_mode


func _release_enemies() -> void:
	for held in _held_enemies:
		var enemy: EnemyBase = held.enemy
		if not is_instance_valid(enemy):
			continue
		enemy.process_mode = held.process_mode
		enemy.visual.process_mode = held.visual_process_mode
		enemy.hurtbox.enabled = held.hurtbox_enabled
		if is_instance_valid(held.state):
			enemy.fsm.change_state(held.state)
		# The elite was held before the base spawner could finish its emergence.
		if enemy is EliteCrab:
			super._finish_emerge(enemy)
	_held_enemies.clear()
