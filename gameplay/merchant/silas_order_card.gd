class_name SilasOrderCard
extends Button
## One wanted notice: the material, the premium price and how many Silas still takes.

const TEXT := preload("res://ui/localization/game_text.gd")

@export var price_color: Color = Color(0.96, 0.89, 0.77)
@export var carried_color: Color = Color(0.66, 0.85, 0.58)
@export var muted_color: Color = Color(0.77, 0.61, 0.53)
@export_range(0.0, 1.0, 0.01) var filled_alpha: float = 0.4

var item_id: StringName = &""

@onready var _selection: Control = %Selection
@onready var _body: Control = %Body
@onready var _icon: TextureRect = %Icon
@onready var _price: Label = %Price
@onready var _usual: Label = %Usual
@onready var _left: Label = %Left
@onready var _done: Control = %Done


func _ready() -> void:
	InventoryHoverFeedback.attach(self)


## `carried` decides whether the notice can be filled right now.
func present(order: SilasPurchaseOrders.Order, carried: int, selected: bool) -> void:
	item_id = StringName(order.item.item_id)
	var filled := order.remaining() == 0
	_icon.texture = order.item.icon
	_price.text = str(order.unit_price)
	_price.add_theme_color_override("font_color", price_color)
	_usual.text = TEXT.text("SILAS_ORDER_USUAL") % order.base_price
	_left.text = TEXT.text("SILAS_ORDER_LEFT") % [order.remaining(), order.wanted]
	_left.add_theme_color_override(
		"font_color", carried_color if carried > 0 and not filled else muted_color
	)
	_body.modulate.a = filled_alpha if filled else 1.0
	_done.visible = filled
	_selection.visible = selected
	tooltip_text = (
		TEXT.text("SILAS_ORDER_TOOLTIP") % [TEXT.text(order.item.display_name), carried]
	)
