class_name InventoryDiscardDialog
extends Control
## Asks how many of a stack to throw away. The owner removes them; this never edits the bag.

signal confirmed(quantity: int)
signal cancelled

const TEXT := preload("res://ui/localization/game_text.gd")
const CANCEL_ACTION := &"ui_cancel"

var _item: BaseItem
var _quantity: int = 1
var _max_quantity: int = 1

@onready var _icon: TextureRect = %Icon
@onready var _question: Label = %Question
@onready var _quantity_row: Control = %QuantityRow
@onready var _less_button: Button = %LessButton
@onready var _more_button: Button = %MoreButton
@onready var _quantity_label: Label = %Quantity
@onready var _confirm_button: Button = %ConfirmButton
@onready var _keep_button: Button = %KeepButton


func _ready() -> void:
	var audio := get_node("/root/AudioManager")
	_less_button.pressed.connect(audio.play_bag_selection)
	_less_button.pressed.connect(_step.bind(-1))
	_more_button.pressed.connect(audio.play_bag_selection)
	_more_button.pressed.connect(_step.bind(1))
	_confirm_button.pressed.connect(audio.play_bag_selection)
	_confirm_button.pressed.connect(_confirm)
	_keep_button.pressed.connect(audio.play_bag_selection)
	_keep_button.pressed.connect(_cancel)
	for button: Button in [_less_button, _more_button, _confirm_button, _keep_button]:
		InventoryHoverFeedback.attach(button)
	hide()


## Runs before the menu's own cancel, so Esc only closes this question.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(CANCEL_ACTION):
		get_viewport().set_input_as_handled()
		_cancel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_refresh()


func open(item: BaseItem, quantity: int) -> void:
	_item = item
	_max_quantity = maxi(1, quantity)
	_quantity = _max_quantity
	_icon.texture = item.icon
	_refresh()
	show()
	# Keeping the items is the safe default for a stray confirm press.
	_keep_button.grab_focus.call_deferred()


func dismiss() -> void:
	hide()


func _step(amount: int) -> void:
	_quantity = clampi(_quantity + amount, 1, _max_quantity)
	_refresh()


func _refresh() -> void:
	_question.text = TEXT.text("DISCARD_QUESTION") % [_quantity, TEXT.text(_item.display_name)]
	_quantity_row.visible = _max_quantity > 1
	_quantity_label.text = "%d/%d" % [_quantity, _max_quantity]
	_less_button.disabled = _quantity <= 1
	_more_button.disabled = _quantity >= _max_quantity


func _confirm() -> void:
	hide()
	confirmed.emit(_quantity)


func _cancel() -> void:
	hide()
	cancelled.emit()
