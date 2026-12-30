extends CanvasLayer
## The objective card at the top right. News (a new or finished quest, another pearl, a rest
## or a loaded game) opens it for a few seconds, then it folds to one line naming the quest
## being followed. It waits out title cards, dialogue, menus and boss health bars, so it never
## stacks on them.
## Hovering the card reopens the tracked objective without taking mouse input from gameplay.

const TEXT := preload("res://ui/localization/game_text.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const ICONS := preload("res://gameplay/quests/story/quest_icons.gd")
const FEEDBACK := preload("res://gameplay/quests/quest_hud_feedback.gd")
## Title cards, Pico's own objective tracker and a boss health bar on screen use these groups.
const BUSY_GROUPS: Array[StringName] = [
	&"room_banner",
	&"pico_objective",
	&"boss_health_shown",
	&"player_hud_hidden",
	&"touch_dialogue_focus",
]
const LAYER := 11
## Touch has no Tab key: the touch overlay sends taps on these cards to `open_log`.
const TAP_GROUP := &"touch_tap_card"
## Long enough to read a quest description, which carries part of the story.
const OPEN_SECONDS := 9.0
const COMPLETED_SECONDS := 3.0
const NEXT_STEP_FORMAT := "\n• %s"
const FADE_PER_SECOND := 5.0
## Room for every rumor opening at once behind the gate's own two cards.
const MAX_QUEUED := 8
const WIDTH_PIXELS := 280.0
## Wider on touch: fewer wrapped lines keep the card above the thumb buttons.
const TOUCH_WIDTH_PIXELS := 380.0
const MARGIN_PIXELS := 18.0
const PADDING_PIXELS := Vector2(24.0, 14.0)
const KEY_HEIGHT_PIXELS := 24.0
const ICON_PIXELS := 32.0
const HEADER_FONT_SIZE := 16
const TITLE_FONT_SIZE := 21
const DETAIL_FONT_SIZE := 16
const HEADER_COLOR := Color(0.91, 0.75, 0.48)
const DONE_COLOR := Color(0.62, 0.78, 0.5)
const NEW_HEADER := "NEW OBJECTIVE"
const SIDE_HEADER := "NEW SIDE QUEST"
const RUMOR_HEADER := "NEW RUMOR"
const DONE_HEADER := "COMPLETED"
const PROGRESS_HEADER := "PROGRESS"
const REMINDER_HEADER := "CURRENT OBJECTIVE"

## Pending news, oldest first: {"header": String, "quest": StoryQuest, "done": bool}.
var _news: Array[Dictionary] = []
var _open_seconds := 0.0
var _hovered := false
## World cycle last seen, as "registry:cycle"; a load brings a new registry.
var _world := ""
var _panel: PanelContainer
var _header: Label
var _title: Label
var _icon: TextureRect
var _detail: Label
var _hint: HBoxContainer
var _inventory_icon: TextureRect
var _inventory_key: Label
var _pulse: Tween
var _displayed: Dictionary = {}
var _tracked_id: StringName = &""

@onready var _quests: Node = get_parent()


func _ready() -> void:
	layer = LAYER
	_build()
	add_to_group(&"quest_hud_anchor")
	add_to_group(TAP_GROUP)
	get_node("/root/GameSettings").bindings_changed.connect(_on_bindings_changed)
	_quests.quest_revealed.connect(_on_revealed)
	_quests.quest_completed.connect(_on_completed)
	_quests.quest_progressed.connect(_on_progressed)
	_quests.quest_step_completed.connect(_on_step_completed)
	_quests.quests_changed.connect(_on_tracked_changed)
	_quests.quests_reset.connect(_on_reset)
	var tracked: StoryQuest = _quests.get_tracked()
	_tracked_id = tracked.id if tracked != null else &""


func get_objective_bounds() -> Rect2:
	return _panel.get_global_rect() if _panel.visible else Rect2()


func takes_tap(position: Vector2) -> bool:
	return _panel.visible and _panel.get_global_rect().has_point(position)


func open_log() -> void:
	var player := get_node("/root/GameManager").player as Player
	if is_instance_valid(player) and is_instance_valid(player.inventory_ui):
		player.inventory_ui.open_voyage_log(_displayed.get("quest", _quests.get_tracked()))


func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED or not is_node_ready():
		return
	if not _displayed.is_empty() and _open_seconds > 0.0:
		_show_news(_displayed, false)
	else:
		_show_folded()


func _process(delta: float) -> void:
	var session := get_node("/root/GameManager")
	var visible_now := _can_show(session)
	_panel.modulate.a = move_toward(
		_panel.modulate.a, 1.0 if visible_now else 0.0, FADE_PER_SECOND * delta
	)
	_panel.visible = _panel.modulate.a > 0.0
	if not visible_now:
		_hovered = false
		return
	# A rest, a death and a loaded game all start a new world cycle: say where we were.
	var states: RoomStateRegistry = session.room_states
	var world := "%d:%d" % [states.get_instance_id(), states.cycle]
	if world != _world:
		_world = world
		_open_seconds = 0.0
		# A reveal already queued says more than a reminder would.
		if _news.is_empty():
			_add_news(REMINDER_HEADER, _quests.get_tracked(), false)
	var tracked: StoryQuest = _quests.get_tracked()
	var hovered: bool = (
		tracked != null
		and _panel.get_global_rect().has_point(_panel.get_global_mouse_position())
		and _news.is_empty()
		and (_open_seconds <= 0.0 or _displayed.get("header", "") == REMINDER_HEADER)
	)
	if hovered:
		if not _hovered:
			_show_news({"header": REMINDER_HEADER, "quest": tracked, "done": false})
		_hovered = true
		return
	_hovered = false
	if _open_seconds > 0.0:
		_open_seconds -= delta
		if _open_seconds <= 0.0:
			_show_folded()
		return
	if not _news.is_empty():
		_show_news(_news.pop_front())
		return
	_show_folded()


func _can_show(session: Node) -> bool:
	if session.state != session.State.PLAYING:
		return false
	var player := session.player as Player
	if not is_instance_valid(player) or player.dead or player.is_gameplay_input_blocked():
		return false
	for group: StringName in BUSY_GROUPS:
		if not get_tree().get_nodes_in_group(group).is_empty():
			return false
	return _quests.get_tracked() != null or not _news.is_empty() or _open_seconds > 0.0


func _on_reset() -> void:
	_news.clear()
	_open_seconds = 0.0
	_hovered = false
	_displayed.clear()
	_tracked_id = &""


func _on_revealed(quest: StoryQuest) -> void:
	var header := NEW_HEADER
	if quest.category == StoryQuest.Category.SIDE:
		header = SIDE_HEADER
	elif quest.category == StoryQuest.Category.RUMOR:
		header = RUMOR_HEADER
	_add_news(header, quest, false)


func _on_completed(quest: StoryQuest) -> void:
	var audio := get_node("/root/AudioManager")
	audio.play_menu_cue(audio.MenuCue.QUEST_COMPLETE)
	# A quest revealed and finished at once only needs the second card.
	_news = _news.filter(func(entry: Dictionary) -> bool: return entry.quest != quest)
	_add_news(DONE_HEADER, quest, true)
	if _displayed.is_empty() or not _displayed.get("done", false):
		_open_seconds = 0.0


func _on_progressed(quest: StoryQuest) -> void:
	_add_news(PROGRESS_HEADER, quest, false)
	if quest == _quests.get_tracked():
		_pulse = FEEDBACK.play(_panel, _pulse)


func _on_step_completed(quest: StoryQuest, step: QuestStep) -> void:
	_news = _news.filter(
		func(entry: Dictionary) -> bool:
			return entry.quest != quest or entry.header != PROGRESS_HEADER
	)
	_news.push_front(
		{"header": "HUD_OBJECTIVE_COMPLETED", "quest": quest, "done": false, "step": step}
	)
	_open_seconds = 0.0


func _on_tracked_changed() -> void:
	var tracked: StoryQuest = _quests.get_tracked()
	var id: StringName = tracked.id if tracked != null else &""
	if id == _tracked_id:
		return
	_tracked_id = id
	if (
		tracked != null
		and not _news.any(
			func(entry: Dictionary) -> bool: return entry.quest == tracked and not entry.done
		)
	):
		_add_news(REMINDER_HEADER, tracked, false)


func _add_news(header: String, quest: StoryQuest, done: bool) -> void:
	if quest == null:
		return
	var entry := {"header": header, "quest": quest, "done": done}
	if done:
		_news.push_front(entry)
	else:
		_news.append(entry)
	# New events replace an idle reminder immediately; completions still get their own time.
	if not _displayed.is_empty() and _displayed.header == REMINDER_HEADER:
		_open_seconds = 0.0
	while _news.size() > MAX_QUEUED:
		_news.pop_front()


func _show_news(entry: Dictionary, animate: bool = true) -> void:
	_displayed = entry
	var completed: bool = entry.done or entry.has("step")
	if animate:
		_open_seconds = COMPLETED_SECONDS if completed else OPEN_SECONDS
	var quest: StoryQuest = entry.quest
	_header.text = TEXT.text(entry.header)
	_header.add_theme_color_override("font_color", DONE_COLOR if completed else HEADER_COLOR)
	_title.text = _title_of(quest)
	_icon.texture = ICONS.of_quest(quest, completed)
	_detail.text = TEXT.text(quest.description) if not entry.done else ""
	if entry.has("step"):
		_detail.text = "✓ " + TEXT.text(entry.step.text)
	# A new rumor says what put it in the log; its description waits there.
	if entry.header == RUMOR_HEADER and not _quests.get_source_note(quest).is_empty():
		_detail.text = _quests.get_source_note(quest)
	if not entry.done:
		for step: QuestStep in quest.steps:
			if not _quests.is_step_done(quest, step):
				# The story first, then what to do next.
				_detail.text += NEXT_STEP_FORMAT % TEXT.text(step.text)
				break
	_header.show()
	_hint.visible = not TOUCH_UI.enabled()
	_detail.visible = not _detail.text.is_empty()
	if animate:
		_pulse = FEEDBACK.play(_panel, _pulse, completed)


func _show_folded() -> void:
	_displayed.clear()
	var quest: StoryQuest = _quests.get_tracked()
	if quest == null:
		_panel.hide()
		return
	var title := _title_of(quest)
	if not _header.visible and _title.text == title:
		return
	_title.text = title
	_icon.texture = ICONS.of_quest(quest, false)
	for node: Control in [_header, _detail, _hint]:
		node.hide()


func _title_of(quest: StoryQuest) -> String:
	var tally: Vector2i = _quests.get_count(quest)
	if tally.y == 0:
		return TEXT.text(quest.title)
	return "%s  %d/%d" % [TEXT.text(quest.title), tally.x, tally.y]


func _build() -> void:
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI_STYLES.MENU_THEME
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = -MARGIN_PIXELS
	_panel.offset_right = -MARGIN_PIXELS
	_panel.offset_top = MARGIN_PIXELS
	var paper := UI_STYLES.DIALOGUE_PAPER.duplicate() as StyleBox
	paper.content_margin_left = PADDING_PIXELS.x
	paper.content_margin_right = PADDING_PIXELS.x
	paper.content_margin_top = PADDING_PIXELS.y
	paper.content_margin_bottom = PADDING_PIXELS.y
	_panel.add_theme_stylebox_override("panel", paper)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_header = _label(column, &"MutedLabel", HEADER_FONT_SIZE)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title_row)
	_icon = ICONS.picture(ICONS.MAIN, ICON_PIXELS)
	title_row.add_child(_icon)
	_title = _label(title_row, &"BannerLabel", TITLE_FONT_SIZE)
	_title.custom_minimum_size.x = _width() - ICON_PIXELS
	_detail = _label(column, &"BodyLabel", DETAIL_FONT_SIZE)
	_hint = HBoxContainer.new()
	_hint.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(_hint)
	_inventory_icon = TextureRect.new()
	_inventory_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inventory_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hint.add_child(_inventory_icon)
	_inventory_key = _label(_hint, &"BodyLabel", DETAIL_FONT_SIZE)
	# A wrapping label with no width breaks a long key name into one letter per line.
	_inventory_key.autowrap_mode = TextServer.AUTOWRAP_OFF
	_inventory_key.custom_minimum_size.x = 0.0
	_refresh_inventory_binding()
	var hint_text := _label(_hint, &"MutedLabel", DETAIL_FONT_SIZE)
	hint_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint_text.custom_minimum_size.x = 0.0
	hint_text.text = TEXT.text("GAME_TEXT_0913")


## The player can swap between the touch and PC controls while the card exists.
func _on_bindings_changed() -> void:
	_header.custom_minimum_size.x = _width()
	_title.custom_minimum_size.x = _width() - ICON_PIXELS
	_detail.custom_minimum_size.x = _width()
	_hint.visible = _header.visible and not TOUCH_UI.enabled()
	_refresh_inventory_binding()


func _refresh_inventory_binding() -> void:
	var key := InventoryMenuFormat.action_key(&"inventory")
	var icon := INPUT_ICONS.binding_image(key)
	_inventory_icon.texture = icon
	_inventory_icon.visible = icon != null
	_inventory_key.visible = icon == null
	_inventory_key.text = "[%s]" % key
	if icon != null:
		_inventory_icon.custom_minimum_size = Vector2(
			KEY_HEIGHT_PIXELS * icon.get_width() / icon.get_height(), KEY_HEIGHT_PIXELS
		)


func _width() -> float:
	return TOUCH_WIDTH_PIXELS if TOUCH_UI.enabled() else WIDTH_PIXELS


func _label(parent: Control, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = _width()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
