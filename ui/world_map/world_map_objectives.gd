extends PanelContainer
## The chart's note in its lower left corner: the followed objective, the pearl tally and the
## open rumors, so the map always answers "what was I doing?".

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const ICONS := preload("res://gameplay/quests/story/quest_icons.gd")
const PEARL_QUEST := &"main_pearls"
const PADDING_PIXELS := Vector2(20.0, 12.0)
## Distance from the left and bottom screen edges; clears the legend and the key hints.
const CORNER_PIXELS := Vector2(52.0, 128.0)
const WIDTH_PIXELS := 250.0
const ICON_PIXELS := 28.0
const HEADER_FONT_SIZE := 15
const LINE_FONT_SIZE := 18
const ACTIVE := 1
const OBJECTIVE_HEADER := "CURRENT OBJECTIVE"
const RUMOR_HEADER := "RUMORS"
const PEARL_FORMAT := "Tide Pearls  %d/%d"

var _column: VBoxContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI_STYLES.MENU_THEME
	var paper := UI_STYLES.DIALOGUE_PAPER.duplicate() as StyleBox
	paper.content_margin_left = PADDING_PIXELS.x
	paper.content_margin_right = PADDING_PIXELS.x
	paper.content_margin_top = PADDING_PIXELS.y
	paper.content_margin_bottom = PADDING_PIXELS.y
	add_theme_stylebox_override("panel", paper)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 3)
	add_child(_column)


func _ready() -> void:
	# The note grows upwards from its corner, so it re-seats itself whenever it resizes.
	resized.connect(_seat)
	(get_parent() as Control).resized.connect(_seat)


## Rewrites the note from the tracker; hidden while there is nothing to say.
func refresh() -> void:
	for child: Node in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var quests: Node = get_node("/root/GameManager").story_quests
	quests.refresh()
	var tracked: StoryQuest = quests.get_tracked()
	if tracked != null:
		_header(TEXT.text(OBJECTIVE_HEADER))
		_line(ICONS.of_quest(tracked, false), TEXT.text(tracked.title))
	var pearls: StoryQuest = quests.CATALOG.find(PEARL_QUEST)
	if quests.get_status(pearls) == ACTIVE:
		var tally: Vector2i = quests.get_count(pearls)
		_line(null, TEXT.text(PEARL_FORMAT) % [tally.x, tally.y])
	var rumors: Array[StoryQuest] = quests.get_quests(StoryQuest.Category.RUMOR, ACTIVE)
	if not rumors.is_empty():
		_header(TEXT.text(RUMOR_HEADER))
		for rumor: StoryQuest in rumors:
			_line(ICONS.RUMOR, TEXT.text(rumor.title))
	visible = _column.get_child_count() > 0
	reset_size()
	_seat.call_deferred()


func _seat() -> void:
	var area := get_parent() as Control
	if area != null:
		position = Vector2(CORNER_PIXELS.x, area.size.y - CORNER_PIXELS.y - size.y)


func _header(text: String) -> void:
	var label := _label(_column, &"MutedLabel", HEADER_FONT_SIZE)
	label.text = text


func _line(icon: Texture2D, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(row)
	if icon != null:
		row.add_child(ICONS.picture(icon, ICON_PIXELS))
	var label := _label(row, &"BodyLabel", LINE_FONT_SIZE)
	# One line each: a wrapping label has no height until it has a width, which would stretch
	# the note. Quest titles are short enough.
	label.text = text
	label.custom_minimum_size.x = WIDTH_PIXELS - (ICON_PIXELS if icon != null else 0.0)


func _label(parent: Control, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
