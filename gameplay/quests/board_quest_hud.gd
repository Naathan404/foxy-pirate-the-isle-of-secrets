extends CanvasLayer
## The accepted board posting stays beside the story objective until its reward is claimed.

const FEEDBACK := preload("res://gameplay/quests/quest_hud_feedback.gd")
const STYLES := preload("res://ui/shared/ui_styles.gd")
const ICONS := preload("res://gameplay/quests/story/quest_icons.gd")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const BUSY_GROUPS: Array[StringName] = [
	&"room_banner",
	&"boss_health_shown",
	&"player_hud_hidden",
	&"touch_dialogue_focus",
]
const ANCHOR_GROUP := &"quest_hud_anchor"
const MARGIN_PIXELS := 18.0
const GAP_PIXELS := 10.0
const WIDTH_PIXELS := 280.0
const TOUCH_WIDTH_PIXELS := 380.0
## The thumb buttons start below this on touch; the posting waits while it would reach them.
const TOUCH_BOTTOM_PIXELS := 258.0
const PADDING_PIXELS := Vector2(24.0, 14.0)
const ICON_PIXELS := 28.0
const TITLE_GAP_PIXELS := 4.0
const HEADER_FONT_SIZE := 16
const TITLE_FONT_SIZE := 21
const DETAIL_FONT_SIZE := 16
const FEEDBACK_SECONDS := 3.0
const FADE_PER_SECOND := 5.0
const READY_COLOR := Color(0.62, 0.78, 0.5)
const NORMAL_COLOR := Color(0.91, 0.75, 0.48)

var _panel: PanelContainer
var _header: Label
var _title: Label
var _detail: Label
var _icon: TextureRect
var _shown: BoardQuest
var _feedback_key := ""
var _feedback_seconds := 0.0
var _last_progress := 0
var _pulse: Tween
var _pending_feedback := false
var _feedback_completed := false
var _inventory: Inventory

@onready var _session: Node = get_node("/root/GameManager")
@onready var _board: QuestBoardProgress = _session.quest_board


func _ready() -> void:
	layer = 11
	_build()
	get_node("/root/GameSettings").bindings_changed.connect(_fit_width)
	_board.board_changed.connect(_refresh)
	_board.quest_accepted.connect(_on_accepted)
	_board.quest_advanced.connect(_on_advanced)
	_board.quest_completed.connect(_on_completed)
	_board.quest_claimed.connect(_on_claimed)
	get_parent().quests_reset.connect(_on_reset)
	_session.player_changed.connect(_watch_inventory)
	_watch_inventory(_session.player)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _process(delta: float) -> void:
	var show_now := _can_show() and _shown != null and _fits()
	_panel.modulate.a = move_toward(
		_panel.modulate.a, 1.0 if show_now else 0.0, FADE_PER_SECOND * delta
	)
	_panel.visible = _panel.modulate.a > 0.0
	_layout()
	if not show_now:
		return
	if _pending_feedback:
		_pulse = FEEDBACK.play(_panel, _pulse, _feedback_completed)
		_pending_feedback = false
	if _feedback_seconds > 0.0:
		_feedback_seconds = maxf(0.0, _feedback_seconds - delta)
		if _feedback_seconds == 0.0:
			_feedback_key = ""
			_refresh()


func _can_show() -> bool:
	var player := _session.player as Player
	if _session.state != _session.State.PLAYING:
		return false
	if not is_instance_valid(player) or player.dead or player.is_gameplay_input_blocked():
		return false
	for group in BUSY_GROUPS:
		if not get_tree().get_nodes_in_group(group).is_empty():
			return false
	return true


func _fits() -> bool:
	return not TOUCH_UI.enabled() or _panel.offset_bottom <= TOUCH_BOTTOM_PIXELS


func _layout() -> void:
	var top := MARGIN_PIXELS
	for group: StringName in [ANCHOR_GROUP, &"pico_objective"]:
		for anchor: Node in get_tree().get_nodes_in_group(group):
			var bounds: Rect2 = anchor.get_objective_bounds()
			if bounds.has_area():
				top = maxf(top, bounds.end.y + GAP_PIXELS)
	_panel.offset_top = top
	_panel.offset_bottom = top + _panel.get_combined_minimum_size().y


func _refresh() -> void:
	if _board.active != null:
		if _shown != _board.active:
			_feedback_key = ""
			_feedback_seconds = 0.0
			_last_progress = _board.progress
		_shown = _board.active
	elif _feedback_key != "HUD_BOARD_REWARDED":
		_shown = null
	if _shown == null:
		return
	var completed := _board.is_complete() or _feedback_key == "HUD_BOARD_REWARDED"
	_header.text = _feedback_key if not _feedback_key.is_empty() else "HUD_BOARD_QUEST"
	_header.add_theme_color_override("font_color", READY_COLOR if completed else NORMAL_COLOR)
	var step := _shown.steps[-1] if completed else _board.get_current_step()
	var amount := step.amount if completed else _board.get_shown_count(_inventory)
	_title.text = "%s  %d/%d" % [tr(_shown.title), amount, step.amount]
	_detail.text = tr("HUD_BOARD_RETURN") if completed else step.get_text()
	if _feedback_key == "HUD_BOARD_REWARDED":
		_detail.text = tr("HUD_BOARD_REWARDED")
	_icon.texture = ICONS.COMPLETED if completed else ICONS.BOARD
	if _board.active == _shown and _board.progress > _last_progress:
		_pending_feedback = true
		_feedback_completed = completed
	_last_progress = _board.progress
	_panel.reset_size()


func _announce(key: String, completed: bool) -> void:
	_feedback_key = key
	_feedback_seconds = FEEDBACK_SECONDS
	_refresh()
	_pending_feedback = true
	_feedback_completed = completed


func _on_reset() -> void:
	_feedback_key = ""
	_feedback_seconds = 0.0
	_pending_feedback = false
	_refresh()


func _on_accepted(_quest: BoardQuest) -> void:
	_announce("HUD_BOARD_ACCEPTED", false)


## A delivery step counts what Foxy carries, so it follows the bag of whoever is on screen.
func _watch_inventory(_player: Node) -> void:
	var inventory: Inventory = _session.inventory
	if is_instance_valid(inventory) and not inventory.changed.is_connected(_refresh):
		inventory.changed.connect(_refresh)
	_inventory = inventory if is_instance_valid(inventory) else null
	_refresh()


func _on_advanced(_quest: BoardQuest) -> void:
	_last_progress = 0
	_announce("HUD_BOARD_ADVANCED", false)


func _on_completed(_quest: BoardQuest) -> void:
	var audio := get_node("/root/AudioManager")
	audio.play_menu_cue(audio.MenuCue.QUEST_COMPLETE)
	_announce("HUD_BOARD_COMPLETED", true)


func _on_claimed(quest: BoardQuest) -> void:
	_shown = quest
	_announce("HUD_BOARD_REWARDED", true)


func _build() -> void:
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = STYLES.MENU_THEME
	_panel = PanelContainer.new()
	root.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = -MARGIN_PIXELS
	_panel.offset_right = -MARGIN_PIXELS
	_panel.offset_top = MARGIN_PIXELS
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	var paper := STYLES.DIALOGUE_PAPER.duplicate() as StyleBox
	paper.content_margin_left = PADDING_PIXELS.x
	paper.content_margin_right = PADDING_PIXELS.x
	paper.content_margin_top = PADDING_PIXELS.y
	paper.content_margin_bottom = PADDING_PIXELS.y
	_panel.add_theme_stylebox_override("panel", paper)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_header = _label(column, &"MutedLabel", HEADER_FONT_SIZE)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_icon = ICONS.picture(ICONS.BOARD, ICON_PIXELS)
	row.add_child(_icon)
	_title = _label(row, &"BannerLabel", TITLE_FONT_SIZE)
	_title.custom_minimum_size.x = _width() - ICON_PIXELS - TITLE_GAP_PIXELS
	_detail = _label(column, &"BodyLabel", DETAIL_FONT_SIZE)


func _width() -> float:
	return TOUCH_WIDTH_PIXELS if TOUCH_UI.enabled() else WIDTH_PIXELS


## The player can swap between the touch and PC controls while the card exists.
func _fit_width() -> void:
	_header.custom_minimum_size.x = _width()
	_title.custom_minimum_size.x = _width() - ICON_PIXELS - TITLE_GAP_PIXELS
	_detail.custom_minimum_size.x = _width()
	_panel.reset_size()


func _label(parent: Control, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.custom_minimum_size.x = _width()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
