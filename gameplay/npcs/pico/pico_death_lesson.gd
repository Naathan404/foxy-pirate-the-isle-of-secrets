extends Node3D
## First post-tutorial death: Pico flies to the respawned player and explains the purse.

signal finished

const PICO := preload("res://gameplay/npcs/pico/pico.tscn")
const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const COMPLETED := &"pico_death_taught"
const APPROACH_OFFSET := Vector3(-10.0, 8.0, -7.0)
const PERCH_OFFSET := Vector3(2.2, 0.0, -1.0)
const DEPARTURE_OFFSET := Vector3(10.0, 12.0, -12.0)
const FLIGHT_SECONDS := 1.8

var _session: Node
var _player: Player
var _pico: Node3D
var _ui: CanvasLayer
var _owns_lock := false
var _was_blocked := false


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
	_pico = PICO.instantiate()
	_pico.process_mode = Node.PROCESS_MODE_ALWAYS
	_pico.start_airborne = true
	add_child(_pico)
	_pico.global_position = actor.global_position + APPROACH_OFFSET
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.allow_paused_dialogue = true
	add_child(_ui)
	_ui.speech_changed.connect(_pico.set_speaking)
	_pico.fly_to(actor.global_position + PERCH_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	_pico.face_toward(actor.global_position)
	var location := lost_scene.get_file().get_basename().replace("_", " ").capitalize()
	var loss_line := (
		"You dropped %d gold in %s. Half your purse, rookie!" % [lost_gold, location]
		if lost_gold > 0
		else "Your purse was too light to lose gold this time. Next time, half drops where you fall."
	)
	(
		_ui
		. say(
			PackedStringArray(
				[
					"Back by the fire! Take a breath. You're still in one piece.",
					loss_line,
					"Your weapons, blueprints, Charms and materials are safe. Only half your carried gold drops.",
					"Find the glowing gold bag where you fell. Walk up to it to reclaim every coin inside.",
					"Fall again before you recover it, and that old bag is gone. Only your newest bag remains.",
					"If the void gets you, look on safe ground near the edge. Now go get your gold back!",
				]
			)
		)
	)
	await _ui.dialogue_finished
	_session.set_story_flag(COMPLETED)
	finished.emit()
	_release_player()
	_ui.hide()
	_pico.fly_to(_pico.global_position + DEPARTURE_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	queue_free()


func _exit_tree() -> void:
	_release_player()


func _release_player() -> void:
	if not _owns_lock:
		return
	_owns_lock = false
	if is_instance_valid(_player):
		_player.clear_gameplay_input()
		_player.blocked = _was_blocked
	if is_instance_valid(_session) and _session.state == _session.State.FACILITY_MENU:
		_session.exit_facility_menu()
