class_name RadialWheel
extends Control
## Ring of slots picked with the mouse: layout, drawing, hover and the cursor while it is open.
## A wheel adds its slots to `_slots` and overrides `_refresh_slots` to show their state.

const NOTHING_HOVERED := -1
const SECTOR_START_ANGLE := -PI * 0.5
const FULL_TURN := TAU
const HOVER_SCALE := 1.12
const HOVER_SECONDS := 0.1
const HINT_BACKING_CORNER_PIXELS := 8
const HINT_BACKING_PADDING_PIXELS := Vector2(18.0, 6.0)

@export_range(100.0, 240.0, 1.0) var outer_radius: float = 212.0
@export_range(40.0, 100.0, 1.0) var inner_radius: float = 80.0
@export_group("Wheel Layout")
@export var slot_half_size := Vector2(36.0, 42.0)
@export_range(100.0, 160.0, 1.0) var center_content_width := 136.0
@export var title_offset := Vector2(-180.0, -50.0)
@export var hint_offset := Vector2(-260.0, 28.0)
@export_range(0.0, 100.0, 1.0) var outer_hit_padding := 60.0
@export_range(0.0, 0.2, 0.005) var sector_gap_radians := 0.025
@export_range(0.0, 20.0, 1.0) var inner_circle_inset := 5.0
@export_range(8, 48, 1) var sector_segment_count := 24
@export_group("Wheel Colors")
@export var overlay_color := Color(0.06, 0.035, 0.045, 0.6)
@export var center_color := Color(0.17, 0.12, 0.15, 0.98)
@export var selected_sector_color := Color(0.32, 0.13, 0.18, 0.98)
@export var idle_sector_color := Color(0.1, 0.07, 0.09, 0.96)
@export var selected_rim_color := Color(0.98, 0.93, 0.86)
@export var idle_rim_color := Color(0.77, 0.61, 0.53, 0.7)
@export_range(0.5, 8.0, 0.5) var selected_rim_width := 2.0
@export_range(0.5, 8.0, 0.5) var idle_rim_width := 1.0

var _slots: Array[Control] = []
var _hovered: int = NOTHING_HOVERED
var _hover_tween: Tween
var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _previous_mouse_position: Vector2

@onready var _center_content: VBoxContainer = $CenterContent
@onready var _center_name: Label = $CenterContent/CenterName
@onready var _title: Label = $Title
@onready var _hint: RichTextLabel = $Hint
@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	hide()
	resized.connect(_layout_slots)
	_center_content.resized.connect(_position_center_content)
	# The first visible sort resolves wrapped labels measured while the wheel was hidden.
	# Release the stale tall size before recentering the actual content.
	_center_content.minimum_size_changed.connect(_center_content.reset_size.call_deferred)
	_hint.add_theme_color_override("default_color", get_theme_color("font_color", "BodyLabel"))


func _draw() -> void:
	var center := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), overlay_color)
	_draw_hint_backing()
	draw_circle(center, inner_radius - inner_circle_inset, center_color)
	for index in _slots.size():
		var angle := SECTOR_START_ANGLE + index * FULL_TURN / _slots.size()
		var half_angle := PI / _slots.size() - sector_gap_radians
		var polygon: PackedVector2Array = []
		for step in range(sector_segment_count + 1):
			var phase := lerpf(
				angle - half_angle, angle + half_angle, float(step) / sector_segment_count
			)
			polygon.append(center + Vector2.from_angle(phase) * outer_radius)
		for step in range(sector_segment_count, -1, -1):
			var phase := lerpf(
				angle - half_angle, angle + half_angle, float(step) / sector_segment_count
			)
			polygon.append(center + Vector2.from_angle(phase) * inner_radius)
		var selected: bool = index == _hovered
		var fill := selected_sector_color if selected else idle_sector_color
		draw_colored_polygon(polygon, fill)
		polygon.append(polygon[0])
		var rim := selected_rim_color if selected else idle_rim_color
		draw_polyline(polygon, rim, selected_rim_width if selected else idle_rim_width, true)


## Virtual: update every slot and the centre text for the hovered index, then redraw.
func _refresh_slots() -> void:
	pass


## Keeps the key hints readable over a loot or quest notice underneath the wheel.
func _draw_hint_backing() -> void:
	var text_size := Vector2(_hint.get_content_width(), _hint.get_content_height())
	if text_size.x <= 0.0:
		return
	var origin := _hint.position + Vector2((_hint.size.x - text_size.x) * 0.5, 0.0)
	var backing := StyleBoxFlat.new()
	backing.bg_color = center_color
	backing.set_corner_radius_all(HINT_BACKING_CORNER_PIXELS)
	var padding := HINT_BACKING_PADDING_PIXELS
	draw_style_box(backing, Rect2(origin - padding, text_size + padding * 2.0))


func _show_wheel() -> void:
	_audio.play_menu_cue(_audio.MenuCue.WHEEL_OPEN)
	_hovered = NOTHING_HOVERED
	if _uses_pointer():
		_previous_mouse_mode = Input.mouse_mode
		_previous_mouse_position = get_viewport().get_mouse_position()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(size * 0.5)
	_refresh_slots()
	_layout_slots()
	show()
	# The hint measures its text once shown; the backing follows on the next frame.
	queue_redraw.call_deferred()


func _hide_wheel() -> void:
	_reset_hover_scale()
	if visible and _uses_pointer():
		Input.mouse_mode = _previous_mouse_mode
		get_viewport().warp_mouse(_previous_mouse_position)
	hide()


## Virtual: false while something other than the mouse picks, so the cursor is left alone.
func _uses_pointer() -> bool:
	return true


func _update_hover() -> void:
	_update_hover_at(get_local_mouse_position())


func _update_hover_at(point: Vector2) -> void:
	var offset := point - size * 0.5
	var distance := offset.length()
	var next := NOTHING_HOVERED
	if (
		distance >= inner_radius
		and distance <= outer_radius + outer_hit_padding
		and not _slots.is_empty()
	):
		var step := FULL_TURN / _slots.size()
		next = posmod(floori((offset.angle() + PI * 0.5 + step * 0.5) / step), _slots.size())
	if next == _hovered:
		return
	_hovered = next
	_reset_hover_scale()
	if _hovered != NOTHING_HOVERED:
		_audio.play_menu_cue(_audio.MenuCue.WHEEL_TICK)
		var slot := _slots[_hovered]
		slot.pivot_offset = slot.size * 0.5
		_hover_tween = create_tween().set_ignore_time_scale(true)
		_hover_tween.tween_property(slot, "scale", Vector2.ONE * HOVER_SCALE, HOVER_SECONDS)
	_refresh_slots()


func _reset_hover_scale() -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	for slot in _slots:
		slot.scale = Vector2.ONE


func _layout_slots() -> void:
	var center := size * 0.5
	for index in _slots.size():
		var angle := SECTOR_START_ANGLE + index * FULL_TURN / _slots.size()
		var radius := (outer_radius + inner_radius) * 0.5
		_slots[index].position = center + Vector2.from_angle(angle) * radius - slot_half_size
	_center_content.custom_minimum_size.x = center_content_width
	_center_content.reset_size()
	_position_center_content()
	_title.position = center + title_offset + Vector2(0.0, -outer_radius)
	_hint.position = center + hint_offset + Vector2(0.0, outer_radius)
	queue_redraw()


func _position_center_content() -> void:
	_center_content.position = (size - _center_content.size) * 0.5
