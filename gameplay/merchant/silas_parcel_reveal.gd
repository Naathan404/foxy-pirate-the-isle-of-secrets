class_name SilasParcelReveal
extends Control
## Overlay that cracks a crate open: the chest shakes, three cards fly out face down and the
## player flips them. The goods are already in the bag; this only shows them.

signal closed

const TOUCH_SIZE := preload("res://ui/shared/touch_button_size.gd")
const CHEST_CLOSED := preload("res://assets/sprites/objects/chest_closed.png")
const CHEST_OPENED := preload("res://assets/sprites/objects/chest_opened.png")
const CHEST_SOUND := preload("res://assets/audio/world/chest_open.wav")
const FLIP_SOUND := preload("res://assets/audio/ui/menu_confirm.wav")
const CHARM_SOUND := preload("res://assets/audio/ui/charm_reveal.wav")
const SOUND_VOLUME_DB := -8.0
const SCREEN := Vector2(1280, 720)
const CHEST_SIZE := Vector2(300, 224)
const CHEST_CENTER := Vector2(640, 330)
const CARD_TOP := 150.0
const CARD_LEFT := 305.0
const CARD_STEP := 240.0
const DIM := Color(0.05, 0.02, 0.05, 0.92)
const FADE_SECONDS := 0.2
const SHAKE_SECONDS := 0.07
const SHAKES := 5
const SHAKE_RADIANS := 0.09
const DEAL_SECONDS := 0.34
const DEAL_STEP_SECONDS := 0.1

var _cards: Array[SilasParcelCard] = []
var _chest: TextureRect
var _title: Label
var _summary: Label
var _button: Button
var _tween: Tween
## True while the chest opens and the cards are dealt.
var _busy := false

@onready var _audio := get_node("/root/AudioManager")


func _ready() -> void:
	size = SCREEN
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = DIM
	dim.position = -SCREEN
	dim.size = SCREEN * 3.0
	add_child(dim)
	_title = _add_label(Rect2(240, 66, 800, 48), &"HeadingLabel", 38)
	_summary = _add_label(Rect2(240, 462, 800, 70), &"BodyLabel", 22)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chest = TextureRect.new()
	_chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chest.size = CHEST_SIZE
	_chest.pivot_offset = CHEST_SIZE * Vector2(0.5, 0.85)
	_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chest)
	_button = Button.new()
	_button.theme_type_variation = &"ActionButton"
	_button.add_theme_font_size_override("font_size", 23)
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_button.position = Vector2(520, 556)
	_button.size = Vector2(240, 46)
	_button.custom_minimum_size = _button.size
	_button.pressed.connect(advance)
	add_child(_button)
	TOUCH_SIZE.attach(_button)
	InventoryHoverFeedback.attach(_button)
	hide()


func present(rewards: Array[SilasParcels.Reward], weapons: WeaponController) -> void:
	_clear()
	for reward: SilasParcels.Reward in rewards:
		var card := SilasParcelCard.new(reward, weapons)
		card.visible = false
		card.disabled = true
		card.flipped.connect(_on_card_flipped.bind(card))
		add_child(card)
		_cards.append(card)
	_busy = true
	_title.text = tr("SILAS_REVEAL_TITLE")
	_summary.text = ""
	_button.hide()
	_chest.texture = CHEST_CLOSED
	_chest.position = CHEST_CENTER - CHEST_SIZE * 0.5
	_chest.modulate.a = 1.0
	_chest.rotation = 0.0
	_chest.show()
	modulate.a = 0.0
	show()
	InventoryMenuFx.pop(_chest, InventoryMenuFx.ICON_POP_FROM_SCALE)
	_tween = _make_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_SECONDS)
	for index in SHAKES:
		var angle := SHAKE_RADIANS * (1.0 if index % 2 == 0 else -1.0)
		_tween.tween_property(_chest, "rotation", angle, SHAKE_SECONDS)
	_tween.tween_property(_chest, "rotation", 0.0, SHAKE_SECONDS)
	_tween.tween_callback(_burst_open)


## The button and Esc both move the reveal one step on.
func advance() -> void:
	if _busy:
		return
	var face_down := _cards.filter(func(card: SilasParcelCard) -> bool: return not card.face_up)
	if face_down.is_empty():
		dismiss()
		closed.emit()
		return
	for card: SilasParcelCard in face_down:
		card.flip()


func dismiss() -> void:
	_clear()
	hide()


func _burst_open() -> void:
	_chest.texture = CHEST_OPENED
	_audio.play_ui(CHEST_SOUND, SOUND_VOLUME_DB)
	InventoryMenuFx.burst(_chest, self)
	_tween = _make_tween().set_parallel()
	_tween.tween_property(_chest, "position:y", 520.0, DEAL_SECONDS).set_delay(DEAL_STEP_SECONDS)
	_tween.tween_property(_chest, "modulate:a", 0.0, DEAL_SECONDS).set_delay(DEAL_STEP_SECONDS)
	for index in _cards.size():
		var card := _cards[index]
		var delay := DEAL_STEP_SECONDS * index
		card.position = CHEST_CENTER - SilasParcelCard.CARD_SIZE * 0.5
		card.scale = Vector2.ONE * 0.2
		_tween.tween_callback(card.show).set_delay(delay)
		var target := Vector2(CARD_LEFT + CARD_STEP * index, CARD_TOP)
		var move := _tween.tween_property(card, "position", target, DEAL_SECONDS)
		move.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(card, "scale", Vector2.ONE, DEAL_SECONDS).set_delay(delay)
	_tween.chain().tween_callback(_ready_to_flip)


func _ready_to_flip() -> void:
	_busy = false
	_chest.hide()
	for card: SilasParcelCard in _cards:
		card.disabled = false
	_summary.text = tr("SILAS_REVEAL_TAP")
	_button.text = tr("SILAS_REVEAL_FLIP_ALL")
	_button.show()
	_button.grab_focus()


func _on_card_flipped(card: SilasParcelCard) -> void:
	var charm := card.get_reward().kind == SilasParcels.Kind.CHARM
	_audio.play_ui(CHARM_SOUND if charm else FLIP_SOUND, SOUND_VOLUME_DB)
	InventoryMenuFx.burst(card, self)
	if _cards.any(func(other: SilasParcelCard) -> bool: return not other.face_up):
		return
	var parts := PackedStringArray()
	for other: SilasParcelCard in _cards:
		var reward := other.get_reward()
		var item_name := tr(reward.item.display_name)
		if reward.kind != SilasParcels.Kind.CHARM:
			item_name += " x%d" % reward.amount
		parts.append(item_name)
	_summary.text = tr("SILAS_REVEAL_SUMMARY") % ", ".join(parts)
	_button.text = tr("SILAS_REVEAL_TAKE")
	_button.grab_focus()
	InventoryMenuFx.pop(_button)


func _clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_busy = false
	for card: SilasParcelCard in _cards:
		remove_child(card)
		card.queue_free()
	_cards.clear()


func _make_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_ignore_time_scale(true)
	return tween


func _add_label(rect: Rect2, variation: StringName, font_size: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_font_size_override("font_size", font_size)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = rect.position
	label.size = rect.size
	add_child(label)
	return label
