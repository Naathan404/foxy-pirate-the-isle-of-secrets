@tool
extends Node3D
## Ancient glyphs belong to the artwork; readable directions appear on a paper card above it
## near Foxy. Visual only: signs never obstruct walking, attacks or scene entrances.

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const UI_STYLES := preload("res://ui/shared/ui_styles.gd")
const SINGLE_BOARD := preload("res://assets/sprites/biomes/hub/signs/wood_sign_single.png")
const DOUBLE_BOARD := preload("res://assets/sprites/biomes/hub/signs/wood_sign_double.png")
const ARROW_TEXTURE := preload("res://assets/ui/tutorial/guide_arrow_down.png")
## Square around the arrow inside its padded image, so it turns about its own middle.
const ARROW_REGION := Rect2(88.0, 109.0, 1074.0, 1074.0)
## Clockwise turn of the downward arrow for each direction mark that may end a line.
const ARROW_DEGREES: Dictionary[String, float] = {
	"↓": 0.0,
	"↙": 45.0,
	"←": 90.0,
	"↖": 135.0,
	"↑": 180.0,
	"↗": 225.0,
	"→": 270.0,
	"↘": 315.0,
}
const FOOT_PADDING_RATIO := 0.035
const LETTER_COLOR := Color("ffe8bd")
const FONT_SIZE := 23
const ARROW_PIXELS := 26.0
const ROW_GAP_PIXELS := 4
const ARROW_GAP_PIXELS := 10
const PADDING_PIXELS := Vector2(28.0, 12.0)
const SCREEN_MARGIN_PIXELS := 12.0
const RISE_PIXELS := 8.0
## Same layer as interaction prompts: above the world, below the HUD.
const CARD_LAYER := 1

@export var primary_text: String = "Destination →":
	set(value):
		primary_text = value
		_refresh()
@export var secondary_text: String = "":
	set(value):
		secondary_text = value
		_refresh()
@export_range(2.0, 6.0, 0.1, "suffix:m") var height_meters: float = 3.5:
	set(value):
		height_meters = value
		_refresh()
@export_range(2.0, 20.0, 0.5, "suffix:m") var show_radius_meters: float = 8.0
## A wider exit threshold prevents flickering when Foxy walks along the boundary.
@export_range(0.0, 4.0, 0.1, "suffix:m") var hide_margin_meters: float = 1.5
@export_range(0.05, 1.0, 0.05, "suffix:s") var hint_fade_seconds: float = 0.2
@export_range(0.0, 60.0, 1.0, "suffix:px") var hint_gap_pixels: float = 6.0

var _player: Player
var _hint_active := false
var _hint_alpha := 0.0
var _card: PanelContainer

@onready var _visual: Node3D = $Visual
@onready var _sprite: Sprite3D = $Visual/Sprite3D


func _ready() -> void:
	process_priority = 150
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(camera):
		_visual.global_basis = camera.global_basis.orthonormalized()
	if Engine.is_editor_hint():
		return
	if not is_instance_valid(_player):
		var manager := get_node_or_null("/root/GameManager")
		_player = manager.get("player") as Player if manager != null else null
	_hint_active = _is_player_reading()
	var target_alpha := 1.0 if _hint_active else 0.0
	_hint_alpha = move_toward(_hint_alpha, target_alpha, delta / hint_fade_seconds)
	if _hint_alpha > 0.0 and _card == null:
		_card = _build_card()
	if _card != null:
		_place_card(camera)


# Menus, dialogue and cutscenes block Foxy's input; the card steps aside for them.
func _is_player_reading() -> bool:
	if not is_instance_valid(_player) or _player.is_gameplay_input_blocked():
		return false
	var offset := _player.global_position - global_position
	offset.y = 0.0
	var radius := show_radius_meters + (hide_margin_meters if _hint_active else 0.0)
	return offset.length_squared() <= radius * radius


# Sits above the top of the board, eases up while fading in and stays on screen.
func _place_card(camera: Camera3D) -> void:
	var top := _visual.global_transform * Vector3(0.0, height_meters, 0.0)
	var shown := (
		_hint_alpha > 0.0 and is_instance_valid(camera) and not camera.is_position_behind(top)
	)
	var anchor := camera.unproject_position(top) if shown else Vector2.ZERO
	var screen := get_viewport().get_visible_rect().size
	shown = shown and Rect2(Vector2.ZERO, screen).has_point(anchor)
	_card.visible = shown
	if not shown:
		return
	var position_pixels := anchor - Vector2(_card.size.x * 0.5, _card.size.y + hint_gap_pixels)
	var margin := Vector2.ONE * SCREEN_MARGIN_PIXELS
	_card.position = position_pixels.clamp(margin, (screen - _card.size - margin).max(margin))
	_card.position.y += (1.0 - _hint_alpha) * RISE_PIXELS
	_card.modulate.a = _hint_alpha


# Canvas text stays crisp and the same size at any camera zoom.
func _build_card() -> PanelContainer:
	var canvas := CanvasLayer.new()
	canvas.layer = CARD_LAYER
	add_child(canvas)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := UI_STYLES.DIALOGUE_PAPER.duplicate() as StyleBox
	paper.content_margin_left = PADDING_PIXELS.x
	paper.content_margin_right = PADDING_PIXELS.x
	paper.content_margin_top = PADDING_PIXELS.y
	paper.content_margin_bottom = PADDING_PIXELS.y
	card.add_theme_stylebox_override("panel", paper)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", ROW_GAP_PIXELS)
	card.add_child(rows)
	for line: String in [primary_text, secondary_text]:
		if not line.is_empty():
			rows.add_child(_build_row(line))
	canvas.add_child(card)
	card.reset_size()
	return card


## A line such as "Coral Valley →" becomes an arrow icon followed by the name.
func _build_row(line: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ARROW_GAP_PIXELS)
	var mark := line.right(1)
	var place := line
	if ARROW_DEGREES.has(mark):
		place = line.left(-1).strip_edges()
		row.add_child(_build_arrow(ARROW_DEGREES[mark]))
	var label := Label.new()
	label.text = tr(place)
	label.add_theme_font_override("font", UI_FONTS.BODY)
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", LETTER_COLOR)
	row.add_child(label)
	return row


# Containers reset their children's rotation, so the turned picture sits inside a plain slot.
func _build_arrow(degrees: float) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2.ONE * ARROW_PIXELS
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var region := AtlasTexture.new()
	region.atlas = ARROW_TEXTURE
	region.region = ARROW_REGION
	var picture := TextureRect.new()
	picture.texture = region
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.size = Vector2.ONE * ARROW_PIXELS
	picture.pivot_offset = picture.size * 0.5
	picture.rotation_degrees = degrees
	slot.add_child(picture)
	return slot


func _refresh() -> void:
	if not is_node_ready():
		return
	_sprite.texture = SINGLE_BOARD if secondary_text.is_empty() else DOUBLE_BOARD
	var texture_height := float(_sprite.texture.get_height())
	_sprite.pixel_size = height_meters / texture_height
	_sprite.offset.y = texture_height * (0.5 - FOOT_PADDING_RATIO)
	if _card != null:
		_card.get_parent().queue_free()
		_card = null
