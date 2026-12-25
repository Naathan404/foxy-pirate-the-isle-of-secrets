extends Node3D
## First post-tutorial death: Pico flies to the respawned player and explains the purse.

signal finished

const PICO := preload("res://gameplay/npcs/pico/pico.tscn")
const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const COMPLETED := &"pico_death_taught"
const FLIGHT_SECONDS := 1.8

var _session: Node
var _player: Player
var _pico: Node3D
var _ui: CanvasLayer
var _owns_lock := false
var _was_blocked := false
var _visual_held := false
var _visual_mode := Node.PROCESS_MODE_INHERIT


func begin(session: Node, actor: Player, lost_gold: int, lost_scene: String) -> void:
	_session = session
	_player = actor
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not session.enter_facility_menu():
		queue_free()
		return
	_owns_lock = true
	_was_blocked = actor.blocked
	actor.hold_for_dialogue()
	actor.blocked = true
	_keep_player_animating()
	_pico = PICO.instantiate()
	_pico.process_mode = Node.PROCESS_MODE_ALWAYS
	_pico.start_airborne = true
	add_child(_pico)
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.allow_paused_dialogue = true
	add_child(_ui)
	_ui.speech_changed.connect(_pico.set_speaking)
	_pico.arrive_beside(actor.global_position, FLIGHT_SECONDS, _campfire_points())
	await _pico.landed
	_pico.face_toward(actor.global_position)
	var location := lost_scene.get_file().get_basename().replace("_", " ").capitalize()
	var loss_line := (
		tr("PICO_DEATH_LESSON_001") % [lost_gold, location]
		if lost_gold > 0
		else "PICO_DEATH_LESSON_002"
	)
	(
		_ui
		. say(
			PackedStringArray(
				[
					"PICO_DEATH_TALK_001",
					"FOXY_DEATH_TALK_002",
					"PICO_DEATH_TALK_003",
					"FOXY_DEATH_TALK_004",
					"PICO_DEATH_TALK_005",
					"FOXY_DEATH_TALK_006",
					"PICO_DEATH_TALK_007",
					loss_line,
					"PICO_DEATH_LESSON_004",
					"PICO_DEATH_LESSON_005",
					"PICO_DEATH_LESSON_006",
					"PICO_DEATH_LESSON_007",
					"FOXY_DEATH_TALK_008",
					"PICO_DEATH_TALK_009",
					"FOXY_DEATH_TALK_010",
					"PICO_DEATH_TALK_011",
					"PICO_DEATH_TALK_012",
				]
			)
		)
	)
	await _ui.dialogue_finished
	_session.set_story_flag(COMPLETED)
	finished.emit()
	_release_player()
	_ui.hide()
	await _pico.depart_from(actor.global_position)
	queue_free()


func _exit_tree() -> void:
	_release_player()


## Foxy wakes up beside a campfire, which has no collision of its own to keep Pico off it.
func _campfire_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for point in get_tree().current_scene.find_children("*", "CampfireRestPoint", true, false):
		points.append((point as Node3D).global_position)
	return points


## The lesson pauses the game, which would freeze Foxy mid-pose; her idle keeps playing instead.
func _keep_player_animating() -> void:
	if not is_instance_valid(_player.visual):
		return
	_visual_held = true
	_visual_mode = _player.visual.process_mode
	_player.visual.process_mode = Node.PROCESS_MODE_ALWAYS
	_player.visual.reset_animation_speed()
	_player.play_directional_animation("idle")


func _release_player() -> void:
	if not _owns_lock:
		return
	_owns_lock = false
	if is_instance_valid(_player):
		_player.clear_gameplay_input()
		_player.blocked = _was_blocked
		if _visual_held and is_instance_valid(_player.visual):
			_player.visual.process_mode = _visual_mode
	_visual_held = false
	if is_instance_valid(_session) and _session.state == _session.State.FACILITY_MENU:
		_session.exit_facility_menu()
