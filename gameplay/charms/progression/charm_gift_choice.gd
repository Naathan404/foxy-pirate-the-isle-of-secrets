extends CanvasLayer
## Three Charm cards on the Inventory's reward paper; Foxy keeps exactly one. Runs while the
## tree is paused and hands the pick back through `charm_chosen` once the screen has closed.

signal charm_chosen(charm: CharmData)

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_THEME := preload("res://gameplay/inventory/menu/inventory_menu_theme.tres")
const CARD_SCENE := preload("res://gameplay/rewards/reward_card.tscn")
const HEADING_SCENE := preload("res://gameplay/rewards/reward_heading.tscn")
const HEADING_EYEBROW := "On the house"
const HEADING_TEXT := "Choose a Charm"
const CONFIRM_KEY_PREFIX := "SPACE"
const CONFIRM_PROMPT := "to take it"
const BROWSE_HINT := "A / D or click to browse"
const TAGS := ["Passive", "Charm"]
## What the player will see on the HUD when the Charm answers, so the card sells the feedback.
const FEEDBACK_HINT_BY_CHARM := {
	&"skull_cracker": "Flashes STUN on the 4th hit against one enemy.",
	&"momentum_strike": "Flashes MOMENTUM when your next hit is empowered.",
	&"shadow_renment": "A shadow bursts where your dash began.",
}
const CARD_WIDTH_PIXELS := 410.0
const CARD_GAP_PIXELS := 40.0
## The card is drawn at its single-reward size, so three of them shrink to fit the screen.
const FIT_SCALE := 0.8
## Space above the card for the crest that rises over its top edge.
const CREST_ROOM_PIXELS := 130.0
const SLOT_HEIGHT_PIXELS := 600.0
const ICON_SIZE_PIXELS := 92.0
const HEADING_ROOM_PIXELS := 90.0
const BROWSE_HINT_FONT_SIZE := 20
const BROWSE_HINT_BOTTOM_PIXELS := 40.0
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
var _was_paused := false
var _root: Control
var _tween: Tween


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


func _process(_delta: float) -> void:
	if _selected >= 0:
		_cards[_selected].pulse_prompt(Time.get_ticks_msec() / 1000.0)


func _unhandled_input(event: InputEvent) -> void:
	if _decided:
		return
	if event.is_action_pressed(&"ui_left"):
		_select(maxi(_selected - 1, 0))
	elif event.is_action_pressed(&"ui_right"):
		_select(mini(_selected + 1, _charms.size() - 1))
	elif event.is_action_pressed(&"ui_accept") or _is_confirm_key(event):
		_confirm()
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
	var heading := HEADING_SCENE.instantiate() as RewardHeading
	_root.add_child(heading)
	heading.setup(TEXT.text(HEADING_EYEBROW), TEXT.text(HEADING_TEXT))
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
	_root.add_child(_browse_hint())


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
	card.setup(
		TEXT.text(charm.display_name),
		TEXT.text(charm.description),
		FEEDBACK_HINT_BY_CHARM.get(charm.charm_id, ""),
		PackedStringArray(TAGS),
		[] as Array[Dictionary]
	)
	card.set_prompt(CONFIRM_KEY_PREFIX, TEXT.text(CONFIRM_PROMPT))
	var icon := TextureRect.new()
	icon.texture = charm.sprite
	icon.size = Vector2.ONE * ICON_SIZE_PIXELS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = (card.position + card.get_crest_rect().get_center() - icon.size / 2.0)
	holder.add_child(icon)
	_slots.append(holder)
	_cards.append(card)


func _browse_hint() -> Label:
	var label := Label.new()
	label.text = TEXT.text(BROWSE_HINT)
	label.theme_type_variation = &"MutedLabel"
	label.add_theme_font_size_override(&"font_size", BROWSE_HINT_FONT_SIZE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -BROWSE_HINT_BOTTOM_PIXELS - BROWSE_HINT_FONT_SIZE
	label.offset_bottom = -BROWSE_HINT_BOTTOM_PIXELS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _select(index: int) -> void:
	if index == _selected or index < 0 or index >= _slots.size():
		return
	_selected = index
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	for slot_index in _slots.size():
		var chosen := slot_index == index
		_cards[slot_index].set_prompt_visible(chosen)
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
	if not _decided:
		_select(index)


func _on_slot_input(event: InputEvent, index: int) -> void:
	var button := event as InputEventMouseButton
	if _decided or button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_select(index)
	_confirm()


func _confirm() -> void:
	if _decided or _selected < 0:
		return
	_decided = true
	var charm := _charms[_selected]
	var fade := create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, FADE_SECONDS)
	await fade.finished
	get_tree().paused = _was_paused
	charm_chosen.emit(charm)
	queue_free()
