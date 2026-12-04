class_name DeathGoldRecovery
extends Node
## Owns one recoverable purse for the run, independently of room resets and respawns.

const BAG_SCENE := preload("res://gameplay/economy/death_gold_bag.tscn")
const LESSON := preload("res://gameplay/npcs/pico/pico_death_lesson.gd")
const TUTORIAL_COMPLETED := &"pico_cove_completed"
const LESSON_COMPLETED := &"pico_death_taught"
const GOLD_DIVISOR := 2
const GROUND_MASK := 1
const GROUND_PROBE_UP := 0.8
const GROUND_PROBE_DOWN := 3.0
const GROUND_CLEARANCE := 0.04
const SAFE_SAMPLE_SECONDS := 0.15

var gold: int = 0
var scene_path: String = ""
var bag_position := Vector3.ZERO
var lesson_pending := false
var last_lost_gold: int = 0
var _session: Node
var _bag: ItemPickup
var _lesson: Node
var _recovering := false
var _waiting_for_respawn := false
var _safe_scene := ""
var _safe_position := Vector3.ZERO
var _sample_elapsed := 0.0


func setup(session: Node) -> void:
	_session = session
	_session.scene_transition_finished.connect(_on_arrival)


func _physics_process(delta: float) -> void:
	if _session == null or not is_instance_valid(_session.player):
		return
	var actor: Player = _session.player
	if actor.dead:
		return
	_sample_elapsed += delta
	if _sample_elapsed >= SAFE_SAMPLE_SECONDS and not actor.falling_into_void:
		_sample_elapsed = 0.0
		var ground := _ground_at(actor)
		if not ground.is_empty() and actor.is_on_floor():
			_safe_scene = actor.get_tree().current_scene.scene_file_path
			_safe_position = ground.position + Vector3.UP * GROUND_CLEARANCE
	if (
		lesson_pending
		and not _waiting_for_respawn
		and not is_instance_valid(_lesson)
		and _session.state == _session.State.PLAYING
		and not get_tree().paused
	):
		_lesson = Node3D.new()
		_lesson.set_script(LESSON)
		get_tree().current_scene.add_child(_lesson)
		_lesson.finished.connect(_on_lesson_finished)
		_lesson.begin(_session, actor, last_lost_gold, scene_path)


func record_death(actor: Player) -> void:
	if not _session.has_story_flag(TUTORIAL_COMPLETED):
		return
	_clear_bag_node()
	var balance: int = _session.gold_wallet.get_balance()
	gold = balance / GOLD_DIVISOR
	scene_path = get_tree().current_scene.scene_file_path if gold > 0 else ""
	bag_position = _death_position(actor)
	last_lost_gold = gold
	_session.gold_wallet.try_spend(gold)
	lesson_pending = not _session.has_story_flag(LESSON_COMPLETED)
	_waiting_for_respawn = true


func recover(pickup: ItemPickup) -> bool:
	if pickup != _bag or gold <= 0 or _recovering:
		return false
	_recovering = true
	if not _session.gold_wallet.add_gold(gold):
		_recovering = false
		return false
	gold = 0
	scene_path = ""
	_bag = null
	_recovering = false
	return true


func reset() -> void:
	_clear_bag_node()
	if is_instance_valid(_lesson):
		_lesson.queue_free()
	_lesson = null
	gold = 0
	scene_path = ""
	bag_position = Vector3.ZERO
	lesson_pending = false
	last_lost_gold = 0
	_recovering = false
	_waiting_for_respawn = false
	_safe_scene = ""
	_safe_position = Vector3.ZERO
	_sample_elapsed = 0.0


func get_save_data() -> Dictionary:
	return {
		"gold": gold,
		"scene": scene_path,
		"position": [bag_position.x, bag_position.y, bag_position.z],
		"lesson_pending": lesson_pending,
		"last_lost_gold": last_lost_gold,
	}


func restore(data: Dictionary) -> void:
	reset()
	gold = int(data.get("gold", 0))
	scene_path = String(data.get("scene", ""))
	var point: Array = data.get("position", [0.0, 0.0, 0.0])
	bag_position = Vector3(float(point[0]), float(point[1]), float(point[2]))
	lesson_pending = bool(data.get("lesson_pending", false))
	_waiting_for_respawn = lesson_pending
	last_lost_gold = int(data.get("last_lost_gold", 0))


func _on_arrival() -> void:
	_waiting_for_respawn = false
	_clear_bag_node()
	if gold <= 0 or get_tree().current_scene.scene_file_path != scene_path:
		return
	_bag = BAG_SCENE.instantiate() as ItemPickup
	_bag.set("recovery", self)
	_bag.set("gold_amount", gold)
	get_tree().current_scene.add_child(_bag)
	_bag.global_position = bag_position


func _on_lesson_finished() -> void:
	lesson_pending = false


func _clear_bag_node() -> void:
	if is_instance_valid(_bag):
		_bag.queue_free()
	_bag = null


func _ground_at(actor: Player) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		actor.global_position + Vector3.UP * GROUND_PROBE_UP,
		actor.global_position + Vector3.DOWN * GROUND_PROBE_DOWN,
		GROUND_MASK
	)
	query.exclude = [actor.get_rid()]
	return actor.get_world_3d().direct_space_state.intersect_ray(query)


func _death_position(actor: Player) -> Vector3:
	if not actor.falling_into_void:
		var ground := _ground_at(actor)
		if not ground.is_empty():
			return ground.position + Vector3.UP * GROUND_CLEARANCE
	if _safe_scene == get_tree().current_scene.scene_file_path:
		return _safe_position
	var room := BaseRoom.find_room(actor)
	return (
		room.get_void_respawn_position(actor.global_position, GROUND_MASK)
		if room != null
		else actor.global_position
	)
