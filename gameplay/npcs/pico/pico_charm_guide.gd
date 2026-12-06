extends Node
## Foxy's first Charm: once the Tide Grapple is theirs, Pico flies in, explains Charms and has
## Foxy put it in a socket. With a practice post assigned he then has Foxy hook it, so the first
## use is a safe one. Pico then leaves and play resumes. The room is not a safe location, so the
## guide vouches for one only while the lesson runs.

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const COMPLETED := &"pico_charm_taught"
const INVENTORY_ACTION := &"inventory"
const FLIGHT_SECONDS := 2.0
const ARRIVAL_OFFSET := Vector3(-12.0, 8.0, 4.0)
const PERCH_OFFSET := Vector3(-2.4, 0.0, -0.8)
const DEPARTURE_OFFSET := Vector3(14.0, 16.0, -24.0)
## A breath between the end of the Charm presentation and Pico showing up.
const SETTLE_SECONDS := 0.6
const REMINDER_SECONDS := 18.0
## Foxy may only walk and use the Charm's socket key while she practises.
const PRACTICE_ACTIONS: PackedStringArray = ["move", "charm_slot_q"]
## Lets the pull toward the post play out before Pico speaks again.
const PULL_SETTLE_SECONDS := 1.4
## Above the inventory menu (layer 15), so the step stays readable while the bag is open.
const HINT_LAYER := 16
const HINT_FONT_SIZE := 22
const HINT_MARGIN_PIXELS := 18.0
const HINT_PADDING_PIXELS := Vector2(22.0, 10.0)
const HINT_TEXT_COLOR := Color(0.96, 0.9, 0.76)
const HINT_ACCENT_COLOR := Color(0.91, 0.75, 0.48)
const HINT_BACKGROUND := Color(0.12, 0.08, 0.1, 0.94)
## Pico's line about sockets, by how many Foxy has open.
const SOCKET_LINES := {
	1:
	(
		"You've got one socket open, on [action=charm_slot_q]. More can open later: "
		+ "[action=charm_slot_e] first, then [action=charm_slot_space]."
	),
	2:
	(
		"You've got two sockets open, [action=charm_slot_q] and [action=charm_slot_e]. "
		+ "A third, [action=charm_slot_space], can open later."
	),
	3:
	(
		"You've got three sockets: [action=charm_slot_q], [action=charm_slot_e] "
		+ "and [action=charm_slot_space]. One Charm each, each on its own key."
	),
}
const HINT_EQUIP := 'PICO:  Click the %s, then press "Equip to %s".'
const HINT_CLOSE := "PICO:  That's it! Press %s to close your bag."
const OBJECTIVE_TITLE := "FIRST CHARM"
const OBJECTIVE_TEXT := "Open your bag, go to Charms and equip the %s. Then close the bag."
const OBJECTIVE_KEY := "[action=inventory] Open / close bag"
const REMINDER := "Press [action=inventory], rookie. Pick the %s in Charms, then Equip."
const PRACTICE_TITLE := "HOOK THE POST"
const PRACTICE_TEXT := "Face the anchor post and press [action=charm_slot_q] to hook it."
const PRACTICE_REMINDER := "Aim at the anchor post and press [action=charm_slot_q], rookie."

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
var _hint_layer: CanvasLayer
var _hint: Label
var _running := false
var _owns_control := false
var _waiting_for_equip := false
var _waiting_for_hook := false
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
	if not (_waiting_for_equip or _waiting_for_hook) or _manager.state != _manager.State.PLAYING:
		return
	_reminder_seconds += delta
	if _reminder_seconds >= REMINDER_SECONDS:
		_reminder_seconds = 0.0
		_ui.remind(PRACTICE_REMINDER if _waiting_for_hook else REMINDER % charm.display_name)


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
	await _explain_charms()
	await _wait_for_equip()
	await _explain_grapple()
	if is_instance_valid(practice_post):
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


func _explain_charms() -> void:
	await _say(
		[
			"WAIT, wait! Is that a Charm? Rookie, you just hit the jackpot!",
			(
				"Charms are old sea magic. Active ones are tricks you fire yourself: they drink "
				+ "stamina and need a moment before the next use."
			),
			"Passive ones just work, quietly, for as long as you wear them.",
			"Owning one isn't enough, though. It has to sit in a socket.",
			SOCKET_LINES[player.charm_socket_manager.get_unlocked_socket_count()],
			(
				"Normally you only swap Charms somewhere safe: a campfire room or home at the "
				+ "Cove. Just this once, I'll keep watch for you."
			),
			(
				(
					"Open your bag with [action=inventory], flip to the Charms page, pick the %s and equip "
					+ "it to [action=charm_slot_q]. Then close the bag."
				)
				% charm.display_name
			),
		]
	)


func _wait_for_equip() -> void:
	player.charm_socket_manager.enter_safe_location(self)
	_build_hint()
	_manager.state_changed.connect(_on_state_changed)
	player.charm_socket_manager.loadout_changed.connect(_on_loadout_changed)
	player.tutorial_actions = PackedStringArray([String(INVENTORY_ACTION)])
	_ui.set_objective(OBJECTIVE_TITLE, OBJECTIVE_TEXT % charm.display_name, OBJECTIVE_KEY)
	_reminder_seconds = 0.0
	_waiting_for_equip = true
	while not (_is_equipped() and _manager.state == _manager.State.PLAYING):
		await _manager.state_changed
	_waiting_for_equip = false
	_manager.state_changed.disconnect(_on_state_changed)
	player.charm_socket_manager.loadout_changed.disconnect(_on_loadout_changed)
	player.charm_socket_manager.exit_safe_location(self)
	_hint_layer.queue_free()
	player.tutorial_actions = PackedStringArray()
	player.hold_for_dialogue()
	_ui.set_objective("", "")


func _explain_grapple() -> void:
	await _say(
		[
			"Snug as a barnacle! See the [action=charm_slot_q] socket in the corner?",
			(
				"Press [action=charm_slot_q] to hurl the anchor. Small foes get reeled in "
				+ "and stunned. Against big ones, or solid rock, it pulls YOU."
			),
			(
				"Crates and clutter shatter on contact. And those anchor posts across the water? "
				+ "Hook one and you'll fly right over the gap."
			),
		]
	)


## Hands Foxy back for a moment to hook the practice post; the lesson goes on once it works.
func _practice_hook() -> void:
	await _say(
		[
			"There's a post standing right here on the sand. Hook it, so you know how it feels.",
			"Mind your stamina: every throw drinks a good gulp of it.",
		]
	)
	player.clear_gameplay_input()
	player.blocked = false
	player.tutorial_actions = PRACTICE_ACTIONS
	_ui.set_objective(PRACTICE_TITLE, PRACTICE_TEXT)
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
			"That's the way! Posts are scattered over the whole valley, so keep an eye out.",
			(
				"Remember the islets you couldn't reach? That temple on the violet water has "
				+ "something waiting for a fox with an anchor."
			),
			"Off I go. Try not to hook anything bigger than your pride, rookie!",
		]
	)


func _is_equipped() -> bool:
	for socket_id: int in CharmConstants.SOCKET_UNLOCK_ORDER:
		if player.charm_socket_manager.get_equipped_charm(socket_id) == charm.charm_id:
			return true
	return false


func _on_state_changed(state: int) -> void:
	_hint_layer.visible = state == _manager.State.INVENTORY
	if state == _manager.State.INVENTORY:
		player.inventory_ui.select_tab(InventoryUI.Tab.CHARMS)


func _on_loadout_changed(_socket_id: int, _charm_id: StringName) -> void:
	if _is_equipped():
		_show_hint(HINT_CLOSE % InventoryMenuFormat.action_key(&"inventory"))
	else:
		_show_equip_hint()


## One line over the open bag; Pico's own panel sits underneath the menu.
func _build_hint() -> void:
	_hint_layer = CanvasLayer.new()
	_hint_layer.layer = HINT_LAYER
	_hint_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_hint_layer.visible = false
	add_child(_hint_layer)
	var style := StyleBoxFlat.new()
	style.bg_color = HINT_BACKGROUND
	style.border_color = HINT_ACCENT_COLOR
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = HINT_PADDING_PIXELS.x
	style.content_margin_right = HINT_PADDING_PIXELS.x
	style.content_margin_top = HINT_PADDING_PIXELS.y
	style.content_margin_bottom = HINT_PADDING_PIXELS.y
	_hint = Label.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_stylebox_override("normal", style)
	_hint.add_theme_font_size_override("font_size", HINT_FONT_SIZE)
	_hint.add_theme_color_override("font_color", HINT_TEXT_COLOR)
	_hint_layer.add_child(_hint)
	_show_equip_hint()


func _show_equip_hint() -> void:
	_show_hint(HINT_EQUIP % [charm.display_name, InventoryMenuFormat.action_key(&"charm_slot_q")])


## Re-centres the line along the bottom edge, sized to its new text.
func _show_hint(text: String) -> void:
	_hint.text = text
	_hint.reset_size()
	_hint.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(HINT_MARGIN_PIXELS)
	)


func _say(lines: PackedStringArray) -> void:
	_ui.say(lines)
	await _ui.dialogue_finished


func _restore_control() -> void:
	if not _owns_control:
		return
	_owns_control = false
	_waiting_for_equip = false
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
