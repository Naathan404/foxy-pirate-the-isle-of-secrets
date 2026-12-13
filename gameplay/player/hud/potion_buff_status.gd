class_name PotionBuffStatus
extends HBoxContainer
## Inventory-only effects stay visible while their game-time counters run.

const ICON_PIXELS := Vector2(40, 40)
const ORIGIN_PIXELS := Vector2(20, 210)
const TEXT := preload("res://ui/localization/game_text.gd")

var buffs: PotionBuffs
var _cells: Dictionary[Potion.Kind, VBoxContainer] = {}


func _ready() -> void:
	position = ORIGIN_PIXELS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind: Potion.Kind in PotionBuffs.KINDS:
		var cell := VBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = ICON_PIXELS
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell.add_child(icon)
		var timer := Label.new()
		timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		timer.add_theme_font_size_override("font_size", 18)
		timer.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.08))
		timer.add_theme_constant_override("outline_size", 3)
		cell.add_child(timer)
		add_child(cell)
		_cells[kind] = cell


func _process(_delta: float) -> void:
	if buffs == null:
		hide()
		return
	var any_active := false
	for kind: Potion.Kind in _cells:
		var cell := _cells[kind]
		var potion := buffs.active_potion(kind)
		cell.visible = potion != null
		if potion == null:
			continue
		any_active = true
		(cell.get_child(0) as TextureRect).texture = potion.icon
		(cell.get_child(1) as Label).text = TEXT.text("BUFF_SECONDS") % ceili(buffs.remaining(kind))
		cell.tooltip_text = PotionText.description(potion)
	visible = any_active
