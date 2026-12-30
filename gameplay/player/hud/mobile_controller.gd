extends CanvasLayer
## Routes each finger independently and forwards actions to the existing gameplay handlers.
## A tap that lands on no control advances a walk-and-talk line or uses what is in reach.

const TEXT := preload("res://ui/localization/game_text.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const MOBILE_LAYOUT := preload("res://gameplay/player/hud/mobile_layout.gd")
const MOBILE_BUTTON := preload("res://gameplay/player/hud/mobile_button.gd")
const AGE_RATING := preload("res://gameplay/player/hud/mobile_age_rating.gd")
const HIGHLIGHT := preload("res://gameplay/player/hud/mobile_highlight.gd")
const AIM_STICK := preload("res://gameplay/player/hud/mobile_aim_stick.gd")
const BOSS_HEALTH_UI := preload("res://gameplay/bosses/boss_health_ui.gd")
const PROC_FEEDBACK_SCENE := preload("res://gameplay/player/hud/charm_proc_feedback.tscn")
const ATTACK_ICON := MOBILE_LAYOUT.ATTACK_ICON
const CHAOS_ICON := preload("res://assets/ui/player_hud/weapon_skills/ChaosPoint.png")
const SWAP_ICON := preload("res://assets/ui/mobile/potion_swap.svg")

const MOVE_ACTIONS: Array[StringName] = [&"left", &"right", &"up", &"down"]
const CHARM_SOCKETS := CharmConstants.SOCKET_UNLOCK_ORDER
const MOVE := MOBILE_LAYOUT.MOVE
const ATTACK := MOBILE_LAYOUT.ATTACK
const SKILL := MOBILE_LAYOUT.SKILL
const DASH := MOBILE_LAYOUT.DASH
const INTERACT := MOBILE_LAYOUT.INTERACT
const POTION := MOBILE_LAYOUT.POTION
const SWAP := MOBILE_LAYOUT.SWAP
const INVENTORY := MOBILE_LAYOUT.INVENTORY
const MAP := MOBILE_LAYOUT.MAP
const PAUSE := MOBILE_LAYOUT.PAUSE
const CHARM_IDS := MOBILE_LAYOUT.CHARM_IDS
const AIMED_CONTROLS: Array[StringName] = [ATTACK, SKILL, &"charm_0", &"charm_1", &"charm_2"]
const DIALOGUE_NEXT := &"dialogic_default_action"
const CHOICE_GROUP := &"dialogic_choice_button"
const INDICATOR_GROUP := &"dialogic_next_indicator"
const DIALOGUE_GROUP := &"mobile_dialogue_ui"
const TAP_CARD_GROUP := &"touch_tap_card"
const CUTSCENE_GROUP := &"mobile_cutscene_ui"
const HIDDEN_HUD_GROUP := &"player_hud_hidden"
## Other HUD layers wait out touch dialogue while this group has a member.
const DIALOGUE_FOCUS_GROUP := &"touch_dialogue_focus"
const PREVIEW_FINGER := -2
const ACTION_DEVICE := 32
const TAP_SLOP_PIXELS := 24.0
const TAP_MILLISECONDS := 450
const AIM_DEADZONE_PIXELS := 18.0
const AIM_REACH_PIXELS := 240.0
## Where a fully pulled Charm aim lands, measured on screen from Foxy.
const CHARM_REACH_PIXELS := 320.0
const NO_FINGER := -1
## How far past its resting place, in stick widths, a finger can still call the stick.
const MOVE_REACH := 1.25
const DEFAULT_HOLD_SECONDS := 0.22
const MILLISECONDS_PER_SECOND := 1000.0
const RING_STYLE_RADIUS := 23
const CHARM_FEEDBACK_SIZE_PIXELS := 64.0
const RECALL_RING_COLOR := Color(0.55, 0.95, 1.0)

const AGE_RATING_POSITION := Vector2(226, 0)

var _player: Player
var _manager: Node
var _panel: Control
var _move: Control
var _move_home := Vector2.ZERO
var _rating: Control
var _highlight: HIGHLIGHT
var _aim_stick: AIM_STICK
var _aim_finger := NO_FINGER
## Fingers holding a Charm that would cast on press: finger -> socket, cast on release.
var _pending_casts: Dictionary[int, int] = {}
var _buttons: Dictionary[StringName, MOBILE_BUTTON] = {}
var _button_actions: Dictionary[StringName, StringName] = {}
var _touch_controls: Dictionary[int, StringName] = {}
var _touch_origins: Dictionary[int, Vector2] = {}
var _free_taps: Dictionary[int, Dictionary] = {}
var _move_strengths: Dictionary[StringName, float] = {}
var _charm_feedback: Dictionary[StringName, CharmProcFeedback] = {}
var _swap_pressed_at := -1
var _interaction: NpcInteractionArea
var _previous_mouse_emulation := true
var _changed_mouse_emulation := false


func _ready() -> void:
	_player = get_parent() as Player
	_manager = get_node("/root/GameManager")
	_previous_mouse_emulation = Input.emulate_mouse_from_touch
	_build_controls()
	_manager.state_changed.connect(_on_game_state_changed)
	var preferences := get_node("/root/GameSettings")
	preferences.touch_layout_changed.connect(_apply_layout)
	preferences.bindings_changed.connect(_apply_scheme)
	get_viewport().size_changed.connect(_update_safe_area)
	_apply_scheme()


## A phone looking at the PC controls keeps one Pause button, or there is no way back.
func _apply_scheme() -> void:
	var active := TOUCH_UI.enabled() or TOUCH_UI.is_native()
	_cancel_touches()
	visible = active
	set_process(active)
	set_process_input(active)
	_player.mobile_controls_active = TOUCH_UI.enabled()
	if not active:
		_set_dialogue_focus(false)
	if _changed_mouse_emulation:
		Input.emulate_mouse_from_touch = _previous_mouse_emulation
		_changed_mouse_emulation = false
	_update_safe_area.call_deferred()
	if active:
		_sync_controls()


func _process(delta: float) -> void:
	_sync_controls()
	_update_swap_hold()
	_highlight.point_at(_lesson_target(), delta)


func _input(event: InputEvent) -> void:
	if not _panel.visible or not _can_control():
		return
	if event is InputEventScreenTouch:
		_handle_finger(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag:
		_drag_finger(event.index, event.position)
	elif not TOUCH_UI.is_simulated() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_finger(PREVIEW_FINGER, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseMotion:
		_drag_finger(PREVIEW_FINGER, event.position)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_touches()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_cancel_touches()
		_player.mobile_controls_active = false
	if _changed_mouse_emulation:
		Input.emulate_mouse_from_touch = _previous_mouse_emulation


func _build_controls() -> void:
	_panel = Control.new()
	_panel.name = "TouchControls"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	for id: StringName in MOBILE_LAYOUT.DEFAULTS:
		var control := MOBILE_LAYOUT.create(id)
		_panel.add_child(control)
		if id == MOVE:
			_move = control
		else:
			_buttons[id] = control as MOBILE_BUTTON
	for id in CHARM_IDS:
		_add_charm_feedback(id)

	_rating = AGE_RATING.new() as Control
	_rating.name = "AgeRating"
	_rating.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_rating)
	_rating.position = AGE_RATING_POSITION
	_rating.reset_size()
	_highlight = HIGHLIGHT.new()
	_highlight.name = "LessonHighlight"
	_panel.add_child(_highlight)
	_aim_stick = AIM_STICK.new()
	_aim_stick.name = "CharmAimStick"
	_panel.add_child(_aim_stick)


## Also runs when the player saves a new arrangement in the settings.
func _apply_layout() -> void:
	var preferences := get_node("/root/GameSettings")
	for id: StringName in MOBILE_LAYOUT.DEFAULTS:
		var control: Control = _move if id == MOVE else _buttons[id]
		var values := MOBILE_LAYOUT.entry(preferences, id)
		MOBILE_LAYOUT.apply(control, id, values, _panel.size)
		if id == MOVE:
			_move_home = control.position
		if id in CHARM_IDS:
			var feedback := _charm_feedback[id]
			var side := Vector2.ONE * CHARM_FEEDBACK_SIZE_PIXELS * float(values.scale)
			feedback.scale = Vector2.ONE * float(values.scale)
			feedback.position = (control.size - side) * 0.5


func _add_charm_feedback(id: StringName) -> void:
	var button := _buttons[id]
	var feedback := PROC_FEEDBACK_SCENE.instantiate() as CharmProcFeedback
	button.add_child(feedback)
	feedback.bind_icon(button.icon_rect)
	# The desktop rings are diamonds; these buttons are round.
	for ring_name: String in ["Ring", "Ring2"]:
		var ring := feedback.get_node(ring_name) as Panel
		var style := ring.get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
		style.set_corner_radius_all(RING_STYLE_RADIUS)
		ring.add_theme_stylebox_override(&"panel", style)
	_charm_feedback[id] = feedback


func _update_safe_area() -> void:
	var bounds := MOBILE_LAYOUT.safe_bounds(self)
	_panel.position = bounds.position
	_panel.size = bounds.size
	_cancel_touches()
	_apply_layout()
	var hud := _player.get_node_or_null("PlayerHUD")
	if hud == null:
		return
	if TOUCH_UI.enabled():
		hud.call("apply_touch_layout", bounds, _buttons[SKILL])
	else:
		hud.call("apply_desktop_layout")


func _can_control() -> bool:
	return (
		is_instance_valid(_manager)
		and _manager.player == _player
		and _manager.state == _manager.State.PLAYING
		and not get_tree().paused
		and not _player.dead
		and not _player.is_gameplay_input_blocked()
	)


func _sync_controls() -> void:
	var available := _can_control()
	var dialogue_active := _dialogue_active()
	var story_talk := _timeline_active()
	if _manager.player == _player and TOUCH_UI.enabled():
		_changed_mouse_emulation = true
		# Menus and blocking dialogue use emulated clicks; gameplay taps must not swing.
		var emulate := (
			_previous_mouse_emulation and not available and not _player.potion_selection_active
		)
		# Switching it off under a resting finger would leave the emulated button held down.
		if emulate or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			Input.emulate_mouse_from_touch = emulate
	if dialogue_active and TOUCH_UI.enabled():
		_show_tap_indicator()
	var shown: bool = (
		not get_tree().has_group(HIDDEN_HUD_GROUP)
		and not get_tree().has_group(CUTSCENE_GROUP)
		and _manager.player == _player
		and (available or dialogue_active)
	)
	_set_dialogue_focus(dialogue_active and TOUCH_UI.enabled())
	if shown != _panel.visible:
		_panel.visible = shown
		if not shown:
			_cancel_touches()
	if not shown:
		return
	if not TOUCH_UI.enabled():
		_show_pause_only(available)
		return
	# The boss bar takes the top of the screen, and dialogue keeps only health and stamina.
	_rating.visible = not (dialogue_active or get_tree().has_group(BOSS_HEALTH_UI.SHOWN_GROUP))
	if not available and not _touch_controls.is_empty():
		_cancel_touches()
	_move.visible = available and _player.is_action_allowed(&"move")
	if story_talk:
		_move.visible = false
	if dialogue_active or not available or _player.dialogue_restricted:
		_aim_stick.close()
		for button: MOBILE_BUTTON in _buttons.values():
			button.visible = false
		return
	_sync_attack_button()
	_sync_skill_button()
	_sync_interact_button()
	_sync_potion_buttons()
	_set_button(DASH, _player.dash_action, _player.is_action_allowed(_player.dash_action))
	_sync_menu_button(INVENTORY, "Inventory", _player.is_action_allowed(INVENTORY))
	_sync_menu_button(MAP, "MOBILE_MAP", _player.is_action_allowed(&"world_map"))
	_sync_menu_button(PAUSE, "MOBILE_PAUSE", true)
	for index in CHARM_SOCKETS.size():
		_sync_charm_button(index)


func _set_dialogue_focus(active: bool) -> void:
	if active == is_in_group(DIALOGUE_FOCUS_GROUP):
		return
	if active:
		add_to_group(DIALOGUE_FOCUS_GROUP)
	else:
		remove_from_group(DIALOGUE_FOCUS_GROUP)
	var hud := _player.get_node_or_null("PlayerHUD")
	if hud != null:
		hud.call("set_dialogue_focus", active)


func _show_pause_only(available: bool) -> void:
	_move.visible = false
	_rating.visible = false
	for button: MOBILE_BUTTON in _buttons.values():
		button.visible = false
	if available:
		_sync_menu_button(PAUSE, "MOBILE_PAUSE", true)


func _set_button(id: StringName, action: StringName, permitted: bool) -> void:
	_buttons[id].visible = permitted
	_button_actions[id] = action


func _sync_menu_button(id: StringName, caption_key: String, permitted: bool) -> void:
	_set_button(id, id, permitted)
	_buttons[id].caption = TEXT.text(caption_key)


func _sync_attack_button() -> void:
	var button := _buttons[ATTACK]
	var action := _player.attack_action
	_set_button(ATTACK, action, _player.is_action_allowed(action))
	var weapon := _player.weapon_controller.equipped
	var definition := weapon.definition if weapon != null else null
	var has_icon := definition != null and definition.icon != null
	button.icon = definition.icon if has_icon else ATTACK_ICON
	button.icon_scale = 0.62
	var badge := ""
	if definition != null and is_instance_valid(_player.ammo):
		var attack := definition.normal_attack
		if attack != null and not attack.ammo_id.is_empty():
			badge = str(_player.ammo.get_amount(attack.ammo_id))
	button.badge = badge


## The weapon skill spends Chaos, so its ring is the Chaos gauge.
func _sync_skill_button() -> void:
	var button := _buttons[SKILL]
	var action := _player.secondary_attack_action
	var weapon := _player.weapon_controller.equipped
	var attack := weapon.get_attack(&"secondary") if weapon != null else null
	_set_button(SKILL, action, attack != null and _player.is_action_allowed(action))
	if attack == null or _player.chaos == null:
		return
	button.icon = attack.skill_icon if attack.skill_icon != null else CHAOS_ICON
	button.icon_scale = 0.62
	var maximum := _player.chaos.maximum
	button.ring_fraction = _player.chaos.current / maximum if maximum > 0.0 else 0.0
	button.dimmed = not _player.chaos.is_full()


## Shown only while something is actually in reach, so an idle HUD has one button fewer.
func _sync_interact_button() -> void:
	_interaction = _available_interaction()
	var allowed := not _player.tutorial_active or _player.is_action_allowed(INTERACT)
	_set_button(INTERACT, INTERACT, allowed and _interaction != null)
	if _interaction != null:
		_buttons[INTERACT].caption = TEXT.text(_interaction.prompt_text)


func _available_interaction() -> NpcInteractionArea:
	for node: Node in get_tree().get_nodes_in_group(NpcInteractionArea.CURSOR_GROUP):
		var area := node as NpcInteractionArea
		if area != null and area.is_cursor_interaction_available():
			return area
	return null


func _sync_potion_buttons() -> void:
	var potions := _player.potion
	var potion := _buttons[POTION]
	var swap := _buttons[SWAP]
	_set_button(POTION, POTION, _player.is_action_allowed(POTION))
	_set_button(SWAP, SWAP, _player.is_action_allowed(SWAP))
	if not is_instance_valid(potions):
		return
	var main := potions.equipped_potion
	var amount := potions.get_equipped_quantity()
	potion.icon = main.icon if main != null else null
	potion.icon_scale = 0.64
	potion.badge = str(amount) if main != null else ""
	potion.dimmed = amount <= 0
	potion.caption = ""
	var backup := potions.secondary_potion
	swap.icon = backup.icon if backup != null else SWAP_ICON
	swap.icon_scale = 0.62
	swap.corner_icon = SWAP_ICON if backup != null else null
	swap.badge = str(potions.get_secondary_quantity()) if backup != null else ""


func _sync_charm_button(index: int) -> void:
	var id := CHARM_IDS[index]
	var button := _buttons[id]
	var manager := _player.charm_socket_manager
	var slot: int = CHARM_SOCKETS[index]
	var unlocked := (
		is_instance_valid(manager) and manager.registry != null and manager.is_socket_unlocked(slot)
	)
	var runtime: CharmRuntime = manager.registry.get_equipped(slot) if unlocked else null
	_charm_feedback[id].bind_runtime(runtime)
	button.visible = unlocked and not _player.tutorial_active
	if not unlocked:
		return
	_button_actions[id] = manager.get_slot_action(slot)
	var definition: CharmData = runtime.definition if runtime != null else null
	button.aimable = (
		runtime != null and runtime.effect.is_aimed() and runtime.cooldown_remaining <= 0.0
	)
	button.icon = definition.sprite if definition != null else null
	button.badge = str(index + 1)
	button.dimmed = definition == null
	var recall := runtime.effect as DeadMansAnchorEffect if runtime != null else null
	var recall_fraction := recall.get_recast_fraction() if is_instance_valid(recall) else 0.0
	button.ring_color = RECALL_RING_COLOR
	button.ring_fraction = recall_fraction if recall_fraction > 0.0 else -1.0
	var cooling := definition != null and recall_fraction <= 0.0
	button.set_cooldown(
		runtime.cooldown_remaining if cooling else 0.0,
		definition.cooldown_seconds if cooling else 0.0
	)


## The control the running lesson asks for, unless a finger is already on it.
func _lesson_target() -> Control:
	if not _panel.visible or not TOUCH_UI.enabled():
		return null
	for ui: Node in get_tree().get_nodes_in_group(DIALOGUE_GROUP):
		if not (ui as CanvasLayer).visible or bool(ui.get("talking")):
			continue
		var action := HIGHLIGHT.action_for(ui)
		if action.is_empty():
			continue
		if action == MOVE:
			return _move if _move.visible and not MOVE in _touch_controls.values() else null
		for id: StringName in _buttons:
			if _button_actions.get(id, &"") == action and _buttons[id].visible:
				return null if id in _touch_controls.values() else _buttons[id]
	return null


func _show_tap_indicator() -> void:
	for node: Node in get_tree().get_nodes_in_group(INDICATOR_GROUP):
		if node.get("texture") != UI_STYLES.DIALOGUE_CONTINUE_TOUCH:
			node.set("texture", UI_STYLES.DIALOGUE_CONTINUE_TOUCH)


func _timeline_active() -> bool:
	var dialogic := get_node_or_null("/root/Dialogic")
	return is_instance_valid(dialogic) and dialogic.get("current_timeline") != null


func _dialogue_active() -> bool:
	if _timeline_active():
		return true
	for node: Node in get_tree().get_nodes_in_group(DIALOGUE_GROUP):
		if bool(node.get("talking")):
			return true
	return false


func _on_game_state_changed(_state: int) -> void:
	_sync_controls()


func _handle_finger(index: int, position: Vector2, pressed: bool, canceled: bool) -> void:
	if not pressed:
		if _touch_controls.has(index):
			if not _free_taps.has(index):
				get_viewport().set_input_as_handled()
			_release_finger(index, canceled)
		if _free_taps.has(index):
			var tap := _free_taps[index]
			_free_taps.erase(index)
			var quick: bool = Time.get_ticks_msec() - int(tap.at) <= TAP_MILLISECONDS
			var card: Variant = tap.card
			if card != null:
				get_viewport().set_input_as_handled()
			if not canceled and quick and position.distance_to(tap.position) <= TAP_SLOP_PIXELS:
				if card == null:
					_on_free_tap()
				elif is_instance_valid(card):
					card.call("open_log")
		return
	var control_id := _control_at(position)
	# Open screen around the resting stick still takes a quick tap: the next line, or Interact.
	var open_screen := control_id.is_empty()
	if control_id == MOVE:
		open_screen = not _move.get_global_rect().has_point(position)
	if open_screen:
		var card := _tap_card_at(position) if control_id.is_empty() else null
		_free_taps[index] = {position = position, at = Time.get_ticks_msec(), card = card}
		if card != null:
			get_viewport().set_input_as_handled()
	if control_id.is_empty():
		return
	if not open_screen:
		get_viewport().set_input_as_handled()
	if control_id in _touch_controls.values():
		return
	_touch_controls[index] = control_id
	_touch_origins[index] = position
	if control_id == MOVE:
		_move.position = position - _panel.position - _move.size * 0.5
		_drag_finger(index, position)
		return
	_press_button(index, control_id)


func _press_button(index: int, id: StringName) -> void:
	var button := _buttons[id]
	if id in AIMED_CONTROLS:
		_player.mobile_aim_offset_pixels = Vector2.ZERO
	button.held = true
	if id == SWAP:
		_swap_pressed_at = Time.get_ticks_msec()
		return
	if button.aimable and _aim_finger == NO_FINGER:
		_aim_finger = index
		_aim_stick.open(button.position + button.size * 0.5, _panel.size)
		var slot: int = CHARM_SOCKETS[CHARM_IDS.find(id)]
		var runtime := _player.charm_socket_manager.registry.get_equipped(slot)
		if not runtime.effect.activates_on_release():
			_pending_casts[index] = slot
			return
	_send_action(_button_actions[id], 1.0)


## Taps on open screen continue a line first, then use whatever is in reach.
func _on_free_tap() -> void:
	if _dialogue_active():
		# A real or emulated click already advances the line by itself.
		if not TOUCH_UI.enabled() or TOUCH_UI.is_simulated():
			return
		if get_tree().get_nodes_in_group(CHOICE_GROUP).any(_is_shown):
			return
		var dialogic := get_node_or_null("/root/Dialogic")
		if is_instance_valid(dialogic) and dialogic.get("current_timeline") != null:
			(dialogic.get("Inputs") as Node).call("handle_input")
		else:
			_tap_action(DIALOGUE_NEXT)
	elif _available_interaction() != null and _buttons[INTERACT].visible:
		_tap_action(INTERACT)


func _is_shown(node: Node) -> bool:
	return (node as CanvasItem).is_visible_in_tree()


func _drag_finger(index: int, position: Vector2) -> void:
	var id: StringName = _touch_controls.get(index, &"")
	if id.is_empty():
		return
	get_viewport().set_input_as_handled()
	if id == MOVE:
		_move.call("update_from", position - _panel.position)
		_set_movement(_move.get("direction"))
	elif id in AIMED_CONTROLS:
		var drag := position - _touch_origins[index]
		var aimed := drag.length() >= AIM_DEADZONE_PIXELS
		if index == _aim_finger:
			# Pulled back to the middle, the Charm goes where Foxy faces again.
			var pull := _aim_stick.pull(drag)
			_player.mobile_aim_offset_pixels = pull * CHARM_REACH_PIXELS if aimed else Vector2.ZERO
		elif aimed:
			_player.mobile_aim_offset_pixels = drag.normalized() * AIM_REACH_PIXELS


func _release_finger(index: int, canceled: bool) -> void:
	var id := _touch_controls[index]
	_touch_controls.erase(index)
	_touch_origins.erase(index)
	if id == MOVE:
		_move.position = _move_home
		_move.set("direction", Vector2.ZERO)
		_set_movement(Vector2.ZERO)
		return
	_buttons[id].held = false
	if index == _aim_finger:
		_aim_finger = NO_FINGER
		_aim_stick.close()
	if _pending_casts.has(index):
		if not canceled and _buttons[id].visible:
			_player.charm_socket_manager.activate_socket(_pending_casts[index])
		_pending_casts.erase(index)
	elif id == SWAP:
		if _swap_pressed_at >= 0 and not canceled:
			_swap_potions()
		_swap_pressed_at = -1
	else:
		_send_action(_button_actions[id], 0.0)


## A quick tap swaps the two loaded bottles, the same as a quick press of the desktop key.
func _swap_potions() -> void:
	var potions := _player.potion
	if not is_instance_valid(potions):
		return
	if potions.secondary_potion == null:
		_open_potion_wheel()
	else:
		potions.swap_potions()


func _update_swap_hold() -> void:
	if _swap_pressed_at < 0:
		return
	var selector := _player.potion_selector
	var hold := selector.hold_seconds if is_instance_valid(selector) else DEFAULT_HOLD_SECONDS
	if Time.get_ticks_msec() - _swap_pressed_at >= hold * MILLISECONDS_PER_SECOND:
		_swap_pressed_at = -1
		_open_potion_wheel()


func _open_potion_wheel() -> void:
	if is_instance_valid(_player.potion_selector):
		_player.potion_selector.open_for_touch()
		_sync_controls()


func _control_at(position: Vector2) -> StringName:
	for id: StringName in _buttons:
		var button := _buttons[id]
		if button.visible and button.covers(position):
			return id
	if _move.visible and not MOVE in _touch_controls.values() and _move_reach().has_point(position):
		return MOVE
	return &""


## A HUD card under the finger that does something when tapped.
func _tap_card_at(position: Vector2) -> Node:
	for card: Node in get_tree().get_nodes_in_group(TAP_CARD_GROUP):
		if card.call("takes_tap", position):
			return card
	return null


## The stick comes to a finger anywhere around its resting place, then goes back.
func _move_reach() -> Rect2:
	var home := Rect2(_panel.position + _move_home, _move.size)
	return home.grow(_move.size.x * MOVE_REACH)


func _set_movement(direction: Vector2) -> void:
	var strengths := [
		maxf(-direction.x, 0.0),
		maxf(direction.x, 0.0),
		maxf(-direction.y, 0.0),
		maxf(direction.y, 0.0),
	]
	for index in MOVE_ACTIONS.size():
		var action := MOVE_ACTIONS[index]
		var strength: float = strengths[index]
		if not is_equal_approx(_move_strengths.get(action, 0.0), strength):
			_move_strengths[action] = strength
			_send_action(action, strength)


func _tap_action(action: StringName) -> void:
	_send_action(action, 1.0)
	_send_action(action, 0.0)


func _send_action(action: StringName, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.device = ACTION_DEVICE
	event.pressed = strength > 0.0
	event.strength = strength
	Input.parse_input_event(event)


func _cancel_touches() -> void:
	_free_taps.clear()
	_swap_pressed_at = -1
	if not _touch_controls.is_empty() and is_instance_valid(_player.charm_registry):
		_player.charm_registry.input_cancelled()
	if not _touch_controls.is_empty() and is_instance_valid(_player.weapon_controller):
		if _player.weapon_controller.is_aiming():
			_player.weapon_controller.cancel()
	for index: int in _touch_controls.keys():
		_release_finger(index, true)
	if is_instance_valid(_player):
		_player.mobile_aim_offset_pixels = Vector2.ZERO
