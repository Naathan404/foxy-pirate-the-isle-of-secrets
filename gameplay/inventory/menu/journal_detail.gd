class_name JournalDetailPanel
extends Control
## Right-hand page of the Journal: presents one MonsterNote and asks to turn to its
## neighbours. It only reads the note; the Journal tab owns selection and unlock state.

## `offset` is -1 for the previous entry and 1 for the next one.
signal step_requested(offset: int)

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const LOCKED_NAME := "???"
const EMPTY_NAME := "Journal"
const CREATURE_TINT := Color(0.77, 0.61, 0.53)
const ELITE_TINT := Color(0.96, 0.76, 0.36)
const BOSS_TINT := Color(0.93, 0.36, 0.38)
const PERCENT := 100.0
const CERTAIN := 1.0
## Scroll distance under which the page counts as read to the end.
const SCROLL_END_SLACK_PIXELS := 2.0

@export_range(12, 40, 1) var section_heading_size: int = 28
@export_range(12, 30, 1) var section_body_size: int = 21
@export_range(16.0, 64.0, 1.0, "suffix:px") var loot_icon_pixels: float = 34.0
@export_range(0.05, 0.6, 0.01, "suffix:s") var page_fade_seconds: float = 0.22
@export_range(1.0, 1.3, 0.01) var pager_lift: float = 1.12

var _page_tween: Tween

@onready var _portrait: TextureRect = %Portrait
@onready var _elite_badge: TextureRect = %EliteBadge
@onready var _entry_name: Label = %EntryName
@onready var _entry_kind: Label = %EntryKind
@onready var _stats: Control = %Stats
@onready var _health: Label = %HealthValue
@onready var _attack: Label = %AttackValue
@onready var _scroll: ScrollContainer = %DetailsScroll
@onready var _sections: VBoxContainer = %Sections
@onready var _scroll_fade: Control = %ScrollFade
@onready var _notice: Label = %Notice
@onready var _pager: Control = %Pager
@onready var _previous_button: Button = %PreviousButton
@onready var _next_button: Button = %NextButton
@onready var _position_label: Label = %PositionLabel


func _ready() -> void:
	_previous_button.pressed.connect(step_requested.emit.bind(-1))
	_next_button.pressed.connect(step_requested.emit.bind(1))
	for button: Button in [_previous_button, _next_button]:
		InventoryHoverFeedback.attach(button, null, pager_lift)
	var bar := _scroll.get_v_scroll_bar()
	bar.value_changed.connect(_on_scroll_changed)
	bar.changed.connect(_update_scroll_fade)


## Shown while the filter has no entry to select.
func show_empty() -> void:
	_reset(TEXT.text(EMPTY_NAME))
	_entry_kind.text = ""
	_pager.hide()
	_show_notice(TEXT.text("GAME_TEXT_0263"))


## A locked page never reveals its name, portrait, numbers or text.
func show_locked(note: MonsterNote, number: int, total: int) -> void:
	var boss := note.layout == MonsterNote.Layout.BOSS
	_reset(LOCKED_NAME)
	match note.layout:
		MonsterNote.Layout.COMPANION:
			_set_kind(TEXT.text("JOURNAL_KIND_COMPANION"), CREATURE_TINT)
			_show_notice(TEXT.text("JOURNAL_LOCKED_COMPANION"))
		MonsterNote.Layout.CHARM:
			_set_kind(TEXT.text("JOURNAL_KIND_CHARM"), CREATURE_TINT)
			_show_notice(TEXT.text("JOURNAL_LOCKED_CHARM"))
		_:
			_set_kind(
				TEXT.text("GAME_TEXT_0867") if boss else TEXT.text("GAME_TEXT_0869"), CREATURE_TINT
			)
			_show_notice(TEXT.text("GAME_TEXT_0361") if boss else TEXT.text("GAME_TEXT_0305"))
	_show_position(number, total)


func show_note(
	note: MonsterNote,
	portrait: Texture2D,
	portrait_filter: CanvasItem.TextureFilter,
	number: int,
	total: int
) -> void:
	var boss := note.layout == MonsterNote.Layout.BOSS
	var elite := note.is_elite and not boss
	_reset(TEXT.text(note.display_name))
	_portrait.texture = portrait
	_portrait.texture_filter = portrait_filter
	_elite_badge.visible = elite
	if boss:
		_set_kind(TEXT.text("GAME_TEXT_0168"), BOSS_TINT)
	elif note.layout == MonsterNote.Layout.COMPANION:
		_set_kind(TEXT.text("JOURNAL_KIND_COMPANION"), CREATURE_TINT)
	elif note.layout == MonsterNote.Layout.CHARM:
		_set_kind(TEXT.text("JOURNAL_KIND_CHARM"), CREATURE_TINT)
	elif elite:
		_set_kind(TEXT.text("GAME_TEXT_0326"), ELITE_TINT)
	else:
		_set_kind(TEXT.text("GAME_TEXT_0260"), CREATURE_TINT)
	if note.enemy_data != null:
		_show_stats(
			InventoryMenuFormat.number(note.enemy_data.max_hp),
			InventoryMenuFormat.number(note.enemy_data.attack_damage)
		)
	if note.layout == MonsterNote.Layout.COMPANION:
		_add_body(_sections, TEXT.text(note.description))
		_add_section(TEXT.text("GAME_TEXT_0810"), TEXT.text(note.story))
	elif note.layout == MonsterNote.Layout.CHARM:
		_add_charm_page(note)
	elif boss:
		_add_section(TEXT.text("GAME_TEXT_0803"), TEXT.text(note.description))
		_add_section(TEXT.text("GAME_TEXT_0810"), TEXT.text(note.story))
		_add_section(TEXT.text("GAME_TEXT_0151"), TEXT.text(note.behavior))
		_add_tip(TEXT.text("GAME_TEXT_0606"), TEXT.text(note.strategy))
	else:
		# The description opens the page on its own; a heading above it only costs height.
		_add_body(_sections, TEXT.text(note.description))
		_add_section(TEXT.text("GAME_TEXT_0810"), TEXT.text(note.story))
		_add_section(TEXT.text("GAME_TEXT_0152"), TEXT.text(note.behavior))
		_add_tip(TEXT.text("GAME_TEXT_0357"), TEXT.text(note.strategy))
	if note.enemy_data != null:
		_add_spoils(note.enemy_data)
	if _sections.get_child_count() == 0:
		_show_notice(TEXT.text("GAME_TEXT_0817"))
	_show_position(number, total)


## Imprint, then the memory under its own title, then what Foxy makes of it.
func _add_charm_page(note: MonsterNote) -> void:
	_add_section(TEXT.text("JOURNAL_CHARM_IMPRINT"), _written(note.imprint))
	var memory_heading := TEXT.text("JOURNAL_CHARM_MEMORY")
	var memory_title := _written(note.memory_title)
	if not memory_title.is_empty():
		memory_heading += ": " + memory_title
	_add_section(memory_heading, _written(note.story))
	_add_section(TEXT.text("JOURNAL_CHARM_FOXY_NOTE"), _written(note.foxy_note))


## Text still waiting to be written comes back from the translation as empty or as its key.
func _written(key: String) -> String:
	var value := TEXT.text(key)
	return "" if value == key else value


## Entrance of the portrait and text after the selected entry changes.
func play_turn() -> void:
	InventoryMenuFx.pop(_portrait, InventoryMenuFx.ICON_POP_FROM_SCALE)
	if _page_tween != null and _page_tween.is_valid():
		_page_tween.kill()
	_sections.modulate.a = 0.0
	_page_tween = create_tween().set_ignore_time_scale(true)
	_page_tween.tween_property(_sections, "modulate:a", 1.0, page_fade_seconds)


func _reset(title: String) -> void:
	for child in _sections.get_children():
		_sections.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	_portrait.texture = null
	_elite_badge.hide()
	_entry_name.text = title
	_entry_name.tooltip_text = title
	_stats.hide()
	_notice.hide()
	_update_scroll_fade.call_deferred()


func _set_kind(text: String, tint: Color) -> void:
	_entry_kind.text = text
	_entry_kind.add_theme_color_override("font_color", tint)


func _show_stats(health: String, attack: String) -> void:
	_health.text = health
	_attack.text = attack
	_stats.show()


func _show_notice(text: String) -> void:
	_notice.text = text
	_notice.show()


func _show_position(number: int, total: int) -> void:
	_position_label.text = TEXT.text("GAME_TEXT_0335") % [number, total]
	_previous_button.disabled = total < 2
	_next_button.disabled = total < 2
	_pager.show()


func _add_section(title: String, body: String) -> void:
	if body.strip_edges().is_empty():
		return
	_add_heading(_sections, title)
	_add_body(_sections, body)


## The advice the player can act on sits in its own card so it can be found at a glance.
func _add_tip(title: String, body: String) -> void:
	if body.strip_edges().is_empty():
		return
	var card := PanelContainer.new()
	card.theme_type_variation = &"JournalTip"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_theme_constant_override("separation", 0)
	card.add_child(content)
	_add_heading(content, title)
	_add_body(content, body)
	_sections.add_child(card)


## What a defeat can leave behind, read from the same data the enemy drops from. Charm and
## multiplier bonuses are not included.
func _add_spoils(data: EnemyData) -> void:
	var drops_item := data.drop_item != null and data.drop_chance > 0.0
	var drops_gold := data.max_gold_amount > 0 and data.gold_drop_chance > 0.0
	if not drops_item and not drops_gold:
		return
	_add_heading(_sections, TEXT.text("GAME_TEXT_0765"))
	if drops_item:
		_add_loot(
			data.drop_item.icon,
			"%s ×%d" % [TEXT.text(data.drop_item.display_name), data.drop_quantity],
			data.drop_chance
		)
	if drops_gold:
		var amount := str(data.min_gold_amount)
		if data.max_gold_amount > data.min_gold_amount:
			amount = "%d–%d" % [data.min_gold_amount, data.max_gold_amount]
		_add_loot(null, TEXT.text("GAME_TEXT_0030") % amount, data.gold_drop_chance)


func _add_loot(icon: Texture2D, text: String, chance: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2.ONE * loot_icon_pixels
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.texture = icon if icon != null else UI_ICONS.SHOP_BUY
	row.add_child(picture)
	var label := _add_body(row, text)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var odds := Label.new()
	odds.theme_type_variation = &"MutedLabel"
	odds.text = (
		TEXT.text("GAME_TEXT_0121") if chance >= CERTAIN else "%d%%" % roundi(chance * PERCENT)
	)
	row.add_child(odds)
	_sections.add_child(row)


func _add_heading(parent: Control, text: String) -> void:
	var heading := Label.new()
	heading.text = text
	heading.theme_type_variation = &"HeadingLabel"
	heading.add_theme_font_size_override("font_size", section_heading_size)
	parent.add_child(heading)


## Returns null and adds nothing when there is no text.
func _add_body(parent: Control, text: String) -> Label:
	if text.strip_edges().is_empty():
		return null
	var label := Label.new()
	label.text = text.strip_edges()
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_font_size_override("font_size", section_body_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _on_scroll_changed(_value: float) -> void:
	_update_scroll_fade()


## The fade tells the player the page goes on below, instead of a line sliced in half.
func _update_scroll_fade() -> void:
	var bar := _scroll.get_v_scroll_bar()
	_scroll_fade.visible = bar.max_value - bar.page - bar.value > SCROLL_END_SLACK_PIXELS
