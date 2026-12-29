class_name RaidStage
extends Node3D
## One stage of a raid. Starts from an activation area or a scripted trigger, plays its
## scripted waves out of the ground one after another, and reports when the last enemy is
## gone, including the eggs and hatchlings an elite crab left behind. Completion is kept in
## `GameManager.story_flags` and written to the run's save at once, so a cleared island never
## fights again; dying mid-fight restarts the island from its first wave.

signal started
signal wave_started(number: int)
signal cleared

const MUSHROOM_BROOD := preload("res://gameplay/enemies/mushroom/mushroom_brood.gd")
const MUSIC_GROUP := &"intense_raid_music"

## Story flag set when this stage is cleared. Unique per stage, e.g.
## `coral_valley_room_18_west_cleared`.
@export var stage_id: StringName = &""
## Switch from the exploration playlist to battle music between started and cleared.
@export var intense_music := false
## While this stage fights, `RaidLockdown` locks the room exits and raises its gates. Turn
## off for a stage that is only reachable from inside an already cleared area.
@export var locks_room: bool = true
@export var activation_area: Area3D
## External triggers call start_manually() when the player activates them.
@export var manual_activation: bool = false
## Optional. When set, breaking this chest open starts the fight. The activation area then
## only counts once the chest is already open: an opened chest stays open, so a Foxy who died
## or left mid-fight restarts the raid by walking back to it.
@export var trigger_chest: TreasureChest
## Optional. The activation area only counts once this story flag is set (a cell has been
## unlocked). The flag stays, so a Foxy who died mid-fight restarts by walking back in.
@export var required_flag: StringName = &""
## A won stage is written to the save at once, together with `required_flag`. List here any
## other story flag the win depends on, so a loaded game never holds the win without it.
@export var saved_with_flags: Array[StringName] = []
@export var spawner: RaidGroundSpawner
@export var wait_for_mushroom_brood := false
## Only for waves with `arrives_on_ebb`: the room's tide that brings them.
@export var tide: FlatTideController
## The tide's own clock runs this much faster from the start of the fight until the stage
## is cleared, so a surf wave is not a long wait.
@export_range(0.5, 4.0, 0.1) var tide_speed_while_fighting: float = 1.0
## Played in order; each starts once the previous one is defeated, or nearly so (see
## `RaidWave.enemies_left_to_start`).
@export var waves: Array[RaidWave] = []
@export_range(0.0, 5.0, 0.1, "suffix:s") var wave_pause_seconds: float = 1.0
## How long Foxy must stay inside the activation area before the fight starts. Arriving
## in a room spawns Foxy at the origin for a moment before moving them to the door, so
## a plain enter signal would start the raid while Foxy is still on the pier.
@export_range(0.0, 2.0, 0.05, "suffix:s") var activation_dwell_seconds: float = 0.25
## Safety net: once only an elite's brood is left and none of it has been hurt for this long,
## it crumbles, so a crab stranded out of reach cannot keep the room locked.
@export_range(5.0, 60.0, 1.0, "suffix:s") var stranded_brood_seconds: float = 20.0

var _active: bool = false
var _dwell_elapsed_seconds: float = 0.0
var _wave_index: int = -1
var _spawn_complete: bool = false
var _advancing: bool = false
## Enemies and unhatched eggs still to be dealt with, by instance id.
var _living: Dictionary[int, Node] = {}
var _brood: Dictionary[int, bool] = {}
var _stalled_seconds: float = 0.0
var _stalled_state := Vector2.ZERO


func _ready() -> void:
	if intense_music:
		add_to_group(MUSIC_GROUP)
	set_physics_process(false)
	if not _is_configured():
		return
	if is_cleared():
		_disable_activation_area()
		return
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	spawner.wave_spawn_finished.connect(_on_spawn_finished)
	if manual_activation:
		return
	if trigger_chest != null:
		# Deferred: the chest breaks inside a physics callback, and starting locks doors.
		trigger_chest.destroyed.connect(_start, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _active:
		_watch_stranded_brood(delta)
		if wait_for_mushroom_brood and _living.is_empty():
			_try_advance()
		return
	if is_instance_valid(trigger_chest) and not trigger_chest.is_opened():
		return
	if _is_waiting_for_flag():
		return
	var player := get_node("/root/GameManager").player as Player
	if not is_instance_valid(player) or player.dead or not activation_area.overlaps_body(player):
		_dwell_elapsed_seconds = 0.0
		return
	_dwell_elapsed_seconds += delta
	if _dwell_elapsed_seconds >= activation_dwell_seconds:
		_start()


func is_cleared() -> bool:
	return get_node("/root/GameManager").story_flags.get(stage_id, false)


func start_manually() -> void:
	if manual_activation and _is_configured():
		_start()


## Counts `node` among the enemies of the wave until it is gone: a coffin that must be broken.
func hold_for(node: Node) -> void:
	_track(node)


func _is_waiting_for_flag() -> bool:
	return (
		not required_flag.is_empty()
		and not get_node("/root/GameManager").has_story_flag(required_flag)
	)


func _is_configured() -> bool:
	if (
		stage_id.is_empty()
		or (not manual_activation and activation_area == null)
		or spawner == null
		or waves.is_empty()
		or waves.has(null)
	):
		push_error("RaidStage: assign an id, activation method, spawner and at least one wave.")
		return false
	if tide == null and waves.any(func(wave: RaidWave) -> bool: return wave.arrives_on_ebb):
		push_error("RaidStage: a wave that arrives on the ebb needs a tide.")
		return false
	return true


func _start() -> void:
	if _active or is_cleared():
		return
	_active = true
	set_physics_process(true)
	_set_tide_speed(tide_speed_while_fighting)
	started.emit()
	_begin_next_wave()


func _begin_next_wave() -> void:
	_wave_index += 1
	_spawn_complete = false
	_advancing = false
	if waves[_wave_index].arrives_on_ebb:
		tide.state_changed.connect(_on_tide_state_changed)
		tide.hurry_next_tide()
		return
	_spawn_current_wave()


func _spawn_current_wave() -> void:
	if not spawner.spawn_wave(waves[_wave_index]):
		return
	wave_started.emit(_wave_index + 1)


# A tide only returns to LOW once its water has pulled all the way back.
func _on_tide_state_changed(state: FlatTideController.State) -> void:
	if state != FlatTideController.State.LOW:
		return
	tide.state_changed.disconnect(_on_tide_state_changed)
	_spawn_current_wave()


func _set_tide_speed(speed: float) -> void:
	if tide != null:
		tide.cycle_speed = speed


func _on_enemy_spawned(enemy: EnemyBase, _is_elite: bool) -> void:
	_track_enemy(enemy)


func _track_enemy(enemy: EnemyBase) -> void:
	_track(enemy)
	enemy.died.connect(_on_enemy_removed.bind(enemy.get_instance_id()), CONNECT_ONE_SHOT)
	if enemy is EliteCrab:
		(enemy as EliteCrab).egg_launched.connect(_on_egg_launched)


# The hatchling is tracked before its egg leaves, so the count never dips in between.
func _on_egg_launched(egg: CrabEgg) -> void:
	_track(egg)
	_brood[egg.get_instance_id()] = true
	egg.hatched.connect(_on_egg_hatched)


func _on_egg_hatched(crab: Crab) -> void:
	_brood[crab.get_instance_id()] = true
	_track_enemy(crab)


# A fall into the void or a smashed egg frees the node without dying; both count as gone.
func _track(node: Node) -> void:
	var id := node.get_instance_id()
	_living[id] = node
	node.tree_exiting.connect(_on_enemy_removed.bind(id), CONNECT_ONE_SHOT)


func _watch_stranded_brood(delta: float) -> void:
	if _living.is_empty() or not _living.keys().all(func(id: int) -> bool: return _brood.has(id)):
		_stalled_seconds = 0.0
		return
	# Count and total health: either changing means Foxy is still getting at them.
	var state := Vector2(_living.size(), 0.0)
	for node: Node in _living.values():
		if node is EnemyBase:
			state.y += (node as EnemyBase).hp.current_hp
	if state != _stalled_state:
		_stalled_state = state
		_stalled_seconds = 0.0
		return
	_stalled_seconds += delta
	if _stalled_seconds < stranded_brood_seconds:
		return
	_stalled_seconds = 0.0
	for node: Node3D in _living.values():
		CrabBroodVfx.burst(node.get_parent(), node.global_position, 1.2)
		node.queue_free()


func _on_enemy_removed(id: int) -> void:
	_living.erase(id)
	_try_advance.call_deferred()


func _on_spawn_finished() -> void:
	_spawn_complete = true
	_try_advance.call_deferred()


func _try_advance() -> void:
	# Leaving the room (death, exit) frees every enemy; that is not a cleared wave.
	if not is_inside_tree():
		return
	if not _active or _advancing or not _spawn_complete or spawner.has_extras_on_the_way():
		return
	var has_next := _wave_index + 1 < waves.size()
	# The last wave has to be wiped out; earlier ones may hand over early.
	if not has_next and wait_for_mushroom_brood and MUSHROOM_BROOD.has_live_brood(get_tree()):
		return
	var may_remain := waves[_wave_index + 1].enemies_left_to_start if has_next else 0
	if _living.size() > may_remain:
		return
	_advancing = true
	if has_next:
		# A tween bound to this node pauses with the game and is dropped with the room.
		await create_tween().tween_interval(wave_pause_seconds).finished
		_begin_next_wave()
		return
	_active = false
	set_physics_process(false)
	_set_tide_speed(1.0)
	var manager := get_node("/root/GameManager")
	manager.set_story_flag(stage_id)
	var kept: Array[StringName] = [stage_id, required_flag]
	kept.append_array(saved_with_flags)
	manager.keep_flags_in_save(kept)
	_disable_activation_area()
	cleared.emit()


func _disable_activation_area() -> void:
	if activation_area != null:
		activation_area.set_deferred("monitoring", false)
