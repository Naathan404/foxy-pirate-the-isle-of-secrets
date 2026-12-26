extends CanvasLayer
## A title card across the upper screen: a dark band, gold rules opening from a diamond, a
## title that settles into place and a smaller line under it. It fades and frees itself.
## Banners of the same room queue up instead of overlapping.

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const GROUP := &"room_banner"
const SOUND_BUS := &"UI"
const SOUND_VOLUME_DB := -9.0
## Above the HUD and Pico's tutorial (12), below Inventory (15).
const LAYER := 13
const TITLE_FONT_SIZE := 40
const SUBTITLE_FONT_SIZE := 17
const OUTLINE_PIXELS := 7
## Share of the screen height where the middle of the card sits.
const CENTER_HEIGHT_RATIO := 0.14
const BAND_HEIGHT_PIXELS := 104.0
const RULE_HALF_WIDTH_PIXELS := 230.0
const RULE_OFFSET_PIXELS := 37.0
const DIAMOND_PIXELS := 6.0
const ENTER_SECONDS := 0.55
const HOLD_SECONDS := 2.4
const LEAVE_SECONDS := 0.6
const TITLE_START_SCALE := 1.35
const SUBTITLE_RISE_PIXELS := 9.0
const SPARK_COUNT := 36
const SPARK_SECONDS := 1.3
const INK := Color(0.07, 0.04, 0.05, 1.0)

var title := ""
var subtitle := ""
var accent := Color(1.0, 0.78, 0.32)
## A victory card adds rising sparks and its own chime.
var celebrates := false

var _card: Control
var _title: Label
var _subtitle: Label
var _opening := 0.0


## Shows a card under `host`; it waits for a card already on screen to leave first.
static func announce(
	host: Node, card_title: String, card_subtitle: String, card_accent: Color, victory: bool = false
) -> CanvasLayer:
	if not is_instance_valid(host) or not host.is_inside_tree() or card_title.is_empty():
		return null
	var banner := (load("res://ui/room_banner/room_banner.gd") as GDScript).new() as CanvasLayer
	banner.title = card_title
	banner.subtitle = card_subtitle
	banner.accent = card_accent
	banner.celebrates = victory
	banner.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(banner)
	return banner


## The lettering of a card title, for the loading screen to draw: a letter is otherwise
## rasterised at this size, with its outline, in the frame that first shows it.
static func build_warmup_label(card_title: String) -> Label:
	return _make_label(card_title, UI_FONTS.TITLE, TITLE_FONT_SIZE, INK)


static func _make_label(text: String, font: Font, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", OUTLINE_PIXELS)
	return label


func _ready() -> void:
	layer = LAYER
	visible = false
	var ahead: Array[Node] = get_tree().get_nodes_in_group(GROUP)
	add_to_group(GROUP)
	if not ahead.is_empty():
		await ahead.back().tree_exited
		if not is_inside_tree():
			return
	_build()
	visible = true
	_play()


func _build() -> void:
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.draw.connect(_draw_card)
	_title = _label(title, UI_FONTS.TITLE, TITLE_FONT_SIZE, accent.lightened(0.45))
	_subtitle = _label(subtitle, UI_FONTS.BODY, SUBTITLE_FONT_SIZE, Color(0.96, 0.9, 0.8))
	var sound := AudioStreamPlayer.new()
	sound.stream = UI_SOUNDS.CHARM_REVEAL if celebrates else UI_SOUNDS.CHARM_AWAKEN
	sound.bus = SOUND_BUS
	sound.volume_db = SOUND_VOLUME_DB
	add_child(sound)
	sound.play()


func _label(text: String, font: Font, font_size: int, color: Color) -> Label:
	var label := _make_label(text, font, font_size, color)
	label.modulate.a = 0.0
	_card.add_child(label)
	return label


func _play() -> void:
	var size := _card.get_viewport_rect().size
	var middle := size.y * CENTER_HEIGHT_RATIO
	_title.size = Vector2(size.x, _title.get_minimum_size().y)
	_title.position = Vector2(0.0, middle - _title.size.y * 0.62)
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * TITLE_START_SCALE
	_subtitle.size = Vector2(size.x, _subtitle.get_minimum_size().y)
	var subtitle_y := middle + RULE_OFFSET_PIXELS - _subtitle.size.y - 5.0
	_subtitle.position = Vector2(0.0, subtitle_y + SUBTITLE_RISE_PIXELS)
	if celebrates:
		_burst(Vector2(size.x * 0.5, middle))

	var enter := create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	enter.tween_method(_set_opening, 0.0, 1.0, ENTER_SECONDS).set_trans(Tween.TRANS_CUBIC)
	enter.tween_property(_title, "modulate:a", 1.0, ENTER_SECONDS * 0.6)
	var settle := enter.tween_property(_title, "scale", Vector2.ONE, ENTER_SECONDS)
	settle.set_trans(Tween.TRANS_BACK)
	var delay := ENTER_SECONDS * 0.55
	enter.tween_property(_subtitle, "modulate:a", 1.0, ENTER_SECONDS).set_delay(delay)
	enter.tween_property(_subtitle, "position:y", subtitle_y, ENTER_SECONDS).set_delay(delay)

	var leave := create_tween()
	leave.tween_interval(ENTER_SECONDS + HOLD_SECONDS)
	leave.tween_property(_card, "modulate:a", 0.0, LEAVE_SECONDS)
	leave.tween_callback(queue_free)


func _set_opening(value: float) -> void:
	_opening = value
	_card.queue_redraw()


func _draw_card() -> void:
	var size := _card.size
	var middle := size.y * CENTER_HEIGHT_RATIO
	var center_x := size.x * 0.5
	# The band is solid in the middle and dissolves towards both screen edges.
	var top := middle - BAND_HEIGHT_PIXELS * 0.5
	var bottom := middle + BAND_HEIGHT_PIXELS * 0.5
	var solid := Color(INK, 0.72 * _opening)
	var clear := Color(INK, 0.0)
	for edge_x: float in [0.0, size.x]:
		(
			_card
			. draw_polygon(
				PackedVector2Array(
					[
						Vector2(edge_x, top),
						Vector2(center_x, top),
						Vector2(center_x, bottom),
						Vector2(edge_x, bottom),
					]
				),
				PackedColorArray([clear, solid, solid, clear])
			)
		)
	var half := RULE_HALF_WIDTH_PIXELS * _opening
	for offset: float in [-RULE_OFFSET_PIXELS, RULE_OFFSET_PIXELS]:
		var y := middle + offset
		for direction: float in [-1.0, 1.0]:
			_card.draw_polyline_colors(
				PackedVector2Array([Vector2(center_x, y), Vector2(center_x + half * direction, y)]),
				PackedColorArray([Color(accent, _opening), Color(accent, 0.0)]),
				2.0,
				true
			)
		_draw_diamond(Vector2(center_x, y), DIAMOND_PIXELS * _opening)


func _draw_diamond(at: Vector2, radius: float) -> void:
	if radius < 1.0:
		return
	var points := PackedVector2Array(
		[
			at + Vector2(0.0, -radius),
			at + Vector2(radius * 1.5, 0.0),
			at + Vector2(0.0, radius),
			at + Vector2(-radius * 1.5, 0.0),
		]
	)
	_card.draw_colored_polygon(points, accent)
	points.append(points[0])
	_card.draw_polyline(points, INK, 2.0, true)


func _burst(at: Vector2) -> void:
	var sparks := CPUParticles2D.new()
	sparks.position = at
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = SPARK_COUNT
	sparks.lifetime = SPARK_SECONDS
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(RULE_HALF_WIDTH_PIXELS * 0.7, 20.0)
	sparks.direction = Vector2.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = 90.0
	sparks.initial_velocity_max = 300.0
	sparks.gravity = Vector2(0.0, 260.0)
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 6.0
	var fade := Gradient.new()
	fade.set_color(0, accent.lightened(0.5))
	fade.set_color(1, Color(accent, 0.0))
	sparks.color_ramp = fade
	_card.add_child(sparks)
	sparks.emitting = true
