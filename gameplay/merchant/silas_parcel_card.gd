class_name SilasParcelCard
extends Button
## One card from a crate: face down with Silas's marks, then flipped to show what it holds.

signal flipped

const CARD_SIZE := Vector2(190, 280)
const ITEM_TEXT := preload("res://gameplay/merchant/silas_item_text.gd")
const PAPER := preload("res://assets/ui/HUD_Fox/Rewards/Reward_Card_Paper.png")
const BRUSH := preload("res://assets/ui/silas_shop/PNG/16_item_name_ink_brushstroke.png")
const GOLD := Color(0.96, 0.76, 0.38)
const PAPER_TINT := Color(1.18, 1.08, 1.14)
const CHARM_PAPER_TINT := Color(1.5, 1.28, 0.98)
const FLIP_SECONDS := 0.14
const HOVER_SCALE := 1.04
const GLOW_LAYERS := 5

var face_up := false

var _back: SilasCardBack
var _front: Control
var _glow: Control
var _reward: SilasParcels.Reward
var _weapons: WeaponController


func _init(reward: SilasParcels.Reward = null, weapons: WeaponController = null) -> void:
	_reward = reward
	_weapons = weapons
	size = CARD_SIZE
	pivot_offset = CARD_SIZE * 0.5
	flat = true
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	_glow = _make_layer(self, Rect2(Vector2.ZERO, CARD_SIZE))
	_glow.draw.connect(_draw_glow)
	_glow.modulate.a = 0.0
	_back = SilasCardBack.new()
	_back.size = CARD_SIZE
	add_child(_back)
	_front = _make_layer(self, Rect2(Vector2.ZERO, CARD_SIZE))
	_front.hide()
	if _reward != null:
		_build_front()
	pressed.connect(flip)
	mouse_entered.connect(_set_highlight.bind(true))
	mouse_exited.connect(_set_highlight.bind(false))
	focus_entered.connect(_set_highlight.bind(true))
	focus_exited.connect(_set_highlight.bind(false))


func flip() -> void:
	if face_up:
		return
	face_up = true
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(self, "scale:x", 0.0, FLIP_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_callback(_show_face)
	tween.tween_property(self, "scale:x", 1.0, FLIP_SECONDS).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: flipped.emit())


func get_reward() -> SilasParcels.Reward:
	return _reward


func _show_face() -> void:
	_back.hide()
	_front.show()
	scale.y = 1.0
	_glow.modulate.a = 1.0 if _reward.kind == SilasParcels.Kind.CHARM else 0.0


func _set_highlight(highlighted: bool) -> void:
	if face_up or disabled:
		return
	scale = Vector2.ONE * (HOVER_SCALE if highlighted else 1.0)
	_glow.modulate.a = 0.6 if highlighted else 0.0


func _build_front() -> void:
	var charm := _reward.kind == SilasParcels.Kind.CHARM
	var paper := _add_icon(_front, PAPER, Rect2(Vector2.ZERO, CARD_SIZE))
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.modulate = CHARM_PAPER_TINT if charm else PAPER_TINT
	var category := ITEM_TEXT.category(_reward.item, _weapons)
	_add_label(_front, Rect2(10, 18, 170, 26), category, &"MutedLabel", 18)
	_add_icon(_front, _reward.item.icon, Rect2(45, 52, 100, 100))
	var item_name := _add_label(
		_front, Rect2(14, 158, 162, 56), tr(_reward.item.display_name), &"NameLabel", 22
	)
	item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not charm:
		_add_label(_front, Rect2(10, 218, 170, 34), "x%d" % _reward.amount, &"NameLabel", 30)
		return
	var stamp := _make_layer(_front, Rect2(22, 217, 146, 36))
	stamp.rotation = -0.06
	_add_icon(stamp, BRUSH, Rect2(0, 0, 146, 36)).stretch_mode = TextureRect.STRETCH_SCALE
	_add_label(stamp, Rect2(0, 0, 146, 36), tr("SILAS_REVEAL_CHARM"), &"BodyLabel", 20)


func _add_label(
	parent: Control, rect: Rect2, content: String, variation: StringName, font_size: int
) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = content
	label.position = rect.position
	label.size = rect.size
	parent.add_child(label)
	return label


func _add_icon(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = rect.position
	icon.size = rect.size
	parent.add_child(icon)
	return icon


func _make_layer(parent: Control, rect: Rect2) -> Control:
	var layer := Control.new()
	layer.position = rect.position
	layer.size = rect.size
	layer.pivot_offset = rect.size * 0.5
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(layer)
	return layer


func _draw_glow() -> void:
	var card := Rect2(Vector2.ZERO, CARD_SIZE)
	for layer in range(GLOW_LAYERS, 0, -1):
		_glow.draw_rect(card.grow(layer * 3.0), Color(GOLD, 0.13))
	_glow.draw_rect(card.grow(3.0), GOLD, false, 3.0)
