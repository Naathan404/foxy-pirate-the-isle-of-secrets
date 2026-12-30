class_name InventoryVoyageLogTab
extends Control
## Shows revealed story quests and the board posting from their respective session owners.

## Asks the menu to close and show this room on the world chart.
signal map_requested(scene_path: String)

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const QUEST_MATERIALS := preload("res://gameplay/quests/story/quest_materials.gd")
const ICONS := preload("res://gameplay/quests/story/quest_icons.gd")
const BOARD_PROGRESS_DISPLAY := preload("res://gameplay/quests/board_quest_progress_display.tscn")
const BOARD_PROGRESS_SCRIPT := preload("res://gameplay/quests/board_quest_progress_display.gd")
const FIRST_FORGE_ID := &"tortuga_forge"
const ACTIVE := 1
const COMPLETED := 2
const SECTIONS := {
	StoryQuest.Category.MAIN: "Main",
	StoryQuest.Category.SIDE: "Side",
	StoryQuest.Category.RUMOR: "Rumors",
}
const TITLE_RECT := Rect2(30.0, 84.0, 440.0, 68.0)
const LIST_RECT := Rect2(60.0, 166.0, 440.0, 452.0)
const DETAIL_RECT := Rect2(550.0, 150.0, 670.0, 420.0)
const BUTTONS_RECT := Rect2(550.0, 584.0, 670.0, 56.0)
const SECTION_FONT_SIZE := 28
const ENTRY_FONT_SIZE := 22
const STEP_FONT_SIZE := 21
const BUTTON_SIZE := Vector2(230.0, 52.0)
const ENTRY_ICON_PIXELS := 36
const BOARD_ENTRY_INSET_PIXELS := 12
const STEP_ICON_PIXELS := 34.0
const TITLE_ICON_PIXELS := 52.0
const NEW_DOT_PIXELS := 22.0
const NEW_COLOR := Color(0.93, 0.27, 0.29)
const SELECTED_MARK := "> "
const COMPLETED_TEXT := "Completed."
const TRACK_TEXT := "Track"
const UNTRACK_TEXT := "Stop tracking"
const BOARD_TITLE := "Quest Board"

var _selected: StoryQuest
var _board_selected := false
var _board_entry: Button
var _board_progress: BOARD_PROGRESS_SCRIPT
var _list: VBoxContainer
var _detail: VBoxContainer
var _title: Label
var _title_icon: TextureRect
var _pin_icon: TextureRect
var _description: Label
var _source: Label
var _steps: VBoxContainer
var _reward: Label
var _materials: Label
var _track: Button
var _show_map: Button
var _entries: Array[Button] = []

@onready var _audio := get_node("/root/AudioManager")
@onready var _quests: Node = get_node("/root/GameManager").story_quests
@onready var _board: QuestBoardProgress = get_node("/root/GameManager").quest_board


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_quests.quests_changed.connect(_on_quests_changed)
	_board.board_changed.connect(_on_board_changed)
	visibility_changed.connect(_on_visibility_changed)


func refresh() -> void:
	if not is_node_ready():
		return
	_quests.refresh()
	if not _board_selected and (_selected == null or _quests.get_status(_selected) == 0):
		_selected = _quests.get_tracked()
	_rebuild_list()
	_render_detail()


func play_intro() -> void:
	InventoryMenuFx.stagger_in(_entries)


func focus_default() -> void:
	if _selected == null:
		_board_entry.grab_focus()
		return
	for entry: Button in _entries:
		if entry != _board_entry and entry.get_meta(&"quest") == _selected:
			entry.grab_focus()
			return
	if not _entries.is_empty():
		_entries[0].grab_focus()


func select(quest: StoryQuest) -> void:
	_board_selected = false
	_selected = quest
	_quests.mark_read(quest)
	_rebuild_list()
	_render_detail()


func get_selected_quest() -> StoryQuest:
	return _selected


## The list entry of `quest`, or null while it is not listed.
func get_quest_entry(quest: StoryQuest) -> Control:
	for entry: Button in _entries:
		if entry != _board_entry and entry.get_meta(&"quest") == quest:
			return entry
	return null


func get_track_button() -> Control:
	return _track


func get_show_map_button() -> Control:
	return _show_map


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()


func _on_quests_changed() -> void:
	if is_visible_in_tree():
		_rebuild_list.call_deferred()
		_render_detail.call_deferred()


func _on_board_changed() -> void:
	if is_visible_in_tree():
		_update_board_entry()
		if _selected == null:
			_render_board_detail()


func _rebuild_list() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var keep_focus := focused != null and _list.is_ancestor_of(focused)
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_entries.clear()
	for category: StoryQuest.Category in SECTIONS:
		_add_section(TEXT.text(SECTIONS[category]), _quests.get_quests(category, ACTIVE))
	_add_board_section()
	var completed: Array[StoryQuest] = []
	for category: StoryQuest.Category in SECTIONS:
		completed.append_array(_quests.get_quests(category, COMPLETED))
	_add_section(TEXT.text("GAME_TEXT_0236") % completed.size(), completed)
	_update_board_entry()
	if keep_focus:
		focus_default()


func _add_section(heading: String, quests: Array[StoryQuest]) -> void:
	if quests.is_empty():
		return
	var label := _label(_list, &"HeadingLabel", SECTION_FONT_SIZE)
	label.text = heading
	for quest: StoryQuest in quests:
		if _selected == null and not _board_selected:
			_selected = quest
		var entry := Button.new()
		entry.set_meta(&"quest", quest)
		entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.add_theme_font_size_override("font_size", ENTRY_FONT_SIZE)
		var completed: bool = _quests.get_status(quest) == COMPLETED
		var mark := SELECTED_MARK if quest == _selected else "   "
		entry.text = mark + _title_of(quest)
		entry.icon = ICONS.of_quest(quest, completed)
		entry.add_theme_constant_override("icon_max_width", ENTRY_ICON_PIXELS)
		entry.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if _quests.is_unread(quest):
			entry.add_theme_color_override("font_color", NEW_COLOR)
		elif completed:
			entry.modulate.a = 0.6
		entry.pressed.connect(_audio.play_bag_selection)
		entry.pressed.connect(select.bind(quest))
		var row := HBoxContainer.new()
		_list.add_child(row)
		row.add_child(entry)
		if _quests.is_pinned(quest):
			row.add_child(ICONS.picture(ICONS.TRACKED, STEP_ICON_PIXELS))
		if _quests.is_unread(quest):
			row.add_child(ICONS.picture(ICONS.NEW_DOT, NEW_DOT_PIXELS))
		InventoryHoverFeedback.attach(entry)
		_entries.append(entry)


func _add_board_section() -> void:
	_label(_list, &"HeadingLabel", SECTION_FONT_SIZE).text = TEXT.text("BOARD_QUEST_LOG_SECTION")
	var row := MarginContainer.new()
	row.add_theme_constant_override(&"margin_left", BOARD_ENTRY_INSET_PIXELS)
	_list.add_child(row)
	_board_entry = Button.new()
	_board_entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board_entry.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_board_entry.add_theme_font_size_override(&"font_size", ENTRY_FONT_SIZE)
	_board_entry.add_theme_constant_override(&"icon_max_width", ENTRY_ICON_PIXELS)
	_board_entry.icon = ICONS.BOARD
	_board_entry.pressed.connect(_audio.play_bag_selection)
	_board_entry.pressed.connect(_select_board)
	row.add_child(_board_entry)
	InventoryHoverFeedback.attach(_board_entry)
	_entries.append(_board_entry)


func _update_board_entry() -> void:
	var quest := _board.active
	var mark := SELECTED_MARK if _selected == null else "   "
	_board_entry.text = mark + TEXT.text(quest.title if quest != null else BOARD_TITLE)


func _select_board() -> void:
	_board_selected = true
	_selected = null
	_rebuild_list()
	_render_detail()


func _render_detail() -> void:
	var quest := _selected
	_track.visible = quest != null and _quests.get_status(quest) == ACTIVE
	_show_map.visible = quest != null and not _quests.get_map_room(quest).is_empty()
	if quest == null:
		_render_board_detail()
		return
	_board_progress.hide()
	var completed: bool = _quests.get_status(quest) == COMPLETED
	_title.text = _title_of(quest)
	_title_icon.texture = ICONS.of_quest(quest, completed)
	_pin_icon.visible = _quests.is_pinned(quest)
	_description.text = TEXT.text(quest.description)
	var source_note: String = _quests.get_source_note(quest)
	_source.text = ("" if source_note.is_empty() else TEXT.text("GAME_TEXT_0764") + source_note)
	_render_steps(quest, completed)
	_reward.text = (
		""
		if TEXT.text(quest.reward).is_empty()
		else TEXT.text("GAME_TEXT_0679") + TEXT.text(quest.reward)
	)
	var materials := PackedStringArray()
	if quest.id == FIRST_FORGE_ID and _quests.get_status(quest) == ACTIVE:
		materials = QUEST_MATERIALS.describe(get_node("/root/GameManager").player as Player)
	_materials.text = "\n".join(materials)
	for label: Label in [_source, _reward, _materials]:
		label.visible = not label.text.is_empty()
	_track.text = (TEXT.text(UNTRACK_TEXT) if _quests.is_pinned(quest) else TEXT.text(TRACK_TEXT))


func _render_board_detail() -> void:
	var quest := _board.active
	_title.text = TEXT.text(quest.title if quest != null else BOARD_TITLE)
	_title_icon.texture = ICONS.BOARD
	_pin_icon.hide()
	_steps.hide()
	var step := _board.get_current_step()
	_show_map.visible = step != null and not _board.is_complete() and not step.room.is_empty()
	_source.hide()
	_board_progress.visible = quest != null
	_reward.visible = quest != null
	_materials.visible = quest != null and _board.is_complete()
	if quest == null:
		_description.text = TEXT.text(
			"BOARD_QUEST_LOG_ACCEPT" if _board.is_repaired() else "BOARD_QUEST_LOG_REPAIR"
		)
		return
	_description.text = step.get_text()
	_board_progress.refresh(_board, get_node("/root/GameManager").inventory)
	_reward.text = TEXT.text("GAME_TEXT_0679") + quest.get_reward_text()
	_materials.text = TEXT.text("BOARD_QUEST_LOG_CLAIM")


func _render_steps(quest: StoryQuest, completed: bool) -> void:
	for child: Node in _steps.get_children():
		_steps.remove_child(child)
		child.queue_free()
	for step: QuestStep in quest.steps:
		if not _quests.is_step_known(quest, step):
			continue
		var done: bool = _quests.is_step_done(quest, step)
		_add_step(ICONS.STEP_DONE if done else ICONS.STEP_TODO, step.text)
	if completed:
		_add_step(ICONS.COMPLETED, TEXT.text(COMPLETED_TEXT))
	_steps.visible = _steps.get_child_count() > 0


func _add_step(icon: Texture2D, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_steps.add_child(row)
	row.add_child(ICONS.picture(icon, STEP_ICON_PIXELS))
	_label(row, &"BodyLabel", STEP_FONT_SIZE).text = text


func _title_of(quest: StoryQuest) -> String:
	var tally: Vector2i = _quests.get_count(quest)
	if tally.y == 0:
		return TEXT.text(quest.title)
	return "%s  %d/%d" % [TEXT.text(quest.title), tally.x, tally.y]


func _on_track_pressed() -> void:
	if _selected != null:
		_quests.toggle_tracked(_selected)
		_render_detail()


func _on_map_pressed() -> void:
	if _selected != null:
		var room: String = _quests.get_map_room(_selected)
		if not room.is_empty():
			map_requested.emit(room)
		return
	var step := _board.get_current_step()
	if step != null and not step.room.is_empty():
		map_requested.emit(step.room)


func _build() -> void:
	var heading := HBoxContainer.new()
	_place(heading, TITLE_RECT)
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 14)
	_deco(heading)
	_label(heading, &"TitleLabel", 0).text = TEXT.text("GAME_TEXT_0913")
	_deco(heading)
	var scroll := ScrollContainer.new()
	_place(scroll, LIST_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_detail = VBoxContainer.new()
	_place(_detail, DETAIL_RECT)
	_detail.add_theme_constant_override("separation", 14)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	_detail.add_child(title_row)
	_title_icon = ICONS.picture(ICONS.MAIN, TITLE_ICON_PIXELS)
	title_row.add_child(_title_icon)
	_title = _label(title_row, &"NameLabel", 0)
	_pin_icon = ICONS.picture(ICONS.TRACKED, TITLE_ICON_PIXELS)
	title_row.add_child(_pin_icon)
	_description = _wrapped(_detail, &"BodyLabel", 0)
	_source = _wrapped(_detail, &"MutedLabel", STEP_FONT_SIZE)
	_steps = VBoxContainer.new()
	_steps.add_theme_constant_override("separation", 4)
	_detail.add_child(_steps)
	_board_progress = BOARD_PROGRESS_DISPLAY.instantiate() as BOARD_PROGRESS_SCRIPT
	_detail.add_child(_board_progress)
	_reward = _wrapped(_detail, &"MutedLabel", 0)
	_materials = _wrapped(_detail, &"MutedLabel", 0)
	var buttons := HBoxContainer.new()
	_place(buttons, BUTTONS_RECT)
	buttons.add_theme_constant_override("separation", 24)
	_track = _action(buttons, TEXT.text(TRACK_TEXT), _on_track_pressed)
	_show_map = _action(buttons, TEXT.text("GAME_TEXT_0725"), _on_map_pressed)


func _place(control: Control, rect: Rect2) -> void:
	add_child(control)
	control.position = rect.position
	control.size = rect.size


func _deco(parent: Control) -> void:
	var deco := TextureRect.new()
	deco.texture = UI_ICONS.SPARK
	deco.custom_minimum_size = Vector2(26.0, 26.0)
	deco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	deco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	deco.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(deco)


## `font_size` 0 keeps the size of the theme variation.
func _label(parent: Control, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _wrapped(parent: Control, variation: StringName, font_size: int) -> Label:
	var label := _label(parent, variation, font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = DETAIL_RECT.size.x
	return label


func _action(parent: Control, text: String, handler: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ActionButton"
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.pressed.connect(_audio.play_bag_selection)
	button.pressed.connect(handler)
	parent.add_child(button)
	InventoryHoverFeedback.attach(button)
	return button
