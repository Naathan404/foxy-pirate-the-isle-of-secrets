class_name JournalDetailPanel
extends Control
## Right-hand page of the Journal: presents one MonsterNote and asks to turn to its
## neighbours or to read it full size. It only reads the note; the Journal tab owns selection,
## unlock and unread state.

## `offset` is -1 for the previous entry and 1 for the next one.
signal step_requested(offset: int)
## The player clicked the magnifier to read the page at full size.
signal reader_requested

const TEXT := preload("res://ui/localization/game_text.gd")
const LOCKED_NAME := "???"
const EMPTY_NAME := "Journal"
## Scroll distance under which the page counts as read to the end.
const SCROLL_END_SLACK_PIXELS := 2.0

@export_range(12, 40, 1) var section_heading_size: int = 28
@export_range(12, 30, 1) var section_body_size: int = 21
@export_range(16.0, 64.0, 1.0, "suffix:px") var loot_icon_pixels: float = 34.0
@export_range(0.05, 0.6, 0.01, "suffix:s") var page_fade_seconds: float = 0.22
@export_range(1.0, 1.3, 0.01) var pager_lift: float = 1.12

var _page_tween: Tween
var _page_text: JournalPageText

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
@onready var _reader_badge: JournalReaderBadge = %ReaderBadge
@onready var _pager: Control = %Pager
@onready var _previous_button: Button = %PreviousButton
@onready var _next_button: Button = %NextButton
@onready var _position_label: Label = %PositionLabel


func _ready() -> void:
	var audio := get_node("/root/AudioManager")
	_page_text = JournalPageText.new(section_heading_size, section_body_size, loot_icon_pixels)
	_previous_button.pressed.connect(audio.play_bag_selection)
	_previous_button.pressed.connect(step_requested.emit.bind(-1))
	_next_button.pressed.connect(audio.play_bag_selection)
	_next_button.pressed.connect(step_requested.emit.bind(1))
	_reader_badge.pressed.connect(audio.play_bag_selection)
	_reader_badge.pressed.connect(reader_requested.emit)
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
			_set_kind(TEXT.text("JOURNAL_KIND_COMPANION"), JournalPageText.CREATURE_TINT)
			_show_notice(TEXT.text("JOURNAL_LOCKED_COMPANION"))
		MonsterNote.Layout.CHARM:
			_set_kind(TEXT.text("JOURNAL_KIND_CHARM"), JournalPageText.CREATURE_TINT)
			_show_notice(TEXT.text("JOURNAL_LOCKED_CHARM"))
		_:
			_set_kind(
				TEXT.text("GAME_TEXT_0867") if boss else TEXT.text("GAME_TEXT_0869"),
				JournalPageText.CREATURE_TINT
			)
			_show_notice(TEXT.text("GAME_TEXT_0361") if boss else TEXT.text("GAME_TEXT_0305"))
	_show_position(number, total)


## `unread` makes the magnifier glow until the page is opened in the full-page reader.
func show_note(
	note: MonsterNote,
	portrait: Texture2D,
	portrait_filter: CanvasItem.TextureFilter,
	number: int,
	total: int,
	unread: bool = false
) -> void:
	var boss := note.layout == MonsterNote.Layout.BOSS
	_reset(TEXT.text(note.display_name))
	_portrait.texture = portrait
	_portrait.texture_filter = portrait_filter
	_elite_badge.visible = note.is_elite and not boss
	_set_kind(JournalPageText.kind_label(note), JournalPageText.kind_tint(note))
	if note.enemy_data != null:
		_show_stats(
			InventoryMenuFormat.number(note.enemy_data.max_hp),
			InventoryMenuFormat.number(note.enemy_data.attack_damage)
		)
	_add_sections(note)
	if _sections.get_child_count() == 0:
		_show_notice(TEXT.text("GAME_TEXT_0817"))
	_reader_badge.show()
	set_unread(unread)
	_show_position(number, total)


func set_unread(unread: bool) -> void:
	_reader_badge.set_glowing(unread)


## Entrance of the portrait and text after the selected entry changes.
func play_turn() -> void:
	InventoryMenuFx.pop(_portrait, InventoryMenuFx.ICON_POP_FROM_SCALE)
	if _page_tween != null and _page_tween.is_valid():
		_page_tween.kill()
	_sections.modulate.a = 0.0
	_page_tween = create_tween().set_ignore_time_scale(true)
	_page_tween.tween_property(_sections, "modulate:a", 1.0, page_fade_seconds)


func _add_sections(note: MonsterNote) -> void:
	match note.layout:
		MonsterNote.Layout.COMPANION:
			_page_text.add_body(_sections, TEXT.text(note.description))
			_page_text.add_section(_sections, TEXT.text("GAME_TEXT_0810"), TEXT.text(note.story))
		MonsterNote.Layout.CHARM:
			_add_charm_page(note)
		MonsterNote.Layout.BOSS:
			_page_text.add_section(
				_sections, TEXT.text("GAME_TEXT_0803"), TEXT.text(note.description)
			)
			_page_text.add_section(_sections, TEXT.text("GAME_TEXT_0810"), TEXT.text(note.story))
			_page_text.add_section(_sections, TEXT.text("GAME_TEXT_0151"), TEXT.text(note.behavior))
			_page_text.add_tip(_sections, TEXT.text("GAME_TEXT_0606"), TEXT.text(note.strategy))
		_:
			# The description opens the page on its own; a heading above it only costs height.
			_page_text.add_body(_sections, TEXT.text(note.description))
			_page_text.add_section(_sections, TEXT.text("GAME_TEXT_0810"), TEXT.text(note.story))
			_page_text.add_section(_sections, TEXT.text("GAME_TEXT_0152"), TEXT.text(note.behavior))
			_page_text.add_tip(_sections, TEXT.text("GAME_TEXT_0357"), TEXT.text(note.strategy))
	if note.enemy_data != null:
		_page_text.add_spoils(_sections, note.enemy_data)


## Imprint, then the memory under its own title, then what Foxy makes of it.
func _add_charm_page(note: MonsterNote) -> void:
	_page_text.add_section(
		_sections, TEXT.text("JOURNAL_CHARM_IMPRINT"), JournalPageText.written(note.imprint)
	)
	_page_text.add_section(
		_sections, JournalPageText.charm_memory_heading(note), JournalPageText.written(note.story)
	)
	_page_text.add_section(
		_sections, TEXT.text("JOURNAL_CHARM_FOXY_NOTE"), JournalPageText.written(note.foxy_note)
	)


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
	_reader_badge.hide()
	_reader_badge.set_glowing(false)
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


func _on_scroll_changed(_value: float) -> void:
	_update_scroll_fade()


## The fade tells the player the page goes on below, instead of a line sliced in half.
func _update_scroll_fade() -> void:
	var bar := _scroll.get_v_scroll_bar()
	_scroll_fade.visible = bar.max_value - bar.page - bar.value > SCROLL_END_SLACK_PIXELS
