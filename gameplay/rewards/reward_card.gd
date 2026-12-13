class_name RewardCard
extends PanelContainer
## Card shared by the Charm and Blueprint reveals, drawn with the Inventory's own art: torn
## plum paper under the compass crest, brush ribbons for the tags, icon stat rows and the cream
## anchor button for the confirm key. Owners position it and drive its modulate.

const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
## Ribbons in the order the tags use them: the red type banner, then the plum one.
const RIBBONS: Array[Texture2D] = [
	UI_ICONS.CHARM_TYPE_RIBBON,
	UI_ICONS.CHARM_RARITY_RIBBON,
]
const CREST_SIZE_PIXELS := Vector2(210.0, 135.0)
## How far the foot of the crest tucks under the top edge of the paper.
const CREST_OVERLAP_PIXELS := 16.0
const RIBBON_SIDE_MARGIN_PIXELS := 22.0
const RIBBON_PADDING_PIXELS := Vector2(20.0, 4.0)
const STAT_ICON_PIXELS := 22.0
const BODY_MAX_LINES := 9
const PROMPT_MIN_ALPHA := 0.65
const PROMPT_PULSE_SPEED := 3.0

@onready var title_label: Label = %Title
@onready var body_label: Label = %Body
@onready var hint_label: Label = %Hint
@onready var _summary_label: Label = %Summary
@onready var _tags: HBoxContainer = %Tags
@onready var _stats: GridContainer = %Stats
@onready var _prompt_row: HBoxContainer = %PromptRow
@onready var _key_label: Label = %KeyLabel
@onready var _prompt_label: Label = %PromptLabel


func _ready() -> void:
	body_label.max_lines_visible = BODY_MAX_LINES
	resized.connect(queue_redraw)


## The crest rises above the card, where a container child could not sit.
func _draw() -> void:
	draw_texture_rect(UI_ICONS.REWARD_CREST, get_crest_rect(), false)


## Local bounds let reward presentations align their animated icon with the crest.
func get_crest_rect() -> Rect2:
	var corner := Vector2(
		(size.x - CREST_SIZE_PIXELS.x) * 0.5, CREST_OVERLAP_PIXELS - CREST_SIZE_PIXELS.y
	)
	return Rect2(corner, CREST_SIZE_PIXELS)


## Fills the card. Each stat is a dictionary with `icon`, `label` and `value`. An empty body,
## hint, summary, tag list or stat list is hidden instead of leaving a gap.
func setup(
	title: String,
	body: String,
	hint: String,
	tags: PackedStringArray,
	stats: Array[Dictionary],
	summary: String = "",
) -> void:
	title_label.text = title
	_summary_label.text = summary
	_summary_label.visible = not summary.is_empty()
	body_label.text = body
	body_label.visible = not body.is_empty()
	hint_label.text = hint
	hint_label.visible = not hint.is_empty()
	_set_tags(tags)
	_set_stats(stats)


func set_prompt(key_text: String, verb: String) -> void:
	_key_label.text = key_text
	_prompt_label.text = verb


## Lets a row of cards show the confirm key only on the one the player is pointing at.
func set_prompt_visible(shown: bool) -> void:
	_prompt_row.visible = shown


## Gentle pulse that keeps the waiting state alive without moving the layout.
func pulse_prompt(clock_seconds: float) -> void:
	_prompt_row.modulate.a = lerpf(
		PROMPT_MIN_ALPHA, 1.0, (sin(clock_seconds * PROMPT_PULSE_SPEED) + 1.0) / 2.0
	)


func _set_tags(tags: PackedStringArray) -> void:
	_clear(_tags)
	_tags.visible = not tags.is_empty()
	for index in tags.size():
		var ribbon := StyleBoxTexture.new()
		ribbon.texture = RIBBONS[index % RIBBONS.size()]
		ribbon.texture_margin_left = RIBBON_SIDE_MARGIN_PIXELS
		ribbon.texture_margin_right = RIBBON_SIDE_MARGIN_PIXELS
		ribbon.content_margin_left = RIBBON_PADDING_PIXELS.x
		ribbon.content_margin_right = RIBBON_PADDING_PIXELS.x
		ribbon.content_margin_top = RIBBON_PADDING_PIXELS.y
		ribbon.content_margin_bottom = RIBBON_PADDING_PIXELS.y
		var tag := PanelContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_stylebox_override(&"panel", ribbon)
		tag.add_child(_label(tags[index], &"BannerLabel", 18))
		_tags.add_child(tag)


func _set_stats(stats: Array[Dictionary]) -> void:
	_clear(_stats)
	_stats.visible = not stats.is_empty()
	for stat in stats:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override(&"separation", 7)
		var icon := TextureRect.new()
		icon.texture = stat["icon"]
		icon.custom_minimum_size = Vector2.ONE * STAT_ICON_PIXELS
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var caption := _label(stat["label"], &"MutedLabel", 16)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		row.add_child(_label(stat["value"], &"BodyLabel", 17))
		_stats.add_child(row)


func _label(text: String, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.add_theme_font_size_override(&"font_size", font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
