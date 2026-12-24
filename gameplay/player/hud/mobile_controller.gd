extends CanvasLayer
## Routes each finger independently and forwards actions to the existing gameplay handlers.

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const MOBILE_JOYSTICK := preload("res://gameplay/player/hud/mobile_joystick.gd")
const ATTACK_ICON := preload("res://assets/ui/HUD_Fox/Journey/attack_icon.svg")
const BAG_ICON := preload("res://assets/ui/HUD_Fox/Weapons/Backpack_Icon.png")
const DASH_ICON := preload("res://assets/ui/mobile/dash.svg")
const POTION_SWAP_ICON := preload("res://assets/ui/mobile/potion_swap.svg")
const CHAOS_ICON := preload("res://assets/ui/player_hud/weapon_skills/ChaosPoint.png")

const MOVE_ACTIONS: Array[StringName] = [&"left", &"right", &"up", &"down"]
const CHARM_SOCKETS := CharmConstants.SOCKET_UNLOCK_ORDER
const MOVE := &"move"
const ATTACK := &"attack"
const CHAOS := &"chaos"
const DASH := &"dash"
const SWAP := &"swap_potion"
const NEXT := &"ui_accept"
const DIALOGUE_NEXT := &"dialogic_default_action"
const PREVIEW_FINGER := -2
const ACTION_DEVICE := 32
const EDGE_MARGIN_PIXELS := 24.0
const STICK_SIZE_PIXELS := 148.0
const ATTACK_BUTTON_SIZE_PIXELS := 108.0
const CHAOS_BUTTON_SIZE_PIXELS := 58.0
const DASH_BUTTON_SIZE_PIXELS := 76.0
const POTION_SWAP_BUTTON_SIZE_PIXELS := 50.0
const POTION_SWAP_GAP_PIXELS := 8.0
const FONT_SIZE := 21
const PAPER := Color("#ffe9c0")

@export var force_visible_for_testing := false

var _player: Player
var _manager: Node
var _panel: Control
var _move: Control
var _buttons: Dictionary[StringName, Button] = {}
var _button_actions: Dictionary[StringName, StringName] = {}
var _touch_controls: Dictionary[int, StringName] = {}
var _touch_origins: Dictionary[int, Vector2] = {}
var _move_strengths: Dictionary[StringName, float] = {}
var _previous_mouse_emulation := true
var _changed_mouse_emulation := false
var _gameplay_visible := false
var _preview := false


func _ready() -> void:
	_preview = force_visible_for_testing or "--mobile-controls" in OS.get_cmdline_user_args()
	if not _preview and not _is_mobile():
		hide()
		set_process(false)
		set_process_input(false)
		return
	_player = get_parent() as Player
	_manager = get_node("/root/GameManager")
	_player.mobile_controls_active = true
	_build_controls()
	_manager.state_changed.connect(_on_game_state_changed)
	get_viewport().size_changed.connect(_update_safe_area)
	_previous_mouse_emulation = Input.emulate_mouse_from_touch
	_update_safe_area()
	_sync_controls()


func _process(_delta: float) -> void:
	_sync_controls()


func _input(event: InputEvent) -> void:
	var dialogue_active := _dialogue_active()
	var cutscene_active := _cutscene_active()
	if not (_gameplay_visible or dialogue_active or cutscene_active):
		return
	if not dialogue_active and not cutscene_active and not _can_control():
		return
	if event is InputEventScreenTouch:
		_handle_finger(event.index, event.position, event.pressed, event.canceled)
	elif _preview and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_finger(PREVIEW_FINGER, event.position, event.pressed, event.canceled)
	elif _preview and event is InputEventMouseMotion:
		_drag_finger(PREVIEW_FINGER, event.position)
	elif event is InputEventScreenDrag:
		_drag_finger(event.index, event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		for button: Button in _buttons.values():
			button.text = TEXT.text(button.get_meta(&"text_key"))
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_cancel_touches()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_cancel_touches()
		_player.mobile_controls_active = false
	if _changed_mouse_emulation:
		Input.emulate_mouse_from_touch = _previous_mouse_emulation


func _is_mobile() -> bool:
	return (
		OS.get_name() in ["Android", "iOS"]
		or OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or DisplayServer.is_touchscreen_available()
	)


func _build_controls() -> void:
	_panel = Control.new()
	_panel.name = "TouchControls"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_move = _add_stick(Vector2(0, 1), Vector2(0, -STICK_SIZE_PIXELS))
	_move.name = "MoveJoystick"

	var lower_right := Vector2(1, 1)
	_add_button(
		ATTACK,
		"MOBILE_ATTACK",
		lower_right,
		Rect2(-108, -218, ATTACK_BUTTON_SIZE_PIXELS, ATTACK_BUTTON_SIZE_PIXELS),
		ATTACK_ICON,
		true
	)
	_add_button(
		CHAOS,
		"MOBILE_SECONDARY_ATTACK",
		lower_right,
		Rect2(-174, -208, CHAOS_BUTTON_SIZE_PIXELS, CHAOS_BUTTON_SIZE_PIXELS),
		CHAOS_ICON,
		true
	)
	_add_button(
		DASH,
		"MOBILE_DASH",
		lower_right,
		Rect2(-108, -96, DASH_BUTTON_SIZE_PIXELS, DASH_BUTTON_SIZE_PIXELS),
		DASH_ICON,
		true
	)
	_add_button(&"interact", "MOBILE_INTERACT", lower_right, Rect2(-208, -98, 90, 62))
	_add_button(NEXT, "MOBILE_CONTINUE", lower_right, Rect2(-120, -82, 120, 64))
	_buttons[NEXT].hide()
	_add_button(&"potion", "MOBILE_POTION", Vector2.ZERO, Rect2(0, 0, 1, 1), null, true)
	_add_button(SWAP, "MOBILE_SWAP_POTION", Vector2.ZERO, Rect2(0, 0, 1, 1), POTION_SWAP_ICON, true)

	for index in CHARM_SOCKETS.size():
		var control_id := StringName("charm_%d" % index)
		var rect := Rect2(-248 + 84 * index, -234, 80, 64)
		_add_button(control_id, "MOBILE_CHARM_SLOT", lower_right, rect, UI_ICONS.CHARM)

	var top_center := Vector2(0.5, 0)
	_add_button(&"inventory", "Inventory", top_center, Rect2(-174, 0, 124, 54), BAG_ICON)
	_add_button(&"open_world_map", "MOBILE_MAP", top_center, Rect2(-42, 0, 84, 54))
	_add_button(&"ui_cancel", "MOBILE_PAUSE", top_center, Rect2(50, 0, 100, 54))
	_buttons[&"potion"].modulate.a = 0.02


func _add_stick(anchor: Vector2, offset: Vector2) -> Control:
	var stick := MOBILE_JOYSTICK.new() as Control
	_place_control(stick, anchor, Rect2(offset, Vector2.ONE * STICK_SIZE_PIXELS))
	return stick


func _add_button(
	id: StringName,
	key: String,
	anchor: Vector2,
	rect: Rect2,
	icon: Texture2D = null,
	icon_only: bool = false
) -> void:
	var button := Button.new()
	button.name = id
	button.text = "" if icon_only else TEXT.text(key)
	button.set_meta(&"text_key", key)
	button.icon = icon
	button.expand_icon = true
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override(&"font", UI_FONTS.HANDWRITING)
	button.add_theme_font_size_override(&"font_size", FONT_SIZE)
	button.add_theme_constant_override(
		&"icon_max_width", int(rect.size.y - 16.0) if icon_only else 24
	)
	button.add_theme_color_override(&"font_color", PAPER)
	button.add_theme_color_override(&"font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override(
		&"normal", _button_style(Color("#241a21d9"), Color("#aa7a54"))
	)
	button.add_theme_stylebox_override(&"pressed", _button_style(Color("#69462c"), PAPER))
	_place_control(button, anchor, rect)
	_buttons[id] = button


func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(6)
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	return style


func _place_control(control: Control, anchor: Vector2, rect: Rect2) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(control)
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_right = rect.end.x
	control.offset_top = rect.position.y
	control.offset_bottom = rect.end.y


func _update_safe_area() -> void:
	var bounds := get_viewport().get_visible_rect()
	if _is_mobile():
		var window := get_window()
		var screen_to_viewport := window.get_screen_transform().affine_inverse()
		var safe := screen_to_viewport * Rect2(DisplayServer.get_display_safe_area())
		if bounds.intersects(safe):
			bounds = bounds.intersection(safe)
	bounds = bounds.grow(-EDGE_MARGIN_PIXELS)
	_panel.position = bounds.position
	_panel.size = bounds.size
	_cancel_touches()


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
	var cutscene_active := _cutscene_active()
	var hud_visible := not get_tree().has_group(&"player_hud_hidden")
	var show_controls := hud_visible and (available or dialogue_active or _is_mobile())
	if show_controls != _gameplay_visible:
		_gameplay_visible = show_controls
		_panel.visible = show_controls
		if not show_controls:
			_cancel_touches()
	if _manager.player == _player:
		_changed_mouse_emulation = true
		Input.emulate_mouse_from_touch = (
			_previous_mouse_emulation and not available and not _player.potion_selection_active
		)
	if not show_controls:
		return
	if cutscene_active and not available:
		_hide_gameplay_buttons()
		_button_actions[NEXT] = NEXT
		_button_actions[&"ui_cancel"] = &"ui_cancel"
		_buttons[NEXT].visible = true
		_buttons[&"ui_cancel"].text = TEXT.text("MOBILE_SKIP")
		_buttons[&"ui_cancel"].set_meta(&"text_key", "MOBILE_SKIP")
		_buttons[&"ui_cancel"].visible = true
		return
	if dialogue_active and not available:
		_hide_gameplay_buttons()
		_button_actions[NEXT] = NEXT
		_buttons[NEXT].visible = true
		return
	if not available:
		_hide_gameplay_buttons()
		_move.show()
		_move.visible = _player.is_action_allowed(MOVE)
		return

	_move.visible = _player.is_action_allowed(MOVE)
	_set_button(ATTACK, _player.attack_action)
	_set_button(DASH, _player.dash_action)
	_sync_attack_button()
	_sync_chaos_button()
	_set_button(
		&"interact", &"interact", not _player.tutorial_active and not _player.dialogue_restricted
	)
	_set_button(&"potion", &"potion")
	_set_button(SWAP, SWAP)
	_set_button(&"inventory", &"inventory")
	_set_button(&"open_world_map", &"open_world_map", _player.is_action_allowed(&"world_map"))
	_set_button(&"ui_cancel", &"ui_cancel", not _player.dialogue_restricted)
	_button_actions[NEXT] = NEXT
	_buttons[NEXT].visible = _player.dialogue_restricted
	_align_potion_controls()
	for index in CHARM_SOCKETS.size():
		_sync_charm_button(index)


func _set_button(id: StringName, action: StringName, permitted: bool = false) -> void:
	var button := _buttons[id]
	button.visible = permitted or _player.is_action_allowed(action)
	_button_actions[id] = action


func _hide_gameplay_buttons() -> void:
	for id: StringName in _buttons:
		_buttons[id].visible = false
	_move.hide()


func _dialogue_active() -> bool:
	var dialogic := get_node_or_null("/root/Dialogic")
	if is_instance_valid(dialogic) and dialogic.get("current_timeline") != null:
		return true
	for node: Node in get_tree().get_nodes_in_group(&"mobile_dialogue_ui"):
		if bool(node.get("talking")):
			return true
	return false


func _cutscene_active() -> bool:
	return not get_tree().get_nodes_in_group(&"mobile_cutscene_ui").is_empty()


func _sync_attack_button() -> void:
	var weapon := _player.weapon_controller.equipped
	_buttons[ATTACK].icon = (
		weapon.definition.icon
		if weapon != null and weapon.definition != null and weapon.definition.icon != null
		else ATTACK_ICON
	)


func _sync_chaos_button() -> void:
	var weapon := _player.weapon_controller.equipped
	var attack := weapon.get_attack(&"secondary") if weapon != null else null
	var ready := (
		_player.chaos != null
		and _player.chaos.is_full()
		and attack != null
		and _player.is_action_allowed(_player.secondary_attack_action)
	)
	_buttons[CHAOS].visible = ready
	_buttons[CHAOS].icon = attack.skill_icon if ready and attack.skill_icon != null else CHAOS_ICON
	_button_actions[CHAOS] = _player.secondary_attack_action


func _align_potion_controls() -> void:
	var socket := _player.get_node_or_null("PlayerHUD/EquipmentControl/Potion_socket") as Control
	if not is_instance_valid(socket):
		return
	var rect := socket.get_global_rect()
	_set_top_left_rect(_buttons[&"potion"], rect)
	_set_top_left_rect(
		_buttons[SWAP],
		Rect2(
			(
				rect.position
				+ Vector2(-(POTION_SWAP_BUTTON_SIZE_PIXELS + POTION_SWAP_GAP_PIXELS), 14.0)
			),
			Vector2.ONE * POTION_SWAP_BUTTON_SIZE_PIXELS
		)
	)


func _set_top_left_rect(control: Control, rect: Rect2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position - _panel.position
	control.size = rect.size


func _sync_charm_button(index: int) -> void:
	var button := _buttons[StringName("charm_%d" % index)]
	var manager := _player.charm_socket_manager
	var slot: int = CHARM_SOCKETS[index]
	var runtime: CharmRuntime
	if is_instance_valid(manager) and manager.registry != null and manager.is_socket_unlocked(slot):
		runtime = manager.registry.get_equipped(slot)
	button.visible = (
		not _player.tutorial_active
		and not _player.dialogue_restricted
		and runtime != null
		and runtime.definition.is_active()
	)
	if button.visible:
		button.icon = runtime.definition.sprite
		var action := manager.get_slot_action(slot)
		_button_actions[StringName(button.name)] = action
		var recall := runtime.effect as DeadMansAnchorEffect
		var can_recall := is_instance_valid(recall) and recall.get_recast_fraction() > 0.0
		button.modulate.a = 0.55 if runtime.cooldown_remaining > 0.0 and not can_recall else 1.0


func _on_game_state_changed(_state: int) -> void:
	_sync_controls()


func _handle_finger(index: int, position: Vector2, pressed: bool, canceled: bool) -> void:
	if not pressed:
		if _touch_controls.has(index):
			get_viewport().set_input_as_handled()
			if canceled:
				_cancel_touches()
			else:
				_release_finger(index, false)
		return
	var control_id := _control_at(position)
	if control_id.is_empty() or control_id in _touch_controls.values():
		return
	get_viewport().set_input_as_handled()
	_touch_controls[index] = control_id
	_touch_origins[index] = position
	match control_id:
		MOVE:
			_drag_finger(index, position)
		SWAP:
			_buttons[SWAP].set_pressed_no_signal(true)
		_:
			_buttons[control_id].set_pressed_no_signal(true)
			_send_control_action(control_id, 1.0)


func _drag_finger(index: int, position: Vector2) -> void:
	var id: StringName = _touch_controls.get(index, &"")
	if id.is_empty():
		return
	get_viewport().set_input_as_handled()
	var point := position - _panel.position
	match id:
		MOVE:
			_move.call("update_from", point)
			_set_movement(_move.get("direction"))


func _release_finger(index: int, canceled: bool) -> void:
	var id := _touch_controls[index]
	_touch_controls.erase(index)
	_touch_origins.erase(index)
	match id:
		MOVE:
			_move.set("direction", Vector2.ZERO)
			_set_movement(Vector2.ZERO)
		SWAP:
			_buttons[SWAP].set_pressed_no_signal(false)
			if not canceled and is_instance_valid(_player.potion_selector):
				_player.potion_selector.open_for_touch()
				_sync_controls()
		_:
			_buttons[id].set_pressed_no_signal(false)
			_send_control_action(id, 0.0)


func _control_at(position: Vector2) -> StringName:
	for id: StringName in _buttons:
		var button := _buttons[id]
		if button.visible and button.get_global_rect().has_point(position):
			return id
	if _move.visible and _move.get_global_rect().has_point(position):
		return MOVE
	return &""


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


func _send_action(action: StringName, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.device = ACTION_DEVICE
	event.pressed = strength > 0.0
	event.strength = strength
	Input.parse_input_event(event)


func _send_control_action(control_id: StringName, strength: float) -> void:
	_send_action(_button_actions[control_id], strength)
	if control_id == NEXT:
		_send_action(DIALOGUE_NEXT, strength)


func _cancel_touches() -> void:
	if not _touch_controls.is_empty() and is_instance_valid(_player.charm_registry):
		_player.charm_registry.input_cancelled()
	if is_instance_valid(_player) and is_instance_valid(_player.weapon_controller):
		if _player.weapon_controller.is_aiming():
			_player.weapon_controller.cancel()
	for index: int in _touch_controls.keys():
		_release_finger(index, true)
	if is_instance_valid(_player):
		_player.mobile_aim_offset_pixels = Vector2.ZERO
