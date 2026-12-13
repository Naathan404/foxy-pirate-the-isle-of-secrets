extends CanvasLayer
## A device-level counter that stays available in menus, pause and scene transitions.

const BODY_FONT := preload("res://dialog/ui/dialogue_body_font.tres")
const DISPLAY_LAYER := 129
const UPDATE_INTERVAL_SECONDS := 0.5
const FONT_SIZE := 20
const EDGE_MARGIN_PIXELS := 12.0
const COUNTER_WIDTH_PIXELS := 116.0
const COUNTER_HEIGHT_PIXELS := 32.0
const BACKGROUND_COLOR := Color(0.06, 0.04, 0.05, 0.8)

var _label: Label
var _elapsed_seconds := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = DISPLAY_LAYER
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", BODY_FONT)
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", Color.WHITE)
	var background := StyleBoxFlat.new()
	background.bg_color = BACKGROUND_COLOR
	background.set_content_margin_all(6.0)
	background.set_corner_radius_all(4)
	_label.add_theme_stylebox_override("normal", background)
	add_child(_label)
	_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_label.offset_left = -EDGE_MARGIN_PIXELS - COUNTER_WIDTH_PIXELS
	_label.offset_right = -EDGE_MARGIN_PIXELS
	_label.offset_top = EDGE_MARGIN_PIXELS
	_label.offset_bottom = EDGE_MARGIN_PIXELS + COUNTER_HEIGHT_PIXELS
	get_parent().fps_visibility_changed.connect(_set_enabled)
	_set_enabled(get_parent().show_fps)


func _process(delta: float) -> void:
	_elapsed_seconds += delta
	if _elapsed_seconds >= UPDATE_INTERVAL_SECONDS:
		_elapsed_seconds = 0.0
		_update_counter()


func _set_enabled(enabled: bool) -> void:
	visible = enabled
	set_process(enabled)
	_elapsed_seconds = 0.0
	if enabled:
		_update_counter()


func _update_counter() -> void:
	# FPS is the same standard abbreviation in both supported languages.
	_label.text = "%d FPS" % Engine.get_frames_per_second()
