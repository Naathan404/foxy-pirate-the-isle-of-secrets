extends Node
## Foxy's first Tide Grapple: Pico flies in, slips it into a socket and
## explains how to use it. With a practice post assigned he then has Foxy hook it, so the first
## use is a safe one. Pico then leaves and play resumes. The room is not a safe location, so the
## guide vouches for one only while the lesson runs.

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const COMPLETED := &"pico_charm_taught"
const FLIGHT_SECONDS := 2.0
const ARRIVAL_OFFSET := Vector3(-12.0, 8.0, 4.0)
const PERCH_OFFSET := Vector3(-2.4, 0.0, -0.8)
const DEPARTURE_OFFSET := Vector3(14.0, 16.0, -24.0)
## A breath between the end of the Charm presentation and Pico showing up.
const SETTLE_SECONDS := 0.6
const REMINDER_SECONDS := 18.0
## Lets the pull toward the post play out before Pico speaks again.
const PULL_SETTLE_SECONDS := 1.4
const SOCKET_ACTIONS := {
	CharmConstants.SocketId.Q: &"charm_slot_q",
	CharmConstants.SocketId.E: &"charm_slot_e",
	CharmConstants.SocketId.SPACE: &"charm_slot_space",
}
const PRACTICE_TITLE := "PICO_CHARM_GUIDE_001"
const PRACTICE_TEXT := "PICO_CHARM_GUIDE_002"
const PRACTICE_REMINDER := "PICO_CHARM_GUIDE_003"
const REPLACED_TEXT := "PICO_CHARM_GUIDE_015"
## Emptied for the lesson when every socket already holds a Charm. Always unlocked.
const FALLBACK_SOCKET := CharmConstants.SocketId.Q

@export var room: BaseRoom
@export var player: Player
## The Charm this lesson is about.
@export var charm: CharmData
@export var pico_scene: PackedScene
## Optional post Foxy hooks to try the Charm. Leave empty to skip the practice.
@export var practice_post: GrapplePost

var _manager: Node
var _ui: CanvasLayer
var _pico: Node3D
var _running := false
var _owns_control := false
var _waiting_for_hook := false
var _socket_action: StringName = &"charm_slot_q"
## Name of the Charm Pico had to take out, empty when a socket was free.
var _replaced_charm_name := ""
var _reminder_seconds := 0.0
var _old_tutorial_active := false
var _old_tutorial_actions := PackedStringArray()


func _ready() -> void:
	_manager = get_node("/root/GameManager")
	if _manager.has_story_flag(COMPLETED):
		queue_free()
		return
	if room == null or player == null or charm == null or pico_scene == null:
		push_error("PicoCharmGuide: assign the room, player, charm and Pico scene.")
		set_process(false)
		return
	player.charm_registry.charm_owned.connect(_on_charm_owned)
	# Owned but never taught: the game was left between the reward and the lesson.
	if _manager.state == _manager.State.TRANSITION:
		_manager.scene_transition_finished.connect(_resume_lesson, CONNECT_ONE_SHOT)
	else:
		_resume_lesson.call_deferred()


func _process(delta: float) -> void:
	if not _waiting_for_hook or _manager.state != _manager.State.PLAYING:
		return
	_reminder_seconds += delta
	if _reminder_seconds >= REMINDER_SECONDS:
		_reminder_seconds = 0.0
		_ui.remind(tr(PRACTICE_REMINDER) % _socket_action)


func _exit_tree() -> void:
	_restore_control()


func _resume_lesson() -> void:
	if not player.charm_registry.is_owned(charm.charm_id):
		return
	if _is_equipped():
		# Saves from before this lesson already know how Charms work.
		_manager.set_story_flag(COMPLETED)
		queue_free()
		return
	_begin()


func _on_charm_owned(charm_id: StringName) -> void:
	if charm_id == charm.charm_id:
		_begin.call_deferred()


func _begin() -> void:
	if _running or player.dead or _manager.has_story_flag(COMPLETED):
		return
	_running = true
	# The Charm presentation owns the pause until its energy has settled into Foxy.
	while _manager.state != _manager.State.PLAYING or get_tree().paused:
		await get_tree().process_frame
	_take_control()
	await get_tree().create_timer(SETTLE_SECONDS, false).timeout
	await _fly_in()
	# The pickup greeting leads straight into the explanation below.
	await _say(PackedStringArray(["PICO_CHARM_GUIDE_005", "FOXY_TIDE_PICKUP_002", "PICO_TIDE_PICKUP_003"]))
	_equip_charm()
	await _explain_grapple()
	# Without the Charm on a key the post can never be hooked and the lesson would not end.
	if is_instance_valid(practice_post) and _is_equipped():
		await _practice_hook()
	await _farewell()
	_manager.set_story_flag(COMPLETED)
	_restore_control()
	_ui.hide()
	_pico.fly_to(_pico.global_position + DEPARTURE_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	_pico.queue_free()
	queue_free()


func _take_control() -> void:
	_old_tutorial_active = player.tutorial_active
	_old_tutorial_actions = player.tutorial_actions.duplicate()
	_owns_control = true
	player.hold_for_dialogue()
	player.blocked = true
	player.tutorial_active = true
	player.tutorial_actions = PackedStringArray()
	room.set_exits_locked(true)


func _fly_in() -> void:
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = player
	add_child(_ui)
	_pico = pico_scene.instantiate()
	_pico.start_airborne = true
	room.add_child(_pico)
	_pico.global_position = player.global_position + ARRIVAL_OFFSET
	_ui.speech_changed.connect(_pico.set_speaking)
	_pico.fly_to(player.global_position + PERCH_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	_pico.face_toward(player.global_position)


## Puts the Charm in the first free socket so the lesson is only about using it, swapping out
## the Charm on Q when none is free. The room is not a safe location, so the guide vouches for
## one for the moment it takes.
func _equip_charm() -> void:
	var sockets := player.charm_socket_manager
	sockets.enter_safe_location(self)
	if not _is_equipped():
		var free_socket := _find_free_socket()
		if free_socket == CharmConstants.SocketId.UNASSIGNED:
			_swap_into(FALLBACK_SOCKET)
		else:
			sockets.equip_charm(charm.charm_id, free_socket)
	sockets.exit_safe_location(self)
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if sockets.get_equipped_charm(socket_id) == charm.charm_id:
			_socket_action = SOCKET_ACTIONS[socket_id]


func _find_free_socket() -> int:
	var sockets := player.charm_socket_manager
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		var is_free := sockets.get_equipped_charm(socket_id).is_empty()
		if is_free and sockets.is_socket_unlocked(socket_id):
			return socket_id
	return CharmConstants.SocketId.UNASSIGNED


## The old Charm stays owned; it goes back if the new one is refused.
func _swap_into(socket_id: int) -> void:
	var sockets := player.charm_socket_manager
	var previous := sockets.get_equipped_charm(socket_id)
	if not sockets.unequip_charm(socket_id):
		return
	if sockets.equip_charm(charm.charm_id, socket_id):
		_replaced_charm_name = player.charm_registry.get_definition(previous).display_name
	else:
		sockets.equip_charm(previous, socket_id)


func _explain_grapple() -> void:
	var lines := PackedStringArray()
	if not _replaced_charm_name.is_empty():
		lines.append(tr(REPLACED_TEXT) % TEXT.text(_replaced_charm_name))
	lines.append("FOXY_NEW_C06_001")
	lines.append("PICO_NEW_C06_002")
	lines.append(tr("PICO_CHARM_GUIDE_006") % _socket_action)
	lines.append(tr("PICO_CHARM_GUIDE_007") % _socket_action)
	lines.append("PICO_CHARM_GUIDE_009")
	await _say(lines)


## Hands Foxy back for a moment to hook the practice post; the lesson goes on once it works.
func _practice_hook() -> void:
	await _say(
		[
			"PICO_CHARM_GUIDE_010",
			"PICO_CHARM_GUIDE_011",
		]
	)
	player.clear_gameplay_input()
	player.blocked = false
	player.tutorial_actions = PackedStringArray(["move", String(_socket_action)])
	_ui.set_objective(PRACTICE_TITLE, tr(PRACTICE_TEXT) % _socket_action)
	_reminder_seconds = 0.0
	_waiting_for_hook = true
	await practice_post.hooked
	_waiting_for_hook = false
	_ui.set_objective("", "")
	# Foxy is mid-flight: let the pull finish, then hold her again for Pico's last words.
	await get_tree().create_timer(PULL_SETTLE_SECONDS, false).timeout
	player.tutorial_actions = PackedStringArray()
	player.hold_for_dialogue()
	player.blocked = true


func _farewell() -> void:
	await _say(
		[
			"PICO_CHARM_GUIDE_012",
			"FOXY_NEW_C06_003",
			"PICO_CHARM_GUIDE_013",
			"PICO_CHARM_GUIDE_014",
			"FOXY_NEW_C06_004",
			"PICO_NEW_C06_005",
		]
	)


func _is_equipped() -> bool:
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if player.charm_socket_manager.get_equipped_charm(socket_id) == charm.charm_id:
			return true
	return false


func _say(lines: PackedStringArray) -> void:
	_ui.say(lines)
	await _ui.dialogue_finished


func _restore_control() -> void:
	if not _owns_control:
		return
	_owns_control = false
	_waiting_for_hook = false
	_running = false
	if is_instance_valid(player):
		if is_instance_valid(player.charm_socket_manager):
			player.charm_socket_manager.exit_safe_location(self)
		player.clear_gameplay_input()
		player.blocked = false
		player.tutorial_active = _old_tutorial_active
		player.tutorial_actions = _old_tutorial_actions
	if is_instance_valid(room):
		room.set_exits_locked(false)
