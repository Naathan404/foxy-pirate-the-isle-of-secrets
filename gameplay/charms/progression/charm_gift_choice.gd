extends CanvasLayer
## Three Charm cards on the Inventory's reward paper; Foxy keeps exactly one. Runs while the
## tree is paused and hands the pick back through `charm_chosen` once the screen has closed.

signal charm_chosen(charm: CharmData)

const TEXT := preload("res://ui/localization/game_text.gd")
const TEXT_FORMAT := preload("res://gameplay/ui/dialogue_text_format.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const FOCUS_SHADER := preload("res://gameplay/charms/progression/charm_gift_focus.gdshader")
const UI_THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const CARD_SCENE := preload("res://gameplay/rewards/reward_card.tscn")
const HEADING_SCENE := preload("res://gameplay/rewards/reward_heading.tscn")
const HEADING_EYEBROW := "On the house"
const HEADING_TEXT := "Choose a Charm"
const BROWSE_HINT := "CHARM_GIFT_BROWSE_HINT"
const CONFIRM_TITLE := "CHARM_GIFT_CONFIRM_TITLE"
const CONFIRM_EYEBROW := "CHARM_GIFT_CONFIRM_EYEBROW"
const CONFIRM_HINT := "CHARM_GIFT_CONFIRM_HINT"
const BACK_HINT := "CHARM_GIFT_BACK_HINT"
## What the player sees when each Charm triggers.
const FEEDBACK_HINT_BY_CHARM := {
	&"skull_cracker": "CHARM_SKULL_CRACKER_HINT",
	&"momentum_strike": "Flashes MOMENTUM when your next hit is empowered.",
	&"shadow_renment": "A shadow bursts where your dash began.",
}
## Quick comparisons stay above the detailed rules on each gift card.
const PLAYSTYLE_BY_CHARM := {
	&"skull_cracker": "CHARM_GIFT_SKULL_PLAYSTYLE",
	&"momentum_strike": "CHARM_GIFT_MOMENTUM_PLAYSTYLE",
	&"shadow_renment": "CHARM_GIFT_SHADOW_PLAYSTYLE",
}
const SUMMARY_BY_CHARM := {
	&"skull_cracker": "CHARM_GIFT_SKULL_SUMMARY",
	&"momentum_strike": "CHARM_GIFT_MOMENTUM_SUMMARY",
	&"shadow_renment": "CHARM_GIFT_SHADOW_SUMMARY",
}
const CARD_WIDTH_PIXELS := 410.0
const CARD_GAP_PIXELS := 40.0
## The card is drawn at its single-reward size, so three of them shrink to fit the screen.
const FIT_SCALE := 0.8
## Space above the card for the crest that rises over its top edge.
const CREST_ROOM_PIXELS := 130.0
const SLOT_HEIGHT_PIXELS := 600.0
const ICON_SIZE_PIXELS := 118.0
const HEADING_ROOM_PIXELS := 90.0
const BROWSE_HINT_FONT_SIZE := 20
const BROWSE_HINT_BOTTOM_PIXELS := 40.0
const HINT_HEIGHT_PIXELS := 44.0
const CONFIRM_BUTTON_SIZE_PIXELS := Vector2(280.0, 52.0)
const CONFIRM_BUTTON_GAP_PIXELS := 30
const VEIL_COLOR := Color(0.04, 0.02, 0.05, 0.78)
const DIM_COLOR := Color(0.62, 0.58, 0.66, 1.0)
const SELECTED_SCALE := 1.05
const UNSELECTED_SCALE := 0.95
const SELECT_SECONDS := 0.14
const FADE_SECONDS := 0.3
const LAYER_ABOVE_HUD := 100

var _charms: Array[CharmData] = []
var _slots: Array[Control] = []
var _cards: Array[RewardCard] = []
var _selected := -1
var _decided := false
var _confirming := false
var _transitioning := false
var _was_paused := false
var _root: Control
var _tween: Tween
var _focus: ColorRect
var _focus_material: ShaderMaterial
var _heading: RewardHeading
var _browse_label: RichTextLabel
var _confirmation: HBoxContainer


## Add the node to the tree to open the choice; the game stays paused until Foxy decides.
func _init(charms: Array[CharmData] = []) -> void:
	_charms = charms


func _ready() -> void:
	layer = LAYER_ABOVE_HUD
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_build_ui()
	_select(0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_text()


## Handle right-click before the modal backdrop consumes mouse events in the GUI.
func _input(event: InputEvent) -> void:
	if not _confirming or _decided or _transitioning:
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		_set_confirmation(false)


func _unhandled_input(event: InputEvent) -> void:
	if _decided or _transitioning or event.is_echo():
		return
	if _confirming:
		if event.is_action_pressed(&"ui_cancel"):
			_set_confirmation(false)
		elif _is_confirm_key(event):
			_confirm()
		else:
			return
	elif _is_confirm_key(event):
		_set_confirmation(true)
	else:
		return
	get_viewport().set_input_as_handled()


func _is_confirm_key(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and not key.echo and key.keycode == KEY_SPACE


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UI_THEME
	add_child(_root)
	var veil := ColorRect.new()
	veil.color = VEIL_COLOR
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(veil)
	_heading = HEADING_SCENE.instantiate() as RewardHeading
	_heading.z_index = 3
	_root.add_child(_heading)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = HEADING_ROOM_PIXELS
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", roundi(CARD_GAP_PIXELS))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)
	for index in _charms.size():
		_add_slot(row, index)
	_browse_label = _browse_hint()
	_root.add_child(_browse_label)
	_build_confirmation()
	_refresh_text()


func _add_slot(row: HBoxContainer, index: int) -> void:
	var charm := _charms[index]
	var full_size := Vector2(CARD_WIDTH_PIXELS, SLOT_HEIGHT_PIXELS)
	var slot := Control.new()
	slot.custom_minimum_size = full_size * FIT_SCALE
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.mouse_entered.connect(_on_slot_hovered.bind(index))
	slot.gui_input.connect(_on_slot_input.bind(index))
	row.add_child(slot)
	# The holder keeps the card's own size and scales around its centre when selected.
	var holder := Control.new()
	holder.size = full_size
	holder.position = (slot.custom_minimum_size - full_size) / 2.0
	holder.pivot_offset = full_size / 2.0
	holder.scale = Vector2.ONE * FIT_SCALE
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(holder)
	var card := CARD_SCENE.instantiate() as RewardCard
	card.position = Vector2(0.0, CREST_ROOM_PIXELS)
	card.size = Vector2(CARD_WIDTH_PIXELS, 0.0)
	holder.add_child(card)
	card.set_prompt_visible(false)
	var icon := TextureRect.new()
	icon.texture = charm.sprite
	# Expand mode first: otherwise the texture's own size clamps the size set below.
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2.ONE * ICON_SIZE_PIXELS
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = (card.position + card.get_crest_rect().get_center() - icon.size / 2.0)
	holder.add_child(icon)
	_slots.append(holder)
	_cards.append(card)


func _browse_hint() -> RichTextLabel:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = false
	label.add_theme_font_size_override(&"normal_font_size", BROWSE_HINT_FONT_SIZE)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -BROWSE_HINT_BOTTOM_PIXELS - HINT_HEIGHT_PIXELS
	label.offset_bottom = -BROWSE_HINT_BOTTOM_PIXELS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_confirmation() -> void:
	_focus = ColorRect.new()
	_focus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_focus.z_index = 1
	_focus_material = ShaderMaterial.new()
	_focus_material.shader = FOCUS_SHADER
	_focus_material.set_shader_parameter(&"strength", 0.0)
	_focus.material = _focus_material
	_root.add_child(_focus)
	_focus.hide()
	_confirmation = HBoxContainer.new()
	_confirmation.z_index = 3
	_confirmation.add_theme_constant_override("separation", CONFIRM_BUTTON_GAP_PIXELS)
	_root.add_child(_confirmation)
	_confirmation.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	var width := CONFIRM_BUTTON_SIZE_PIXELS.x * 2.0 + CONFIRM_BUTTON_GAP_PIXELS
	_confirmation.offset_left = -width / 2.0
	_confirmation.offset_right = width / 2.0
	_confirmation.offset_top = -BROWSE_HINT_BOTTOM_PIXELS - CONFIRM_BUTTON_SIZE_PIXELS.y
	_confirmation.offset_bottom = -BROWSE_HINT_BOTTOM_PIXELS
	for confirm in [true, false]:
		var button := Button.new()
		button.custom_minimum_size = CONFIRM_BUTTON_SIZE_PIXELS
		button.focus_mode = Control.FOCUS_NONE
		_confirmation.add_child(button)
		var caption := RichTextLabel.new()
		caption.bbcode_enabled = true
		caption.scroll_active = false
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caption.add_theme_font_size_override("normal_font_size", BROWSE_HINT_FONT_SIZE)
		button.add_child(caption)
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caption.offset_top = 8.0
		if confirm:
			button.pressed.connect(_confirm)
		else:
			button.pressed.connect(_set_confirmation.bind(false))
	_confirmation.hide()


func _refresh_text() -> void:
	_heading.setup(
		TEXT.text(CONFIRM_EYEBROW if _confirming else HEADING_EYEBROW),
		TEXT.text(CONFIRM_TITLE if _confirming else HEADING_TEXT)
	)
	_browse_label.text = (
		"[center]%s[/center]" % TEXT_FORMAT.format(TEXT.text(TOUCH_UI.key(BROWSE_HINT)))
	)
	for index in _cards.size():
		var charm := _charms[index]
		var tags := PackedStringArray(
			[
				TEXT.text("Passive"),
				TEXT.text(PLAYSTYLE_BY_CHARM.get(charm.charm_id, "Charm")),
			]
		)
		_cards[index].setup(
			TEXT.text(charm.display_name),
			TEXT.text(charm.description),
			TEXT.text(FEEDBACK_HINT_BY_CHARM.get(charm.charm_id, "")),
			tags,
			[] as Array[Dictionary],
			TEXT.text(SUMMARY_BY_CHARM.get(charm.charm_id, ""))
		)
	for index in _confirmation.get_child_count():
		var caption := _confirmation.get_child(index).get_child(0) as RichTextLabel
		var key := CONFIRM_HINT if index == 0 else BACK_HINT
		caption.text = "[center]%s[/center]" % TEXT_FORMAT.format(TEXT.text(TOUCH_UI.key(key)))


func _set_confirmation(shown: bool) -> void:
	if _decided or _transitioning or _selected < 0:
		return
	_confirming = shown
	_transitioning = true
	if _tween != null:
		_tween.kill()
	_focus.show()
	_browse_label.visible = not shown
	_confirmation.visible = shown
	_slots[_selected].z_index = 2
	_refresh_text()
	var fade := create_tween().set_parallel(true)
	fade.tween_method(
		_set_focus_strength,
		float(_focus_material.get_shader_parameter(&"strength")),
		float(shown),
		FADE_SECONDS
	)
	for index in _slots.size():
		var color := Color.WHITE if index == _selected else DIM_COLOR
		fade.tween_property(_slots[index], "modulate", color, FADE_SECONDS)
		var scale_factor := SELECTED_SCALE if index == _selected else UNSELECTED_SCALE
		fade.tween_property(
			_slots[index], "scale", Vector2.ONE * FIT_SCALE * scale_factor, FADE_SECONDS
		)
	await fade.finished
	_transitioning = false
	if not shown:
		_focus.hide()
		_slots[_selected].z_index = 0


func _set_focus_strength(value: float) -> void:
	_focus_material.set_shader_parameter(&"strength", value)


func _select(index: int) -> void:
	if index == _selected or index < 0 or index >= _slots.size():
		return
	_selected = index
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for slot_index in _slots.size():
		var chosen := slot_index == index
		_tween.tween_property(
			_slots[slot_index],
			"scale",
			Vector2.ONE * FIT_SCALE * (SELECTED_SCALE if chosen else UNSELECTED_SCALE),
			SELECT_SECONDS
		)
		_tween.tween_property(
			_slots[slot_index], "modulate", Color.WHITE if chosen else DIM_COLOR, SELECT_SECONDS
		)


func _on_slot_hovered(index: int) -> void:
	if not _decided and not _confirming and not _transitioning:
		_select(index)


func _on_slot_input(event: InputEvent, index: int) -> void:
	var button := event as InputEventMouseButton
	if _decided or _confirming or _transitioning:
		return
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_select(index)
	_slots[index].get_parent().accept_event()
	_set_confirmation(true)


func _confirm() -> void:
	if _decided or not _confirming or _transitioning or _selected < 0:
		return
	_decided = true
	var charm := _charms[_selected]
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, FADE_SECONDS)
	await fade.finished
	get_tree().paused = _was_paused
	charm_chosen.emit(charm)
	queue_free()
