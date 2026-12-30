class_name MistyGuardianPillar
extends MistyGimmickProp

signal defense_completed
signal defense_failed

enum DefenseState { READY, DEFENDING, RESETTING, COMPLETED }

const DEFAULT_ATTACKER := preload("res://gameplay/enemies/mushroom/mushroom.tscn")
const RESET_SECONDS := 1.25
const COMPLETION_COLOR := Color(1.0, 0.84, 0.30)
const BROKEN_COLOR := Color(1.0, 0.35, 0.28)

@export_group("Defense")
@export_range(1.0, 120.0, 0.5, "suffix:s") var defense_seconds: float = 30.0
## All spawns in a wave fire together. Offsets are relative to the pillar.
@export var defense_waves: Array[RaidWave] = []
@export var attacker_scene: PackedScene = DEFAULT_ATTACKER
@export var spawn_offsets := PackedVector3Array([
	Vector3(4, 0, 0), Vector3(-3.5, 0, 1.5), Vector3(0, 0, -4), Vector3(3, 0, 2),
])
@export_range(0.1, 30.0, 0.1, "suffix:s") var spawn_interval_seconds: float = 4.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var acquire_player_seconds: float = 0.25
@export_range(0.0, 2.0, 0.05, "suffix:s") var release_player_seconds: float = 0.25
@export var reward_scene: PackedScene
@export var reward_marker: Marker3D
@export var lockdown_room: BaseRoom
## Raised with the lock. Both stay until the reward chest is opened, or the pillar breaks.
@export var gates: Array[RaidBoulderGate] = []
@export var completion_flag: StringName

var _state: DefenseState = DefenseState.READY
var _remaining: float = 0.0
var _spawn_clock: float = 0.0
var _spawn_index: int = 0
var _attackers: Node3D

@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	super()
	if not completion_flag.is_empty() and _game_manager.has_story_flag(completion_flag):
		_complete_defense.call_deferred(false)


func _physics_process(delta: float) -> void:
	match _state:
		DefenseState.DEFENDING:
			_remaining = maxf(_remaining - delta, 0.0)
			if _remaining <= 0.0:
				_complete_defense()
				return
			_spawn_clock -= delta
			while _spawn_index < _get_wave_count() and _spawn_clock <= 0.0:
				_spawn_wave()
			_show_defense_status()
		DefenseState.RESETTING:
			_remaining -= delta
			if _remaining <= 0.0:
				_reset_defense()


func has_completed_defense() -> bool:
	return _state == DefenseState.COMPLETED


func should_record_destruction() -> bool:
	return false


func receive_damage(damage: DamageContext) -> float:
	if _state == DefenseState.READY and _is_player_hit(damage):
		_start_defense()
		return _confirm_gimmick_hit(damage)
	if (
		_state == DefenseState.DEFENDING
		and damage != null
		and damage.source_team == CombatTeams.ENEMY
	):
		return super.receive_damage(damage)
	return 0.0


func _finish_destroy() -> void:
	_state = DefenseState.RESETTING
	_remaining = RESET_SECONDS
	_set_art_active(false)
	_cue.finish()
	_cue.announce("Pillar broken · try again")
	_clear_attackers()
	_set_room_locked(false)
	defense_failed.emit()


func _start_defense() -> void:
	_state = DefenseState.DEFENDING
	_cue.count_use()
	_set_room_locked(true)
	_remaining = defense_seconds
	_spawn_clock = 0.0
	_spawn_index = 0
	_attackers = Node3D.new()
	_attackers.name = "DefenseAttackers"
	add_child(_attackers)
	_set_art_active(true)
	_show_defense_status()


func _set_room_locked(locked: bool) -> void:
	if lockdown_room == null:
		return
	lockdown_room.set_exits_locked(locked)
	for gate in gates:
		if locked:
			gate.raise()
		else:
			gate.lower()


func _get_wave_count() -> int:
	return spawn_offsets.size() if defense_waves.is_empty() else defense_waves.size()


func _spawn_wave() -> void:
	var wave_index := _spawn_index
	_spawn_index += 1
	_spawn_clock += spawn_interval_seconds
	if defense_waves.is_empty():
		_spawn_attacker(attacker_scene, spawn_offsets[wave_index])
		return
	var wave := defense_waves[wave_index]
	if wave == null:
		return
	for spawn: RaidSpawnSpec in wave.spawns:
		if spawn != null:
			var offset := Vector3(spawn.offset_meters.x, 0.0, spawn.offset_meters.y)
			_spawn_attacker(spawn.scene, offset)


func _spawn_attacker(scene: PackedScene, offset: Vector3) -> void:
	if scene == null:
		return
	var candidate := scene.instantiate()
	var attacker := candidate as EnemyBase
	if attacker == null:
		candidate.free()
		push_warning("MistyGuardianPillar requires an EnemyBase attacker.")
		return
	attacker.position = offset
	_attackers.add_child(attacker)
	attacker.follow_defense_objective(self, acquire_player_seconds, release_player_seconds)


func _clear_attackers() -> void:
	if is_instance_valid(_attackers):
		_attackers.queue_free()
		_attackers = null


func _reset_defense() -> void:
	_health.set_current_hp(max_hp)
	_destroyed = false
	_hurtbox.enabled = true
	_hurtbox.set_deferred("monitorable", true)
	_movement_shape.set_deferred("disabled", false)
	_state = DefenseState.READY
	_cue.reset()


func _complete_defense(earned_now: bool = true) -> void:
	_state = DefenseState.COMPLETED
	_show_completion(COMPLETION_COLOR, earned_now)
	_clear_attackers()
	_cue.finish()
	var chest := _spawn_reward(reward_scene, reward_marker) as TreasureChest
	if earned_now:
		_cue.announce("MISTY_27_DEFENDED")
		if not completion_flag.is_empty():
			_game_manager.set_story_flag(completion_flag)
		if chest != null:
			chest.destroyed.connect(_set_room_locked.bind(false), CONNECT_ONE_SHOT)
		else:
			_set_room_locked(false)
		defense_completed.emit()


## The ring counts the seconds left and reddens as the pillar loses health.
func _show_defense_status() -> void:
	var health := _health.get_current_hp() / max_hp
	_cue.dial(_remaining / defense_seconds, BROKEN_COLOR.lerp(COMPLETION_COLOR, health))
	_cue.say("MISTY_CUE_DEFEND_TIME", GimmickCue.Press.NONE, [ceili(_remaining)])
