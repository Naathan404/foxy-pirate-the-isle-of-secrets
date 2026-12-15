class_name StormPointsDisplay
extends Control
## HUD row of Storm Points for the Storm Bow, drawn in the same spot and slot style as the
## MagazineDisplay. Each earned point lights one slot with a wind curl; spending them on
## Stormstring flashes the whole row. Shown only while the Storm Bow's effect is equipped.

const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const INK := Color(0.16, 0.06, 0.08, 0.95)
const SLOT_FILL := Color(0.2, 0.1, 0.1, 0.78)
const SLOT_BORDER := Color(0.47, 0.3, 0.25, 0.95)
const STORM_CORE := Color(0.92, 1.0, 0.82)
const FULL_BORDER := Color(0.6, 0.92, 1.0)
const POP_SECONDS := 0.3
const SPEND_FLASH_SECONDS := 0.35
const FULL_PULSE_SPEED := 0.008

@export_group("Layout")
@export var slot_size := Vector2(28.0, 34.0)
@export_range(0.0, 20.0, 0.5) var slot_gap: float = 4.0
## Empty border kept between a wind icon and the edge of its slot.
@export_range(0.0, 10.0, 0.5) var slot_padding: float = 3.0
@export_range(1.0, 2.0, 0.05) var pop_scale: float = 1.45

@export_group("Art")
@export var point_texture: Texture2D = UI_ICONS.STORM_POINT_LIT
@export var empty_point_texture: Texture2D = UI_ICONS.STORM_POINT_EMPTY

var weapon_controller: WeaponController

var _effect: StormBowEffect
var _points := 0
var _max_points := 0
var _pops: Dictionary[int, float] = {}
var _spend_flash := 0.0
var _slot_style := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_slot_style.set_corner_radius_all(7)
	_slot_style.set_border_width_all(2)
	_slot_style.bg_color = SLOT_FILL
	_slot_style.shadow_color = INK
	_slot_style.shadow_size = 2
	hide()


## Player HUD wires the controller after its own ready; safe to call once.
func setup(controller: WeaponController) -> void:
	weapon_controller = controller
	if is_instance_valid(weapon_controller):
		weapon_controller.weapon_changed.connect(_on_weapon_changed)
	_on_weapon_changed.call_deferred(null)


func _process(delta: float) -> void:
	_spend_flash = maxf(0.0, _spend_flash - delta)
	for slot: int in _pops.keys():
		_pops[slot] -= delta
		if _pops[slot] <= 0.0:
			_pops.erase(slot)
	queue_redraw()


func _on_weapon_changed(_weapon: WeaponInstance) -> void:
	if is_instance_valid(_effect):
		_effect.storm_points_changed.disconnect(_on_points_changed)
	_effect = _find_effect()
	_pops.clear()
	_spend_flash = 0.0
	visible = _effect != null
	set_process(visible)
	if _effect == null:
		return
	_effect.storm_points_changed.connect(_on_points_changed)
	_max_points = _effect.max_points
	_points = _effect.points
	custom_minimum_size = Vector2(_row_width(), slot_size.y)
	size = custom_minimum_size


# The effect is a child of the controller while the Storm Bow is equipped.
func _find_effect() -> StormBowEffect:
	if not is_instance_valid(weapon_controller):
		return null
	for child in weapon_controller.get_children():
		if child is StormBowEffect and not child.is_queued_for_deletion():
			return child
	return null


func _on_points_changed(points: int) -> void:
	if points > _points:
		_pops[points - 1] = POP_SECONDS
	elif points < _points:
		_spend_flash = SPEND_FLASH_SECONDS
	_points = points


func _draw() -> void:
	if _max_points <= 0:
		return
	var full := _points >= _max_points
	var spend := _spend_flash / SPEND_FLASH_SECONDS
	for slot in _max_points:
		var rect := Rect2(_slot_position(slot), slot_size)
		_draw_slot(rect, full, spend)
		var area := rect.grow(-slot_padding)
		if slot < _points:
			var pop := float(_pops.get(slot, 0.0)) / POP_SECONDS
			_draw_wind(area, 1.0 + pop * (pop_scale - 1.0), point_texture)
		else:
			_draw_wind(area, 1.0, empty_point_texture)
			if spend > 0.0:
				_draw_wind(area, 1.0, point_texture, Color(1.0, 1.0, 1.0, spend))


func _draw_slot(rect: Rect2, full: bool, spend: float) -> void:
	var border := SLOT_BORDER
	if full:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * FULL_PULSE_SPEED)
		border = SLOT_BORDER.lerp(FULL_BORDER, 0.5 + 0.5 * pulse)
	elif spend > 0.0:
		border = SLOT_BORDER.lerp(STORM_CORE, spend)
	_slot_style.border_color = border
	draw_style_box(_slot_style, rect)


## Both states use the same square footprint and retain the texture's aspect ratio.
func _draw_wind(
	area: Rect2, scale_factor: float, texture: Texture2D, tint: Color = Color.WHITE
) -> void:
	var side := minf(area.size.x, area.size.y) * scale_factor
	var icon_size := Vector2.ONE * side
	draw_texture_rect(texture, Rect2(area.get_center() - icon_size * 0.5, icon_size), false, tint)


func _row_width() -> float:
	return _max_points * slot_size.x + (_max_points - 1) * slot_gap


func _slot_position(slot: int) -> Vector2:
	return Vector2(slot * (slot_size.x + slot_gap), 0.0)
