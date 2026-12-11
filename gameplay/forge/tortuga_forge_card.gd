class_name TortugaForgeCard
extends Control
## Face-up side of one Forge result: weapon, effect name and the stat comparison grouped into
## better, worse and unchanged lines.

const TEXT := preload("res://ui/localization/game_text.gd")
const ROW_SCENE: PackedScene = preload("res://gameplay/forge/tortuga_stat_row.tscn")
const OPTION_NAMES := ["Option I", "Option II"]
const BETTER_HEADING := "▲ BETTER (%d)"
const WORSE_HEADING := "▼ WORSE (%d)"
const SAME_HEADING := "NO CHANGE"
const SECTION_FONT_SIZE := 15

@export var better_color: Color = Color(0.66, 0.85, 0.58)
@export var worse_color: Color = Color(0.95, 0.56, 0.5)
@export var same_color: Color = Color(0.77, 0.61, 0.53)

@onready var choose_button: Button = $Choose
@onready var icon: TextureRect = $Icon
@onready var _name: Label = $Name
@onready var _kind: Label = $Kind
@onready var _scroll: ScrollContainer = $StatsScroll
@onready var _rows: VBoxContainer = $StatsScroll/Margin/Body/Rows
@onready var _description: Label = $StatsScroll/Margin/Body/Description
@onready var _summary: Label = $Summary


func present(index: int, weapon: WeaponInstance, forge: WeaponForge) -> void:
	icon.texture = weapon.definition.icon
	_name.text = TEXT.text(forge.display_name)
	_name.tooltip_text = _name.text
	var option := TEXT.text(OPTION_NAMES[index])
	_kind.text = (
		TEXT.text("GAME_TEXT_0027") % [option, TEXT.text(weapon.forge.display_name)]
		if weapon.forge != null
		else TEXT.text("GAME_TEXT_0026") % option
	)
	var description := TEXT.text(forge.description).strip_edges()
	_description.text = (description if not description.is_empty() else TEXT.text("GAME_TEXT_0536"))
	_fill_rows(TortugaForgeComparison.rows(weapon, forge))


func _fill_rows(values: Array[Dictionary]) -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var better: Array[Dictionary] = []
	var worse: Array[Dictionary] = []
	var same: Array[Dictionary] = []
	for value: Dictionary in values:
		if value.trend > 0:
			better.append(value)
		elif value.trend < 0:
			worse.append(value)
		else:
			same.append(value)
	_add_section(TEXT.text(BETTER_HEADING) % better.size(), better_color, better)
	_add_section(TEXT.text(WORSE_HEADING) % worse.size(), worse_color, worse)
	_add_section(TEXT.text(SAME_HEADING), same_color, same)
	_scroll.scroll_vertical = 0
	_summary.text = (
		TEXT.text("GAME_TEXT_0022") % [better.size(), worse.size()]
		if better.size() + worse.size() > 0
		else TEXT.text("GAME_TEXT_0546")
	)


## One titled block of rows; empty blocks are left out entirely.
func _add_section(heading: String, color: Color, values: Array[Dictionary]) -> void:
	if values.is_empty():
		return
	var title := Label.new()
	title.theme_type_variation = &"BodyLabel"
	title.add_theme_font_size_override("font_size", SECTION_FONT_SIZE)
	title.add_theme_color_override("font_color", color)
	title.text = heading
	_rows.add_child(title)
	for value: Dictionary in values:
		var row := ROW_SCENE.instantiate() as TortugaStatRow
		_rows.add_child(row)
		row.set_comparison(
			TEXT.text(value.title), value.before, value.after, value.change, value.trend
		)
		row.set_icon(TortugaForgeComparison.STAT_ICONS[value.title])
