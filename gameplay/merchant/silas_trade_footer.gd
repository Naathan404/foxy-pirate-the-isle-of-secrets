extends PanelContainer
## Finger-sized trade buttons make this footer taller. On touch it grows upwards, so its bottom
## stays clear of Back, and the divider and text above it give up the room.

const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")

var _desktop_top := 0.0
var _desktop_bottoms: Dictionary[Control, float] = {}

@onready var _divider: Control = $"../TradeDivider"
@onready var _description: Control = $"../DescriptionScroll"


func _ready() -> void:
	_desktop_top = offset_top
	for control: Control in [_divider, _description]:
		_desktop_bottoms[control] = control.offset_bottom
	item_rect_changed.connect(_fit)
	get_node("/root/GameSettings").bindings_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	grow_vertical = GROW_DIRECTION_BEGIN if TOUCH_UI.enabled() else GROW_DIRECTION_END
	_fit.call_deferred()


func _fit() -> void:
	var rise := maxf(0.0, _desktop_top - position.y)
	var divider_height := _divider.size.y
	for control: Control in _desktop_bottoms:
		control.offset_bottom = _desktop_bottoms[control] - rise
	_divider.offset_top = _divider.offset_bottom - divider_height
