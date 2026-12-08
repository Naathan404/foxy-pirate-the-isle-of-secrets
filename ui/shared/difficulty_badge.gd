class_name DifficultyBadge
extends Control
## Read-only corner icon; the localized mode name is available on hover.

const EMBLEM := preload("res://ui/shared/difficulty_emblem.gd")

@export var icon_size_pixels := 36.0

var _id: StringName = DifficultyCatalog.DEFAULT_ID
var _emblem: TextureRect


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * icon_size_pixels
	mouse_filter = Control.MOUSE_FILTER_PASS
	_emblem = EMBLEM.new()
	add_child(_emblem)
	_emblem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func show_difficulty(id: StringName) -> void:
	_id = id
	if is_node_ready():
		_refresh()


func _refresh() -> void:
	_emblem.difficulty_id = _id
	tooltip_text = DifficultyCatalog.describe(_id)
