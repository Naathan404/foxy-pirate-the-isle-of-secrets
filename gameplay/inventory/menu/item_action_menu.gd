class_name InventoryItemActionMenu
extends Control
## Right-click choices for one bag stack. The owner applies them; this never edits the bag.

signal favorite_chosen
signal discard_chosen
signal cancelled

const TEXT := preload("res://ui/localization/game_text.gd")
const CANCEL_ACTION := &"ui_cancel"

@onready var _panel: PanelContainer = %Panel
@onready var _favorite_button: Button = %FavoriteButton
@onready var _discard_button: Button = %DiscardButton


func _ready() -> void:
	var audio := get_node("/root/AudioManager")
	_favorite_button.pressed.connect(audio.play_bag_selection)
	_favorite_button.pressed.connect(_choose.bind(favorite_chosen))
	_discard_button.pressed.connect(audio.play_bag_selection)
	_discard_button.pressed.connect(_choose.bind(discard_chosen))
	for button: Button in [_favorite_button, _discard_button]:
		InventoryHoverFeedback.attach(button)
	hide()


## Runs before the inventory's own cancel, so Esc only closes these choices.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(CANCEL_ACTION):
		get_viewport().set_input_as_handled()
		_choose(cancelled)


## A click anywhere outside the panel closes it.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		_choose(cancelled)


## Quest items only offer the favorite mark; a favorite has to be removed before discarding.
func open(at_global: Vector2, favorite: bool, discardable: bool) -> void:
	_favorite_button.text = TEXT.text("ITEM_MENU_UNFAVORITE" if favorite else "ITEM_MENU_FAVORITE")
	_discard_button.visible = discardable
	_discard_button.disabled = favorite
	_discard_button.tooltip_text = TEXT.text("DISCARD_LOCKED") if favorite else ""
	show()
	_panel.reset_size()
	var local := get_global_transform().affine_inverse() * at_global
	var limit := (size - _panel.get_combined_minimum_size()).max(Vector2.ZERO)
	_panel.position = local.clamp(Vector2.ZERO, limit)
	_favorite_button.grab_focus.call_deferred()


func dismiss() -> void:
	hide()


func _choose(choice: Signal) -> void:
	hide()
	choice.emit()
