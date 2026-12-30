class_name NpcInteractionArea
extends Area3D

## Reusable proximity interaction for NPCs and objects (campfires, buildings, boards). Only the
## `interact` action (Space) starts it, so attacking with the mouse beside an NPC never opens a
## conversation. It stops handling input while a conversation is active so Dialogic can
## receive its own advance/choice keys.

signal interaction_requested(interactor: Player)

const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const PROMPT_SCENE := preload("res://gameplay/npcs/base/interaction_prompt.tscn")
const PROMPT_GAP_PIXELS := 12.0
const SCREEN_MARGIN_PIXELS := 12.0
const FADE_SECONDS := 0.16
const ENTER_OFFSET_PIXELS := 6.0
const INTERACT_ACTION := &"interact"
const CURSOR_GROUP := &"cursor_interactions"
const COST_CHIP_SCENE := preload("res://gameplay/forge/tortuga_cost_chip.tscn")
const ICON_HEIGHT_PIXELS := 32.0
## Drawn keycaps for bindings that have one; any other key falls back to a text keycap.
const KEY_ICONS := {
	KEY_SPACE: INPUT_ICONS.KEY_SPACE,
	KEY_ENTER: INPUT_ICONS.KEY_ENTER,
}

@export_range(0.0, 10.0, 0.1) var prompt_height: float = 2.2
## Word shown above the object, e.g. "Talk" for NPCs or "Rest" for a campfire.
@export var prompt_text: String = "Talk"
## Optional action font; empty uses the shared Inventory theme.
@export var prompt_font: Font
## Screen picking footprint in world units; independent of the larger proximity trigger.
@export var cursor_hover_size_units := Vector2(1.4, 1.8)

var _enabled := true
var _interactors: Array[Player] = []
var _prompt: PanelContainer
var _action_label: Label
var _key_label: Label
var _keycap: PanelContainer
var _key_icon: TextureRect
var _cost_chip: TortugaCostChip
var _prompt_tween: Tween
var _presented := false
var _enter_offset := 0.0
var _lift := PlayerCardLift.new()


func _ready() -> void:
	add_to_group(CURSOR_GROUP)
	_prompt = _create_prompt()
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_prompt_key)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	for body in get_overlapping_bodies():
		_register_interactor(body)
	_refresh_input()


func _process(delta: float) -> void:
	var interactor := _get_interactor()
	var available := _enabled and interactor != null and not interactor.blocked
	# A journal card is on screen: the conversation waits until it is gone.
	available = available and not JournalUnlockToast.is_showing(get_tree())
	set_process_unhandled_input(available)
	var camera := get_viewport().get_camera_3d()
	var anchor := global_position + Vector3.UP * prompt_height
	if camera == null or camera.is_position_behind(anchor):
		_set_presented(false)
		return
	var screen_anchor := camera.unproject_position(anchor)
	var npc := get_parent() as BaseNpc
	if npc != null and is_instance_valid(npc.visual):
		var art_anchor := camera.unproject_position(npc.visual.get_interaction_anchor())
		screen_anchor.y = minf(screen_anchor.y, art_anchor.y)
	var screen_size := get_viewport().get_visible_rect().size
	available = available and Rect2(Vector2.ZERO, screen_size).has_point(screen_anchor)
	var desired := screen_anchor - Vector2(_prompt.size.x * 0.5, _prompt.size.y + PROMPT_GAP_PIXELS)
	desired.y -= _lift.advance(
		camera, interactor, Rect2(desired, _prompt.size), delta, not _prompt.visible
	)
	var maximum := (screen_size - _prompt.size - Vector2.ONE * SCREEN_MARGIN_PIXELS).max(
		Vector2.ONE * SCREEN_MARGIN_PIXELS
	)
	_prompt.position = desired.clamp(Vector2.ONE * SCREEN_MARGIN_PIXELS, maximum)
	_prompt.position.y += _enter_offset
	_set_presented(available and is_visible_in_tree())
	if (not _enabled or interactor == null) and not _prompt.visible:
		set_process(false)


## Changes the word shown above the object, e.g. to show progress towards using it.
func set_prompt_text(text: String) -> void:
	prompt_text = text
	if _prompt != null:
		_action_label.text = text
		_prompt.reset_size()


## Adds the shared cost chip under the action, for objects that take items to use.
func set_prompt_cost(icon: Texture2D, title: String, carried: int, required: int) -> void:
	if _prompt == null:
		return
	if _cost_chip == null:
		_cost_chip = COST_CHIP_SCENE.instantiate() as TortugaCostChip
		_cost_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cost_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_prompt.get_node("Copy").add_child(_cost_chip)
	_cost_chip.set_cost(icon, title, carried, required)
	_cost_chip.show()
	_prompt.reset_size()


func clear_prompt_cost() -> void:
	if _cost_chip != null and _cost_chip.visible:
		_cost_chip.hide()
		_prompt.reset_size()


func is_cursor_interaction_available() -> bool:
	var interactor := _get_interactor()
	return (
		_enabled
		and is_visible_in_tree()
		and interactor != null
		and not interactor.blocked
		and not JournalUnlockToast.is_showing(get_tree())
	)


func get_cursor_screen_rect(camera: Camera3D) -> Rect2:
	var side := camera.global_basis.x * cursor_hover_size_units.x * 0.5
	var top := Vector3.UP * cursor_hover_size_units.y
	var corners: Array[Vector3] = [
		global_position - side,
		global_position + side,
		global_position - side + top,
		global_position + side + top,
	]
	var bounds := Rect2(camera.unproject_position(corners[0]), Vector2.ZERO)
	for corner in corners:
		if camera.is_position_behind(corner):
			return Rect2()
		bounds = bounds.expand(camera.unproject_position(corner))
	return bounds


func set_interaction_enabled(value: bool) -> void:
	_enabled = value
	_refresh_input()


## Used by short cinematics that must remove the prompt before pausing gameplay.
func hide_prompt_immediately() -> void:
	set_interaction_enabled(false)
	if _prompt_tween != null and _prompt_tween.is_valid():
		_prompt_tween.kill()
	_presented = false
	if _prompt != null:
		_prompt.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not _enabled or not event.is_action_pressed(INTERACT_ACTION) or event.is_echo():
		return
	var interactor := _get_interactor()
	if interactor == null or interactor.blocked:
		return
	get_viewport().set_input_as_handled()
	interaction_requested.emit(interactor)
	# Menus pause the game at once; a gesture held back until they close would look lost.
	if get_tree().paused or not is_instance_valid(interactor):
		return
	if is_instance_valid(interactor.performance):
		interactor.performance.reach_out()


func _get_interactor() -> Player:
	for interactor in _interactors:
		if is_instance_valid(interactor) and not interactor.dead:
			return interactor
	return null


func _create_prompt() -> PanelContainer:
	# Canvas text stays crisp and keeps the same readable size at any camera zoom.
	var canvas := CanvasLayer.new()
	canvas.name = "PromptCanvas"
	canvas.layer = 1
	add_child(canvas)
	var prompt := PROMPT_SCENE.instantiate() as PanelContainer
	canvas.add_child(prompt)
	_action_label = prompt.get_node("Copy/Action/Text") as Label
	_key_label = prompt.get_node("Copy/Action/Keycap/Key") as Label
	_keycap = prompt.get_node("Copy/Action/Keycap") as PanelContainer
	_key_icon = prompt.get_node("Copy/Action/KeyIcon") as TextureRect
	_action_label.text = prompt_text
	if prompt_font != null:
		_action_label.add_theme_font_override("font", prompt_font)
	var name_label := prompt.get_node("Copy/Name") as Label
	var npc := get_parent() as BaseNpc
	if npc != null and npc.get_npc_data() != null:
		name_label.text = npc.get_npc_data().display_name
	name_label.visible = not name_label.text.is_empty()
	return prompt


func _set_presented(value: bool) -> void:
	if _presented == value:
		return
	_presented = value
	if _prompt_tween != null and _prompt_tween.is_valid():
		_prompt_tween.kill()
	if value:
		_refresh_prompt_key()
		if not _prompt.visible:
			_prompt.modulate.a = 0.0
			_enter_offset = ENTER_OFFSET_PIXELS
		_prompt.show()
	_prompt_tween = create_tween().set_parallel().set_ignore_time_scale(true)
	_prompt_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_prompt_tween.tween_property(_prompt, "modulate:a", 1.0 if value else 0.0, FADE_SECONDS)
	_prompt_tween.tween_property(self, "_enter_offset", 0.0, FADE_SECONDS)
	if not value:
		_prompt_tween.chain().tween_callback(_prompt.hide)


## Shows the drawn icon of the bound key or mouse button, else its name in a keycap.
func _refresh_prompt_key() -> void:
	var icon: Texture2D = null
	for event: InputEvent in InputMap.action_get_events(INTERACT_ACTION):
		var key := event as InputEventKey
		if key != null:
			var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			icon = KEY_ICONS.get(code)
		elif event is InputEventMouseButton:
			if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				icon = INPUT_ICONS.MOUSE_LEFT
		break
	_key_icon.visible = icon != null
	_keycap.visible = icon == null
	if icon != null:
		_key_icon.texture = icon
		_key_icon.custom_minimum_size = Vector2(
			ICON_HEIGHT_PIXELS * icon.get_width() / icon.get_height(), ICON_HEIGHT_PIXELS
		)
	else:
		_key_label.text = InventoryMenuFormat.action_key(INTERACT_ACTION)
	_prompt.reset_size()


func _on_body_entered(body: Node3D) -> void:
	_register_interactor(body)
	_refresh_input()


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		_interactors.erase(body as Player)
	_refresh_input()


func _register_interactor(body: Node3D) -> void:
	if body is Player and not _interactors.has(body):
		_interactors.append(body)


func _refresh_input() -> void:
	var interactor := _get_interactor()
	var can_interact := _enabled and interactor != null and not interactor.blocked
	set_process_unhandled_input(can_interact)
	set_process(true)
