extends CanvasLayer
## Development dock, intentionally absent from export presets. Controls retain their
## original callbacks, while each section follows the lifetime of its gameplay owner.

const TOGGLE_KEY := KEY_F2
const INVENTORY_TOOLS = preload("res://tools/debug/debug_inventory_tools.gd")
const ROOM_TOOLS = preload("res://tools/debug/debug_room_tools.gd")
const JOURNAL_TOOLS = preload("res://tools/debug/debug_journal_tools.gd")
const DOCK_WIDTH := 424.0
const MARGIN := 16.0
const BUTTON_SIZE := Vector2(172, 32)
const EDITOR_LAYER := 200
const GOLD_GRANT_AMOUNT := 1000

var _panel: PanelContainer
var _sections: VBoxContainer
var _contexts: Dictionary[int, Dictionary] = {}
var _previous_mouse_mode: Input.MouseMode


func _ready() -> void:
	name = "DevelopmentDebugEditor"
	add_to_group(&"development_debug_editor")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = EDITOR_LAYER
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -DOCK_WIDTH - MARGIN
	_panel.offset_right = -MARGIN
	_panel.offset_top = MARGIN
	_panel.offset_bottom = -MARGIN
	_panel.anchor_bottom = 1.0
	var dock_theme := Theme.new()
	dock_theme.default_font_size = 16
	_panel.theme = dock_theme
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("19202a")
	paper.border_color = Color("47596e")
	paper.set_border_width_all(1)
	paper.set_content_margin_all(MARGIN)
	_panel.add_theme_stylebox_override("panel", paper)
	add_child(_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	_panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "DEBUG EDITOR"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color("a9c9ec"))
	header.add_child(title)
	var close := Button.new()
	close.text = "Close [F2]"
	close.pressed.connect(_toggle)
	header.add_child(close)
	var hint := Label.new()
	hint.text = "Development only | F2 to toggle\nTools follow the active scene and open menus."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("9baabd"))
	content.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_sections = VBoxContainer.new()
	_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections.add_theme_constant_override("separation", 18)
	scroll.add_child(_sections)
	_panel.hide()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == TOGGLE_KEY:
		_toggle()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _panel.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for key: int in _contexts.keys():
		var entry: Dictionary = _contexts[key]
		if not is_instance_valid(entry.context):
			entry.section.queue_free()
			_contexts.erase(key)
			continue
		var active: Callable = entry.active
		entry.section.visible = not active.is_valid() or bool(active.call())


func captures_player_input() -> bool:
	if not _panel.visible:
		return false
	var focused := get_viewport().gui_get_focus_owner()
	return (
		_panel.get_global_rect().has_point(_panel.get_global_mouse_position())
		or (focused != null and _panel.is_ancestor_of(focused))
	)


func mount_control(context: Node, heading: String, control: Control, active: Callable) -> void:
	var key := context.get_instance_id()
	if not _contexts.has(key):
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 8)
		_sections.add_child(section)
		var title := Label.new()
		title.text = heading
		title.add_theme_color_override("font_color", Color("a9c9ec"))
		section.add_child(title)
		var actions := HFlowContainer.new()
		actions.add_theme_constant_override("h_separation", 8)
		actions.add_theme_constant_override("v_separation", 8)
		section.add_child(actions)
		_contexts[key] = {
			"context": context,
			"section": section,
			"actions": actions,
			"active": active,
		}
		context.tree_exiting.connect(_remove_context.bind(key), CONNECT_ONE_SHOT)
		if context is Player:
			var add_gold := Button.new()
			add_gold.text = "+%d Gold" % GOLD_GRANT_AMOUNT
			add_gold.custom_minimum_size = BUTTON_SIZE
			add_gold.focus_mode = Control.FOCUS_NONE
			add_gold.pressed.connect(_grant_gold)
			actions.add_child(add_gold)
			var room_tools := ROOM_TOOLS.new()
			section.add_child(room_tools)
			room_tools.setup(context)
			var inventory_tools := INVENTORY_TOOLS.new()
			section.add_child(inventory_tools)
			inventory_tools.setup(context)
			var journal_tools := JOURNAL_TOOLS.new()
			section.add_child(journal_tools)
			journal_tools.setup()
	var container: Container = (
		_contexts[key].actions if control is Button else _contexts[key].section
	)
	control.reparent(container, false)
	control.theme = null
	control.theme_type_variation = &""
	control.scale = Vector2.ONE
	control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	if control is Button:
		control.custom_minimum_size = BUTTON_SIZE
		control.add_theme_font_size_override("font_size", 16)
		control.focus_mode = Control.FOCUS_NONE
	else:
		control.custom_minimum_size = Vector2.ZERO
		if control is Label:
			control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			control.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.reset_size()


func _grant_gold() -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	var manager := get_node("/root/GameManager")
	manager.gold_wallet.add_gold(GOLD_GRANT_AMOUNT)


func _remove_context(key: int) -> void:
	if not _contexts.has(key):
		return
	_contexts[key].section.queue_free()
	_contexts.erase(key)


func _toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		_previous_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		var manager := get_node_or_null("/root/GameManager")
		if manager == null or manager.state == manager.State.PLAYING:
			Input.mouse_mode = _previous_mouse_mode
