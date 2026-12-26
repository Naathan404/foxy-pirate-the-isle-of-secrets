class_name PotionQuickSelect
extends RadialWheel
## Owns tap/hold selection and its overlay; PotionComponent remains the equipment authority.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const TEXT := preload("res://ui/localization/game_text.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/potion_wheel_slot.tscn")
const HINT_ICON_HEIGHT_PIXELS := 30
const MILLIS_PER_SECOND := 1000.0
const EMPTY_COLOR := Color(0.85, 0.27, 0.29)

@export var catalog: Array[Potion] = []
@export var swap_action: StringName = &"swap_potion"
@export_range(0.1, 0.6, 0.01) var hold_seconds: float = 0.22
@export_range(0.05, 1.0, 0.01) var slow_motion_scale: float = 0.18
@export var unavailable_icon_tint := Color(0.45, 0.37, 0.37, 0.6)

var _player: Player
var _potions: PotionComponent
var _pending: bool = false
var _opened: bool = false
var _touch_selection := false
var _selection_finger := -1
var _pressed_at: int = 0
var _selection_click: InputEventMouseButton
var _selection_click_held: bool = false
var _click_block_until_frame: int = -1

@onready var _center_count: Label = $CenterContent/CenterCount
@onready var _hitstop = get_node("/root/HitstopController")
@onready var _game_manager = get_node("/root/GameManager")


func _ready() -> void:
	super()
	set_process(false)
	set_process_input(false)
	_refresh_hint()
	for potion: Potion in catalog:
		if potion == null:
			push_error("PotionQuickSelect: catalog entries must reference a potion")
			continue
		var slot := SLOT_SCENE.instantiate() as Control
		add_child(slot)
		_slots.append(slot)
		(slot.get_node("Icon") as TextureRect).texture = potion.icon
	_layout_slots()


func configure(player: Player, potions: PotionComponent) -> void:
	if not is_instance_valid(player) or not is_instance_valid(potions) or potions.inventory == null:
		return
	_player = player
	_potions = potions
	_potions.inventory.changed.connect(_refresh_if_open)
	_potions.equipped_potion_changed.connect(_on_equipment_changed)
	_potions.secondary_potion_changed.connect(_on_equipment_changed)
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if _touch_selection and event is InputEventScreenTouch:
		_handle_touch_selection(event.index, event.position, event.pressed, event.canceled)
		return
	if (
		_touch_selection
		and TOUCH_UI.is_simulated()
		and event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		_handle_touch_selection(0, event.position, event.pressed, event.canceled)
		return
	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_RIGHT
		and (_opened or _selection_click_held)
	):
		if event.pressed and _opened and _can_interact():
			_selection_click = event
			_selection_click_held = true
			if _confirm_selection(true):
				cancel_selection()
		elif not event.pressed:
			_selection_click_held = false
			_click_block_until_frame = Engine.get_physics_frames() + 1
			set_process(_pending or _opened)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(swap_action) and _can_interact():
		_pending = true
		_pressed_at = Time.get_ticks_msec()
		set_process(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_released(swap_action) and (_pending or _opened):
		if _can_interact():
			if _opened:
				_confirm_selection()
			elif _elapsed_hold() < hold_seconds:
				_potions.swap_potions()
		cancel_selection()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel") and (_pending or _opened):
		cancel_selection()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _selection_click_held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_selection_click_held = false
		_click_block_until_frame = Engine.get_physics_frames() + 1
	if not _pending and not _opened:
		set_process(_selection_click_held)
		return
	if not _can_interact():
		cancel_selection()
		return
	if _pending and _elapsed_hold() >= hold_seconds:
		_open_selection()
	if _opened and not _touch_selection:
		_update_hover()


## Mobile taps a bottle on the same wheel that desktop opens by holding its binding.
func open_for_touch() -> void:
	if not _opened and _can_interact():
		_open_selection(true)


func _elapsed_hold() -> float:
	return (Time.get_ticks_msec() - _pressed_at) / MILLIS_PER_SECOND


func _can_interact() -> bool:
	return (
		is_instance_valid(_player)
		and is_instance_valid(_potions)
		and not _player.dead
		and not _player.blocked
		and not (is_instance_valid(_player.performance) and _player.performance.holds_input())
		and _player.is_action_allowed(swap_action)
		and not get_tree().paused
		and _game_manager.state == _game_manager.State.PLAYING
		and (not is_instance_valid(_player.inventory_ui) or not _player.inventory_ui.is_open())
	)


func _open_selection(for_touch: bool = false) -> void:
	# Clear aim/buffers before setting our own input gate; opening must not cancel itself.
	_player.clear_gameplay_input()
	_pending = false
	_opened = true
	_touch_selection = for_touch
	_player.potion_selection_active = true
	_player.set_horizontal_velocity(Vector3.ZERO)
	_hitstop.begin_slow_motion(self, slow_motion_scale)
	_refresh_hint()
	_show_wheel()
	set_process(true)


func cancel_selection() -> void:
	_pending = false
	if _opened:
		_opened = false
		if not is_queued_for_deletion() and not get_tree().paused:
			_audio.play_menu_cue(_audio.MenuCue.WHEEL_CLOSE)
		_hitstop.end_slow_motion(self)
		if is_instance_valid(_player):
			_player.potion_selection_active = false
	_hide_wheel()
	_touch_selection = false
	_selection_finger = -1
	set_process(_selection_click_held)


## Polling bypasses handled events. Guard whichever attack currently uses the wheel click.
func blocks_attack(action: StringName) -> bool:
	# A press and release in one frame can leave Input.is_action_just_pressed() true.
	if not _selection_click_held and Engine.get_physics_frames() > _click_block_until_frame:
		return false
	return (
		_selection_click != null
		and InputMap.has_action(action)
		and InputMap.event_is_action(_selection_click, action)
	)


func _confirm_selection(secondary: bool = false) -> bool:
	_update_hover()
	if _hovered < 0:
		return false
	if secondary:
		return _potions.equip_secondary_potion(catalog[_hovered])
	return _potions.equip_potion(catalog[_hovered])


func _uses_pointer() -> bool:
	return not _touch_selection


func _handle_touch_selection(
	index: int, position_in_view: Vector2, pressed: bool, canceled: bool
) -> void:
	get_viewport().set_input_as_handled()
	if pressed and _selection_finger < 0:
		_selection_finger = index
	elif not pressed and index == _selection_finger:
		_selection_finger = -1
		if canceled:
			return
		var local_point := get_global_transform_with_canvas().affine_inverse() * position_in_view
		_update_hover_at(local_point)
		if _hovered < 0 or _potions.equip_potion(catalog[_hovered]):
			cancel_selection()


func _refresh_if_open() -> void:
	if _opened:
		_refresh_slots()


func _on_equipment_changed(_potion: Potion) -> void:
	_refresh_if_open()


func _refresh_slots() -> void:
	for index in _slots.size():
		var potion: Potion = catalog[index]
		var quantity: int = _potions.inventory.count_item(potion.item_id)
		var slot: Control = _slots[index]
		(slot.get_node("Frame") as TextureRect).texture = (
			UI_ICONS.SLOT_FILLED if quantity > 0 else UI_ICONS.SLOT_LOCKED
		)
		var selection := slot.get_node("Selection") as TextureRect
		selection.visible = (
			index == _hovered
			or _potions.is_equipped(potion)
			or _potions.is_secondary_equipped(potion)
		)
		selection.modulate.a = 1.0 if index == _hovered else 0.45
		var icon := slot.get_node("Icon") as TextureRect
		icon.modulate = Color.WHITE if quantity > 0 else unavailable_icon_tint
		(slot.get_node("Count") as Label).text = str(quantity)
		var assignment := slot.get_node("Assignment") as Label
		assignment.text = (TEXT.text("GAME_TEXT_0476") if _potions.is_equipped(potion) else "")
		if _potions.is_secondary_equipped(potion):
			assignment.text = TEXT.text("GAME_TEXT_0142")
	_center_name.text = TEXT.text("GAME_TEXT_0705")
	_center_count.text = TEXT.text("GAME_TEXT_0450")
	_center_count.modulate = Color.WHITE
	if _hovered >= 0:
		var potion: Potion = catalog[_hovered]
		var quantity: int = _potions.inventory.count_item(potion.item_id)
		_center_name.text = TEXT.text(potion.display_name)
		_center_count.text = (
			TEXT.text("GAME_TEXT_0021") % quantity if quantity > 0 else TEXT.text("GAME_TEXT_0330")
		)
		_center_count.modulate = selected_rim_color if quantity > 0 else EMPTY_COLOR
	_center_content.reset_size.call_deferred()
	queue_redraw()


func _swap_key_name() -> String:
	return InventoryMenuFormat.action_key(swap_action)


func _refresh_hint() -> void:
	if _touch_selection:
		_hint.text = TEXT.text("MOBILE_POTION_WHEEL_HINT")
		return
	var key_name := _swap_key_name()
	# Keep custom bindings accurate instead of showing R after a rebind.
	var main_key := _hint_icon(INPUT_ICONS.KEY_R) if key_name == "R" else key_name
	_hint.text = (
		TEXT.text("GAME_TEXT_0651")
		% [main_key, _hint_icon(INPUT_ICONS.MOUSE_RIGHT), _hint_icon(INPUT_ICONS.KEY_ESCAPE)]
	)


func _hint_icon(texture: Texture2D) -> String:
	var width := roundi(HINT_ICON_HEIGHT_PIXELS * texture.get_width() / float(texture.get_height()))
	return "[img=%dx%d]%s[/img]" % [width, HINT_ICON_HEIGHT_PIXELS, texture.resource_path]


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		cancel_selection()


func _exit_tree() -> void:
	if _opened:
		cancel_selection()
