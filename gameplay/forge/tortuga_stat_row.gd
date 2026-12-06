class_name TortugaStatRow
extends VBoxContainer
## One Forge comparison line in the Inventory weapon-page style: stat icon, name, current value,
## arrow, forged value and a tinted chip with the size of the change, over a ruled line.
## Unchanged stats show only their current value.

const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const CHIP_FILL_ALPHA := 0.2
const UNCHANGED_ICON_ALPHA := 0.6

@export_group("Comparison Colors")
@export var neutral_color: Color = Color(0.77, 0.61, 0.53)
@export var value_color: Color = Color(0.96, 0.89, 0.77)
@export var positive_color: Color = Color(0.66, 0.85, 0.58)
@export var negative_color: Color = Color(0.95, 0.56, 0.5)

@onready var _icon: TextureRect = %Icon
@onready var _line: TextureRect = %Line
@onready var _title_label: Label = %Title
@onready var _before_label: Label = %Before
@onready var _arrow_label: Label = %Arrow
@onready var _after_label: Label = %After
@onready var _change_label: Label = %Change


func _ready() -> void:
	var line := AtlasTexture.new()
	line.atlas = UI_ICONS.WEAPON_STAT_SHEET
	line.region = InventoryWeaponsTab.STAT_LINE_REGION
	_line.texture = line


## Call after `set_comparison`, which decides how strongly the icon shows.
func set_icon(stat: InventoryWeaponsTab.Stat) -> void:
	var art := AtlasTexture.new()
	art.atlas = UI_ICONS.WEAPON_STAT_SHEET
	art.region = InventoryWeaponsTab.STAT_ICON_REGIONS[stat]
	_icon.texture = art


## `trend` is +1 when the new value helps the player, -1 when it hurts and 0 when unchanged.
func set_comparison(
	title: String, before: String, after: String, change: String, trend: int
) -> void:
	_title_label.text = title
	var changed := trend != 0
	_icon.modulate.a = 1.0 if changed else UNCHANGED_ICON_ALPHA
	var color := neutral_color
	if changed:
		color = positive_color if trend > 0 else negative_color
	# An unchanged stat keeps one value in the "new" column, without an arrow.
	_before_label.text = before if changed else ""
	_arrow_label.modulate.a = 1.0 if changed else 0.0
	_after_label.text = after
	_after_label.add_theme_color_override("font_color", color)
	_arrow_label.add_theme_color_override("font_color", color)
	_title_label.add_theme_color_override("font_color", value_color if changed else neutral_color)
	_change_label.text = change
	_change_label.add_theme_color_override("font_color", color)
	var chip := StyleBoxFlat.new()
	chip.bg_color = Color(color, CHIP_FILL_ALPHA if not change.is_empty() else 0.0)
	chip.set_corner_radius_all(5)
	_change_label.add_theme_stylebox_override("normal", chip)
	tooltip_text = "%s: %s -> %s" % [title, before, after] if changed else "%s: %s" % [title, after]
