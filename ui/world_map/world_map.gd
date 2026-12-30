class_name WorldMap
extends CanvasLayer
## Full-screen map opened with M. The world layer shows every biome; choosing an open biome
## zooms into its rooms. GameManager owns the tree pause (State.WORLD_MAP); this node only
## asks for it, like the pause menu.

signal waystone_selected(destination: BuildingDefinition)
signal waystone_closed

enum Phase { CLOSED, OPENING, WORLD, ZOOMING, BIOME, CLOSING }

const TEXT := preload("res://ui/localization/game_text.gd")
const OBJECTIVE_NOTE := preload("res://ui/world_map/world_map_objectives.gd")
const OPEN_SOUND := preload("res://assets/audio/ui/map_open.wav")
const TOUCH_UI := preload("res://ui/shared/touch_ui.gd")
const CLOSE_SOUND := preload("res://assets/audio/ui/map_close.wav")
const PAPER_VOLUME_DB := -12.0
const TOGGLE_ACTION := &"open_world_map"
## Square touch buttons: close in the top corner, zoom inside the chart above its legend.
const ROUND_BUTTON_FRAME := preload("res://assets/ui/mobile/utility_frame.png")
const CLOSE_ICON := preload("res://assets/ui/mobile/close.svg")
const ZOOM_IN_ICON := preload("res://assets/ui/mobile/zoom_in.svg")
const ZOOM_OUT_ICON := preload("res://assets/ui/mobile/zoom_out.svg")
const ROUND_BUTTON_PIXELS := 72.0
const ROUND_ICON_PIXELS := 32
const ROUND_PRESSED_TINT := Color(0.7, 0.7, 0.7)
const CLOSE_MARGIN_PIXELS := 24.0
const ZOOM_RIGHT_MARGIN_PIXELS := 52.0
## Clears the chart's bottom edge and the legend drawn inside it.
const ZOOM_BOTTOM_MARGIN_PIXELS := 136.0
const ZOOM_GAP_PIXELS := 12.0
const TOUCH_FONT_SIZE := 26
const BACK_ICON_PIXELS := 28
const CANCEL_ACTION := &"ui_cancel"
const ACCEPT_ACTION := &"ui_accept"
const NAVIGATION_ACTIONS: Dictionary[StringName, Vector2i] = {
	&"ui_left": Vector2i.LEFT,
	&"ui_right": Vector2i.RIGHT,
	&"ui_up": Vector2i.UP,
	&"ui_down": Vector2i.DOWN,
}
const INK_PROGRESS_PARAM := &"progress"
const INK_HIDDEN := 0.0
const INK_SHOWN := 1.0
const WORLD_TITLE := "World Map"
const DENIED_SHAKE_COUNT := 2.0
## Keyboard focus prefers islands straight ahead over ones off to the side.
const SIDEWAYS_COST_WEIGHT := 2
const WAYSTONE_TITLE_FONT_SIZE := 40
const WAYSTONE_HEADER_GAP_PIXELS := 10

@export_group("Motion")
@export_range(0.1, 1.5, 0.01, "suffix:s") var ink_open_seconds: float = 0.5
@export_range(0.05, 1.0, 0.01, "suffix:s") var ink_close_seconds: float = 0.3
@export_range(0.05, 1.0, 0.01, "suffix:s") var content_fade_seconds: float = 0.25
@export_range(0.1, 1.5, 0.01, "suffix:s") var zoom_seconds: float = 0.45
@export_range(0.0, 40.0, 1.0, "suffix:px") var denied_shake_pixels: float = 10.0
@export_range(0.05, 0.6, 0.01, "suffix:s") var denied_shake_seconds: float = 0.24

var _phase: Phase = Phase.CLOSED
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _tween: Tween
var _shake_tween: Tween
var _objective_note: OBJECTIVE_NOTE
var _waystone_mode := false
var _waystones: Array[BuildingDefinition] = []
var _waystone_origin: StringName = &""
var _zoom_buttons: Array[Button] = []
var _close_button: Button
var _hint_margin := 24.0

@onready var _root: Control = %Root
@onready var _background: TextureRect = %Background
@onready var _content: Control = %Content
@onready var _canvas: WorldMapCanvas = %Canvas
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _hint: HFlowContainer = %Hint
@onready var _touch_back: Button = %TouchBack
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.hide()
	_canvas.biome_hovered.connect(_on_biome_hovered)
	_canvas.biome_pressed.connect(_on_biome_pressed)
	_canvas.back_pressed.connect(_go_back)
	_canvas.waystone_hovered.connect(_on_waystone_hovered)
	_canvas.waystone_pressed.connect(_on_waystone_pressed)
	_hint_margin = _hint.offset_left
	_touch_back.icon = TOUCH_UI.BACK_ICON
	_touch_back.add_theme_font_size_override(&"font_size", TOUCH_FONT_SIZE)
	_touch_back.add_theme_constant_override(&"icon_max_width", BACK_ICON_PIXELS)
	_add_touch_buttons()
	get_node("/root/GameSettings").bindings_changed.connect(_refresh_touch_buttons)
	_refresh_touch_buttons()
	_touch_back.pressed.connect(_go_back)
	_objective_note = OBJECTIVE_NOTE.new()
	_content.add_child(_objective_note)


## Close leaves from any page, so the map reopens on it. Fingers have no scroll wheel either,
## so the room map gets zoom buttons.
func _add_touch_buttons() -> void:
	_close_button = _round_button(CLOSE_ICON, Control.PRESET_TOP_RIGHT)
	_close_button.offset_right = -CLOSE_MARGIN_PIXELS
	_close_button.offset_left = _close_button.offset_right - ROUND_BUTTON_PIXELS
	_close_button.offset_top = CLOSE_MARGIN_PIXELS
	_close_button.offset_bottom = _close_button.offset_top + ROUND_BUTTON_PIXELS
	_close_button.pressed.connect(_on_close_pressed)
	for step: int in [1, -1]:
		var button := _round_button(
			ZOOM_IN_ICON if step > 0 else ZOOM_OUT_ICON, Control.PRESET_BOTTOM_RIGHT
		)
		var rise := ROUND_BUTTON_PIXELS + ZOOM_GAP_PIXELS if step > 0 else 0.0
		button.offset_right = -ZOOM_RIGHT_MARGIN_PIXELS
		button.offset_left = button.offset_right - ROUND_BUTTON_PIXELS
		button.offset_bottom = -ZOOM_BOTTOM_MARGIN_PIXELS - rise
		button.offset_top = button.offset_bottom - ROUND_BUTTON_PIXELS
		button.pressed.connect(_canvas.zoom_from_center.bind(step))
		_zoom_buttons.append(button)
	_canvas.draw.connect(_refresh_touch_buttons)


func _round_button(icon: Texture2D, preset: Control.LayoutPreset) -> Button:
	var button := Button.new()
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.focus_mode = Control.FOCUS_NONE
	button.visible = false
	button.add_theme_constant_override(&"icon_max_width", ROUND_ICON_PIXELS)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		var style := StyleBoxTexture.new()
		style.texture = ROUND_BUTTON_FRAME
		if state in [&"pressed", &"hover_pressed"]:
			style.modulate_color = ROUND_PRESSED_TINT
		button.add_theme_stylebox_override(state, style)
	button.set_anchors_preset(preset)
	_touch_back.get_parent().add_child(button)
	return button


func _on_close_pressed() -> void:
	if _phase not in [Phase.WORLD, Phase.BIOME]:
		return
	if _waystone_mode:
		_close_waystones()
	else:
		_close()


## Zooming only means something once the rooms of an island are on screen.
func _refresh_touch_buttons() -> void:
	_touch_back.visible = TOUCH_UI.enabled()
	_close_button.visible = TOUCH_UI.enabled()
	# The hint line stays centred and stops short of the Back button in the corner.
	var gap := _hint_margin + (-_touch_back.offset_left if TOUCH_UI.enabled() else 0.0)
	_hint.offset_left = gap
	_hint.offset_right = -gap
	for button in _zoom_buttons:
		button.visible = TOUCH_UI.enabled() and _canvas.is_room_layer_shown()


# Unhandled, like the pause menu: panels that consume a key first keep it.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if _waystone_mode:
		if _handle_waystone_input(event):
			get_viewport().set_input_as_handled()
		return
	match _phase:
		Phase.CLOSED:
			if event.is_action_pressed(TOGGLE_ACTION) and _open():
				get_viewport().set_input_as_handled()
		Phase.WORLD, Phase.BIOME:
			if _handle_open_input(event):
				get_viewport().set_input_as_handled()
		_:
			# Opening, zooming or closing: swallow map keys so they cannot stack up.
			if event.is_action_pressed(TOGGLE_ACTION) or event.is_action_pressed(CANCEL_ACTION):
				get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if _waystone_mode and _phase != Phase.CLOSED and event is InputEventKey:
		var key := event as InputEventKey
		if key.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			if key.pressed and not key.echo:
				_close_waystones()


func _exit_tree() -> void:
	_kill_tweens()
	if _phase == Phase.CLOSED:
		return
	if _waystone_mode:
		return
	Input.mouse_mode = _previous_mouse_mode
	get_node("/root/GameManager").exit_world_map()


func is_open() -> bool:
	return _phase != Phase.CLOSED


## Refreshes chart visibility after editor tools change the session's map override.
func refresh_progress() -> void:
	var manager := get_node("/root/GameManager")
	_canvas.show_progress(manager.map_progress, _unlocked_biomes(manager))
	if _phase == Phase.WORLD:
		if _waystone_mode:
			_show_waystone_status(_canvas.waystone_focus)
		else:
			_show_world_header()


func open_for_waystones(
	waystones: Array[BuildingDefinition],
	routes: Array[BuildingDefinition],
	origin: BuildingDefinition
) -> void:
	_waystone_mode = true
	_waystones = waystones
	_waystone_origin = origin.flag
	var manager := get_node("/root/GameManager")
	_canvas.show_progress(manager.map_progress, _unlocked_biomes(manager))
	_canvas.zoom_index = WorldMapCanvas.NO_BIOME
	_canvas.zoom_progress = 0.0
	_canvas.configure_waystones(waystones, routes, origin.flag)
	_objective_note.hide()
	_title.text = TEXT.text("Choose a waystone")
	_title.add_theme_font_size_override("font_size", WAYSTONE_TITLE_FONT_SIZE)
	(_title.get_parent() as VBoxContainer).add_theme_constant_override(
		"separation", WAYSTONE_HEADER_GAP_PIXELS
	)
	_hint.show_waystones()
	_show_waystone_status(_canvas.waystone_focus)
	_play_open_animation(Phase.WORLD)


func update_waystone_routes(routes: Array[BuildingDefinition], checking: bool) -> void:
	_waystones = routes
	_canvas.configure_waystones(routes, routes, _waystone_origin)
	if _phase in [Phase.BIOME, Phase.ZOOMING]:
		_canvas.waystone_focus = -1
		for index in range(routes.size()):
			if _canvas.get_waystone_biome_index(index) == _canvas.zoom_index:
				_canvas.waystone_focus = index
				break
	if checking:
		_subtitle.text = TEXT.text("Checking destinations...")
	else:
		_show_waystone_status(_canvas.waystone_focus)


func show_waystone_failure() -> void:
	_subtitle.text = TEXT.text("GAME_TEXT_0813")


func _handle_waystone_input(event: InputEvent) -> bool:
	if event.is_action_pressed(TOGGLE_ACTION):
		_close_waystones()
		return true
	if _phase not in [Phase.WORLD, Phase.BIOME]:
		return event.is_action_pressed(CANCEL_ACTION) or _is_waystone_confirm(event)
	if event.is_action_pressed(CANCEL_ACTION):
		_go_back()
		return true
	if _is_waystone_confirm(event):
		if _phase == Phase.WORLD:
			_enter_waystone_biome(_canvas.get_waystone_biome_index(_canvas.waystone_focus))
		else:
			_on_waystone_pressed(_canvas.waystone_focus)
		return true
	for action: StringName in NAVIGATION_ACTIONS:
		if event.is_action_pressed(action):
			_move_waystone_focus(Vector2(NAVIGATION_ACTIONS[action]))
			return true
	return false


func _is_waystone_confirm(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.is_pressed():
		return false
	var key := event as InputEventKey
	return key.keycode in [KEY_ENTER, KEY_KP_ENTER]


func _move_waystone_focus(direction: Vector2) -> void:
	var current := _canvas.waystone_focus
	if current < 0 or current >= _waystones.size():
		return
	var from := _canvas.get_waystone_position(current)
	var best := -1
	var best_cost := INF
	for i: int in range(_waystones.size()):
		if i == current or not _canvas.is_waystone_visible(i):
			continue
		var offset := _canvas.get_waystone_position(i) - from
		var forward := offset.dot(direction)
		if forward <= 0.0:
			continue
		var sideways := absf(offset.cross(direction))
		var cost := forward + sideways * SIDEWAYS_COST_WEIGHT
		if cost < best_cost:
			best_cost = cost
			best = i
	if best >= 0:
		_canvas.waystone_focus = best
		_show_waystone_status(best)
		_audio.play_menu_cue(_audio.MenuCue.FOCUS)


func _on_waystone_hovered(index: int) -> void:
	if _waystone_mode:
		_show_waystone_status(index)


func _on_waystone_pressed(index: int) -> void:
	if not _waystone_mode or _phase != Phase.BIOME or index < 0 or index >= _waystones.size():
		return
	if not _canvas.is_waystone_available(index):
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		_show_waystone_status(index)
		return
	var destination := _waystones[index]
	_play_close_animation(_finish_waystone_selection.bind(destination))


func _finish_waystone_selection(destination: BuildingDefinition) -> void:
	_phase = Phase.CLOSED
	_root.hide()
	waystone_selected.emit(destination)


func _show_waystone_status(index: int) -> void:
	if index < 0 or index >= _waystones.size():
		_subtitle.text = TEXT.text("No destinations available")
		return
	var status := "Unavailable"
	if _waystones[index].flag == _waystone_origin:
		status = "Current waystone"
	elif _canvas.is_waystone_available(index):
		status = "Ready to travel"
	_subtitle.text = "%s — %s" % [TEXT.text(_waystones[index].title), TEXT.text(status)]


func _close_waystones() -> void:
	if _phase in [Phase.CLOSED, Phase.CLOSING]:
		return
	_play_close_animation(_finish_waystone_close)


func _finish_waystone_close() -> void:
	_phase = Phase.CLOSED
	_root.hide()
	waystone_closed.emit()


## Opens the chart, dives into the room's biome and rings the room.
func show_room(scene_path: String) -> bool:
	if _phase != Phase.CLOSED or not _open(false):
		return false
	for index in _canvas.world_map.biomes.size():
		if _canvas.world_map.biomes[index].find_room(scene_path) != null:
			_canvas.highlight_room = scene_path
			_tween.chain().tween_callback(_enter_biome.bind(index))
			break
	return true


func _handle_open_input(event: InputEvent) -> bool:
	if event.is_action_pressed(TOGGLE_ACTION):
		_close()
		return true
	if event.is_action_pressed(CANCEL_ACTION):
		_go_back()
		return true
	if _phase != Phase.WORLD:
		return false
	if event.is_action_pressed(ACCEPT_ACTION):
		_enter_biome(_canvas.focused_index)
		return true
	for action: StringName in NAVIGATION_ACTIONS:
		if event.is_action_pressed(action):
			_move_focus(NAVIGATION_ACTIONS[action])
			return true
	return false


func _open(restore_last_view: bool = true) -> bool:
	var player := get_parent() as Player
	if player != null and (player.dead or player.is_gameplay_input_blocked()):
		return false
	var manager := get_node("/root/GameManager")
	if _canvas.world_map == null or not manager.enter_world_map():
		return false
	_previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_objective_note.refresh()
	refresh_progress()
	_canvas.focused_index = _initial_focus()
	var remembered_index := WorldMapCanvas.NO_BIOME
	if restore_last_view and not manager.last_world_map_biome_id.is_empty():
		var remembered_biome := _canvas.world_map.find_biome(manager.last_world_map_biome_id)
		remembered_index = _canvas.world_map.biomes.find(remembered_biome)
		if remembered_index != WorldMapCanvas.NO_BIOME:
			var status := _canvas.get_status(remembered_index)
			if status in [BiomeMapData.Status.UNCHARTED, BiomeMapData.Status.LOCKED]:
				remembered_index = WorldMapCanvas.NO_BIOME
	_canvas.zoom_index = remembered_index
	_canvas.zoom_progress = 1.0 if remembered_index != WorldMapCanvas.NO_BIOME else 0.0
	if remembered_index != WorldMapCanvas.NO_BIOME:
		_canvas.focused_index = remembered_index
		_show_biome_header(remembered_index)
	else:
		_show_world_header()

	var arrival := Phase.BIOME if remembered_index != WorldMapCanvas.NO_BIOME else Phase.WORLD
	_play_open_animation(arrival)
	return true


func _play_open_animation(arrival: Phase) -> void:
	_audio.play_ui(OPEN_SOUND, PAPER_VOLUME_DB)
	_phase = Phase.OPENING
	_root.show()
	_set_ink_progress(INK_HIDDEN)
	_content.modulate.a = 0.0
	_kill_tweens()
	_tween = _create_tween()
	var ink := _tween.tween_method(_set_ink_progress, INK_HIDDEN, INK_SHOWN, ink_open_seconds)
	ink.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_content, "modulate:a", 1.0, content_fade_seconds)
	_tween.chain().tween_callback(_set_phase.bind(arrival))


func _close() -> void:
	var manager := get_node("/root/GameManager")
	manager.last_world_map_biome_id = (
		_canvas.world_map.biomes[_canvas.zoom_index].biome_id if _phase == Phase.BIOME else &""
	)
	_play_close_animation(_finish_close)


func _play_close_animation(on_finished: Callable) -> void:
	_phase = Phase.CLOSING
	_audio.play_ui(CLOSE_SOUND, PAPER_VOLUME_DB)
	_kill_tweens()
	_tween = _create_tween()
	var ink := _tween.tween_method(
		_set_ink_progress, _ink_progress(), INK_HIDDEN, ink_close_seconds
	)
	ink.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_content, "modulate:a", 0.0, content_fade_seconds)
	_tween.chain().tween_callback(on_finished)


func _finish_close() -> void:
	_root.hide()
	_canvas.highlight_room = ""
	_phase = Phase.CLOSED
	Input.mouse_mode = _previous_mouse_mode
	get_node("/root/GameManager").exit_world_map()


## Esc and right click step back one layer: rooms -> world -> closed.
func _go_back() -> void:
	if _waystone_mode:
		if _phase == Phase.BIOME:
			_audio.play_menu_cue(_audio.MenuCue.BACK)
			_zoom_to(0.0, Phase.WORLD)
			_title.text = TEXT.text("Choose a waystone")
			_hint.show_waystones()
			_show_waystone_status(_canvas.waystone_focus)
		elif _phase == Phase.WORLD:
			_close_waystones()
		return
	match _phase:
		Phase.BIOME:
			_audio.play_menu_cue(_audio.MenuCue.BACK)
			_zoom_to(0.0, Phase.WORLD)
			_show_world_header()
		Phase.WORLD:
			_close()


func _enter_waystone_biome(index: int) -> void:
	if index < 0 or index >= _canvas.world_map.biomes.size():
		return
	var biome := _canvas.world_map.biomes[index]
	if biome.rooms.is_empty():
		_audio.play_menu_cue(_audio.MenuCue.ERROR)
		return
	if _canvas.get_status(index) in [BiomeMapData.Status.UNCHARTED, BiomeMapData.Status.LOCKED]:
		_shake_denied()
		return
	_canvas.focused_index = index
	_canvas.zoom_index = index
	if _canvas.get_waystone_biome_index(_canvas.waystone_focus) != index:
		_canvas.waystone_focus = -1
		for i: int in range(_waystones.size()):
			if _canvas.get_waystone_biome_index(i) == index:
				_canvas.waystone_focus = i
				break
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_zoom_to(1.0, Phase.BIOME)
	_title.text = TEXT.text(biome.display_name)
	_show_waystone_status(_canvas.waystone_focus)
	_hint.show_waystone_biome()


func _enter_biome(index: int) -> void:
	if index == WorldMapCanvas.NO_BIOME:
		return
	var status := _canvas.get_status(index)
	if status in [BiomeMapData.Status.UNCHARTED, BiomeMapData.Status.LOCKED]:
		_shake_denied()
		return
	_canvas.focused_index = index
	_canvas.zoom_index = index
	_audio.play_menu_cue(_audio.MenuCue.CONFIRM)
	_zoom_to(1.0, Phase.BIOME)
	_show_biome_header(index)


func _zoom_to(target: float, arrival: Phase) -> void:
	_phase = Phase.ZOOMING
	_kill_tweens()
	_tween = _create_tween()
	var zoom := _tween.tween_property(_canvas, "zoom_progress", target, zoom_seconds)
	zoom.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.chain().tween_callback(_set_phase.bind(arrival))


## Picks the closest biome whose island lies in `direction` from the focused one.
func _move_focus(direction: Vector2i) -> void:
	if _canvas.focused_index == WorldMapCanvas.NO_BIOME:
		return
	var biomes := _canvas.world_map.biomes
	var from := biomes[_canvas.focused_index].world_cell
	var best := WorldMapCanvas.NO_BIOME
	var best_cost := INF
	for index in biomes.size():
		var offset := biomes[index].world_cell - from
		var forward := offset.x * direction.x + offset.y * direction.y
		if forward <= 0:
			continue
		var sideways := absi(offset.x * direction.y) + absi(offset.y * direction.x)
		var cost := float(forward + sideways * SIDEWAYS_COST_WEIGHT)
		if cost < best_cost:
			best_cost = cost
			best = index
	if best != WorldMapCanvas.NO_BIOME:
		_focus(best)


func _focus(index: int) -> void:
	if index == _canvas.focused_index:
		return
	_canvas.focused_index = index
	_audio.play_menu_cue(_audio.MenuCue.FOCUS)
	InventoryMenuFx.pop(_title)
	_show_world_header()


func _on_biome_hovered(index: int) -> void:
	if _phase == Phase.WORLD:
		_focus(index)


func _on_biome_pressed(index: int) -> void:
	if _phase == Phase.WORLD:
		if _waystone_mode:
			_enter_waystone_biome(index)
		else:
			_enter_biome(index)


func _show_world_header() -> void:
	_title.text = TEXT.text(WORLD_TITLE)
	_subtitle.text = ""
	_hint.show_world()


func _show_biome_header(index: int) -> void:
	_title.text = _canvas.world_map.biomes[index].display_name
	_subtitle.text = ""
	_hint.show_biome()


func _initial_focus() -> int:
	var current := _canvas.get_current_biome_index()
	if current != WorldMapCanvas.NO_BIOME:
		return current
	return 0 if not _canvas.world_map.biomes.is_empty() else WorldMapCanvas.NO_BIOME


func _unlocked_biomes(manager: Node) -> Dictionary[StringName, bool]:
	var unlocked: Dictionary[StringName, bool] = {}
	for biome: BiomeMapData in _canvas.world_map.biomes:
		unlocked[biome.biome_id] = (
			(OS.is_debug_build() and manager.map_progress.debug_all_rooms_revealed)
			or biome.unlock_flag.is_empty()
			or manager.has_story_flag(biome.unlock_flag)
		)
	return unlocked


## A locked or uncharted island shakes its head instead of opening.
func _shake_denied() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		return
	_audio.play_menu_cue(_audio.MenuCue.ERROR)
	_shake_tween = _create_tween()
	_shake_tween.tween_method(_apply_shake, 0.0, 1.0, denied_shake_seconds)


func _apply_shake(progress: float) -> void:
	var wave := sin(progress * TAU * DENIED_SHAKE_COUNT)
	_canvas.shake_offset_pixels = wave * denied_shake_pixels * (1.0 - progress)


func _set_phase(phase: Phase) -> void:
	_phase = phase


func _create_tween() -> Tween:
	var tween := create_tween().set_parallel()
	tween.set_ignore_time_scale(true)
	return tween


func _set_ink_progress(progress: float) -> void:
	(_background.material as ShaderMaterial).set_shader_parameter(INK_PROGRESS_PARAM, progress)


func _ink_progress() -> float:
	return float((_background.material as ShaderMaterial).get_shader_parameter(INK_PROGRESS_PARAM))


func _kill_tweens() -> void:
	for tween: Tween in [_tween, _shake_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	_tween = null
	_shake_tween = null
	_canvas.shake_offset_pixels = 0.0
