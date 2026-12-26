extends Node
## Foxy's first Tide Grapple: Pico flies in, slips it into a socket and explains how to use it.
## With a practice post assigned he then has Foxy hook it: a beacon marks that post, the room's
## other posts refuse the hook, and Foxy keeps every other control so she can fight back. Pico
## only holds her still while no enemy is after her. He then leaves. The room is not a safe
## location, so the guide vouches for one only while the lesson runs.

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const PRACTICE_BEACON := preload("res://gameplay/npcs/pico/practice_post_beacon.gd")
const COMPLETED := &"pico_charm_taught"
const FLIGHT_SECONDS := 2.0
## A breath between the end of the Charm presentation and Pico showing up.
const SETTLE_SECONDS := 0.6
const REMINDER_SECONDS := 12.0
const SAFETY_POLL_SECONDS := 0.2
## Foxy is told to come closer until she is this far inside the hook's reach.
const REACH_MARGIN_METERS := 1.5
## Lets the pull toward the post play out before Pico speaks again.
const PULL_SETTLE_SECONDS := 1.4
const SOCKET_ACTIONS := {
	CharmConstants.SocketId.Q: &"charm_slot_q",
	CharmConstants.SocketId.E: &"charm_slot_e",
	CharmConstants.SocketId.SPACE: &"charm_slot_space",
}
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const PRACTICE_TITLE := "PICO_CHARM_GUIDE_001"
const PRACTICE_TEXT := "PICO_CHARM_GUIDE_002"
const PRACTICE_REMINDER := "PICO_CHARM_GUIDE_003"
const APPROACH_TEXT := "PICO_CHARM_GUIDE_016"
const WRONG_POST_REMINDER := "PICO_CHARM_GUIDE_017"
const EXIT_REMINDER := "PICO_CHARM_GUIDE_018"
const STAMINA_REMINDER := "PICO_CHARM_GUIDE_019"
const WAITING_TITLE := "PICO_CHARM_GUIDE_020"
const WAITING_TEXT := "PICO_CHARM_GUIDE_021"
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
var _beacon: PRACTICE_BEACON
## Keeps every exit from changing room while the lesson runs.
var _travel_hold: Node
var _waiting_for_hook := false
var _was_post_in_reach := false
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
	if practice_post != null:
		# Built with the room, so the loading screen can draw it ahead of time.
		_beacon = PRACTICE_BEACON.new()
		practice_post.add_child.call_deferred(_beacon)
	# Owned but never taught: the game was left between the reward and the lesson.
	if _manager.state == _manager.State.TRANSITION:
		_manager.scene_transition_finished.connect(_resume_lesson, CONNECT_ONE_SHOT)
	else:
		_resume_lesson.call_deferred()


func _process(delta: float) -> void:
	if not _waiting_for_hook or _manager.state != _manager.State.PLAYING:
		return
	_show_practice_step()
	_reminder_seconds += delta
	if _reminder_seconds < REMINDER_SECONDS:
		return
	if not player.stamina.can_consume(charm.resource_cost):
		_remind(STAMINA_REMINDER)
	elif _is_post_in_reach():
		_remind(tr(TOUCH_UI.key(PRACTICE_REMINDER)) % _socket_action)
	else:
		_remind(APPROACH_TEXT)


func _exit_tree() -> void:
	_restore_control()


func _resume_lesson() -> void:
	if _manager.are_charms_debug_granted():
		return
	if not player.charm_registry.is_owned(charm.charm_id):
		return
	if _is_equipped():
		# Saves from before this lesson already know how Charms work.
		_manager.set_story_flag(COMPLETED)
		queue_free()
		return
	_begin()


func _on_charm_owned(charm_id: StringName) -> void:
	if charm_id == charm.charm_id and not _manager.are_charms_debug_granted():
		_begin.call_deferred()


func _begin() -> void:
	if _running or player.dead or _manager.has_story_flag(COMPLETED):
		return
	_running = true
	# The Charm presentation owns the pause until its energy has settled into Foxy.
	# An enemy woken during the raid may still be after her; she stays free until it is not.
	await _wait_until_safe()
	_take_control()
	await get_tree().create_timer(SETTLE_SECONDS, false).timeout
	await _fly_in()
	# The pickup greeting leads straight into the explanation below.
	await _say(
		PackedStringArray(
			[
				"PICO_CORAL_P07_001",
				"FOXY_CORAL_P07_002",
				"PICO_CORAL_P07_003",
				"FOXY_CORAL_P07_004",
				"PICO_CORAL_P07_005",
			]
		)
	)
	_equip_charm()
	await _explain_grapple()
	# Without the Charm on a key the post can never be hooked and the lesson would not end.
	if is_instance_valid(practice_post) and _is_equipped():
		await _practice_hook()
	await _farewell()
	_manager.set_story_flag(COMPLETED)
	_restore_control()
	_ui.hide()
	await _pico.depart_from(player.global_position, FLIGHT_SECONDS)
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
	_travel_hold = Node.new()
	add_child(_travel_hold)
	_travel_hold.add_to_group(_manager.ROOM_TRAVEL_HOLD_GROUP)
	_manager.room_travel_held.connect(_on_exit_attempt)


func _fly_in() -> void:
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = player
	add_child(_ui)
	_pico = pico_scene.instantiate()
	_pico.set("start_airborne", true)
	room.add_child(_pico)
	_ui.speech_changed.connect(_pico.set_speaking)
	_pico.arrive_beside(player.global_position, FLIGHT_SECONDS)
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
	lines.append(tr(TOUCH_UI.key("PICO_CHARM_GUIDE_006")) % _socket_action)
	lines.append(tr(TOUCH_UI.key("PICO_CHARM_GUIDE_007")) % _socket_action)
	lines.append("PICO_CHARM_GUIDE_009")
	await _say(lines)


## Hands Foxy back, with every control, to hook the practice post; the lesson goes on once it
## works and nothing is chasing her.
func _practice_hook() -> void:
	await _say(
		[
			"PICO_CHARM_GUIDE_010",
			"PICO_CHARM_GUIDE_011",
		]
	)
	player.clear_gameplay_input()
	player.blocked = false
	player.tutorial_active = _old_tutorial_active
	player.tutorial_actions = _old_tutorial_actions
	# The raid may have left her too tired for the first throw.
	player.stamina.restore(charm.resource_cost)
	_set_other_posts_accepting(false)
	_beacon.set_active(true)
	_show_practice_step(true)
	_reminder_seconds = 0.0
	_waiting_for_hook = true
	await practice_post.hooked
	_waiting_for_hook = false
	_beacon.set_active(false)
	_set_other_posts_accepting(true)
	_ui.set_objective("", "")
	# Foxy is mid-flight: let the pull finish, then hold her again for Pico's last words.
	await get_tree().create_timer(PULL_SETTLE_SECONDS, false).timeout
	await _wait_until_safe()
	_ui.set_objective("", "")
	player.tutorial_active = true
	player.tutorial_actions = PackedStringArray()
	player.hold_for_dialogue()
	player.blocked = true
	_pico.face_toward(player.global_position)


## Two steps under one title: walk up to the marked post, then aim and throw.
func _show_practice_step(is_first: bool = false) -> void:
	var in_reach := _is_post_in_reach()
	# Setting the objective wipes Pico's reminder, so only a real change may do it.
	if in_reach == _was_post_in_reach and not is_first:
		return
	_was_post_in_reach = in_reach
	var text := tr(TOUCH_UI.key(PRACTICE_TEXT)) % _socket_action if in_reach else APPROACH_TEXT
	_ui.set_objective(PRACTICE_TITLE, text, "", not is_first)
	_ui.highlighted_action = _socket_action if in_reach else &""


func _is_post_in_reach() -> bool:
	var offset := practice_post.global_position - player.global_position
	offset.y = 0.0
	return offset.length() <= charm.get_param_float(&"range_units") - REACH_MARGIN_METERS


func _remind(text: String) -> void:
	_reminder_seconds = 0.0
	_ui.remind(text)


func _set_other_posts_accepting(accepting: bool) -> void:
	for node: Node in room.find_children("*", "GrapplePost", true, false):
		var post := node as GrapplePost
		if post == practice_post:
			continue
		post.accepts_hook = accepting
		if accepting and post.hook_refused.is_connected(_on_wrong_post):
			post.hook_refused.disconnect(_on_wrong_post)
		elif not accepting and not post.hook_refused.is_connected(_on_wrong_post):
			post.hook_refused.connect(_on_wrong_post)


func _on_wrong_post() -> void:
	if _waiting_for_hook:
		_remind(WRONG_POST_REMINDER)


## The zone before the south exit also covers the practice post, so it only counts as leaving
## when the post is out of reach.
func _on_exit_attempt() -> void:
	if _waiting_for_hook and not _is_post_in_reach():
		_remind(EXIT_REMINDER)


## Foxy cannot defend herself while Pico talks, so he waits until no enemy is after her.
func _wait_until_safe() -> void:
	var is_told := _ui == null
	while not _can_hold_player():
		if not is_told and _is_hunted():
			is_told = true
			_ui.set_objective(WAITING_TITLE, WAITING_TEXT)
		await get_tree().create_timer(SAFETY_POLL_SECONDS).timeout


func _can_hold_player() -> bool:
	return (
		_manager.state == _manager.State.PLAYING
		and not get_tree().paused
		and not player.dead
		and player.is_on_floor()
		and not _is_hunted()
	)


func _is_hunted() -> bool:
	for node: Node in room.find_children("*", "EnemyBase", true, false):
		var enemy := node as EnemyBase
		if enemy.has_target() and enemy.target == player:
			return true
	return false


func _farewell() -> void:
	await _say(
		[
			"PICO_CORAL_P07B_001",
			"FOXY_CORAL_P07B_002",
			"PICO_CORAL_P07B_003",
			"FOXY_CORAL_P07B_004",
			"PICO_CORAL_P07B_005",
			"FOXY_CORAL_P07B_006",
			"PICO_CORAL_P07B_007",
			"PICO_CHARM_GUIDE_013",
			"PICO_CORAL_P07B_008",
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
	if _manager.room_travel_held.is_connected(_on_exit_attempt):
		_manager.room_travel_held.disconnect(_on_exit_attempt)
	if is_instance_valid(_travel_hold):
		_manager.release_room_travel_hold(_travel_hold)
		_travel_hold.queue_free()
	if is_instance_valid(player):
		if is_instance_valid(player.charm_socket_manager):
			player.charm_socket_manager.exit_safe_location(self)
		player.clear_gameplay_input()
		player.blocked = false
		player.tutorial_active = _old_tutorial_active
		player.tutorial_actions = _old_tutorial_actions
