class_name InventoryCharmSocketButton
extends Button
## One of the Q / SPACE / E charm sockets. The target socket grows and gets a marker, and
## lights up only when the player clicked it; locked sockets show a lock glyph and "Locked".

const TEXT := preload("res://ui/localization/game_text.gd")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const KEY_HEIGHT_PIXELS := 28

@export_range(0.0, 1.0, 0.01) var locked_alpha: float = 0.4
@export_range(1.0, 1.2, 0.01) var target_scale: float = 1.06
@export_range(0.05, 0.3, 0.01, "suffix:s") var feedback_seconds: float = 0.12
@export_range(1.0, 1.2, 0.01) var hover_scale: float = 1.05
## The clicked socket, and every socket that takes the charm being dragged.
@export var highlight_tint := Color(1.3, 1.25, 0.95)
## Sockets that refuse the charm being dragged.
@export var drop_blocked_tint := Color(1.0, 1.0, 1.0, 0.45)

var _tween: Tween
var _is_chosen: bool = false
var _dragging: bool = false
var _accepts_drop: bool = false

@onready var _visual: Control = %Visual
@onready var _frame: TextureRect = %Frame
@onready var _icon: TextureRect = %SocketIcon
@onready var _lock: TextureRect = %SocketLock
@onready var _marker: TextureRect = %TargetMarker
@onready var _key_label: RichTextLabel = %KeyLabel


func _ready() -> void:
	InventoryHoverFeedback.attach(self, null, hover_scale)
	resized.connect(_update_pivot)
	_update_pivot()


func present(
	key: String,
	charm_icon: Texture2D,
	unlocked: bool,
	is_target: bool,
	is_chosen: bool,
	animate: bool = true
) -> void:
	_icon.texture = charm_icon if unlocked else null
	_lock.visible = not unlocked
	_frame.modulate.a = 1.0 if unlocked else locked_alpha
	_marker.visible = is_target
	var hint := INPUT_ICONS.binding_hint(key, KEY_HEIGHT_PIXELS)
	var state := "" if unlocked else "  ·  %s" % TEXT.text("GAME_TEXT_0472")
	_key_label.text = "[center]%s%s[/center]" % [hint, state]
	var target := Vector2.ONE * (target_scale if is_target else 1.0)
	_is_chosen = is_chosen
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animate or not is_visible_in_tree():
		_visual.scale = target
		_visual.modulate = _tint()
		return
	_tween = create_tween().set_parallel()
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "scale", target, feedback_seconds)
	var recolor := _tween.tween_property(_visual, "modulate", _tint(), feedback_seconds)
	recolor.set_trans(Tween.TRANS_LINEAR)


func set_drop_target(accepts: bool, dragging: bool) -> void:
	_dragging = dragging
	_accepts_drop = accepts
	_visual.modulate = _tint()


## Celebrates a successful equip/unequip on this socket.
func play_change_feedback() -> void:
	InventoryMenuFx.pop(_icon, InventoryMenuFx.BADGE_POP_FROM_SCALE)
	InventoryMenuFx.burst(self)


func _tint() -> Color:
	if _dragging:
		return highlight_tint if _accepts_drop else drop_blocked_tint
	return highlight_tint if _is_chosen else Color.WHITE


func _update_pivot() -> void:
	_visual.pivot_offset = size * InventoryMenuFx.CENTER_RATIO
