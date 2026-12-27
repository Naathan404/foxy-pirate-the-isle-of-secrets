class_name GimmickCue
extends Node3D
## How a gimmick talks to the player without words floating over it.
##
## - A ring painted on the ground around its foot. Gold with arrows: strike it. Mint with a paw:
##   step in or use it. The ring is also the clock or progress dial, and it disappears when
##   nothing is left to do. Scenery never has one, so a ring always means "this one reacts".
## - A small paper card with the key to press. GimmickCueBoard shows one card at a time, for the
##   closest gimmick, only while Foxy is beside it.
##
## Put it at the gimmick's foot and drive it from the gimmick's script.

enum Press { NONE, ATTACK, INTERACT }
enum Ring { HIDDEN, STRIKE, STEP, DIAL, BLOCKED }
## Arrow showing where a blow sends the gimmick: along Foxy's aim, or only east or west.
enum Aim { NONE, FREE, SIDEWAYS }

const GROUP := &"gimmick_cues"
const RING_TEXTURE := preload("res://assets/sprites/effects/gimmick/gimmick_cue_ring.png")
const ARROW_TEXTURE := preload("res://assets/sprites/effects/gimmick/gimmick_cue_arrow.png")
const ARROW_LENGTH_METERS := 2.0
const RING_FRAMES_PER_SIDE := 4
const DIAL_STEPS := 12
const STRIKE_FRAME := 13
const STEP_FRAME := 14
const BLOCKED_FRAME := 15
const STRIKE_COLOR := Color(1.0, 0.88, 0.5)
const STEP_COLOR := Color(0.55, 1.0, 0.82)
const BLOCKED_COLOR := Color(0.62, 0.72, 0.86)
const REST_COLOR := Color(0.72, 0.76, 0.78)
## Rings of the same kind fade back while Foxy is far away and breathe when she is close.
const FAR_ALPHA := 0.7
const NEAR_METERS := 7.0
const PULSE_ALPHA := 0.22
const PULSE_SCALE := 0.05
const PULSES_PER_SECOND := 0.8
## Uses after which a card with a `learn_key` stops showing for the rest of the run.
const USES_TO_LEARN := 3
const LEARNED_FLAG := "gimmick_learned_%s"

static var _uses: Dictionary[StringName, int] = {}

@export_group("Card")
## Translation key. Empty shows no card.
@export var prompt: String = ""
@export var key: Press = Press.ATTACK
@export_range(0.5, 12.0, 0.1, "suffix:m") var card_range_meters: float = 3.4
@export_range(0.0, 8.0, 0.05, "suffix:m") var card_height_meters: float = 2.6
## Optional. Gimmicks met all over the biome share one key; the card stops once it is learned.
@export var learn_key: StringName
@export_group("Ring")
@export var ring: Ring = Ring.STRIKE
@export_range(0.5, 10.0, 0.05, "suffix:m") var ring_diameter_meters: float = 2.6
@export_range(0.0, 1.0, 0.005, "suffix:m") var ring_height_meters: float = 0.06
@export var aim: Aim = Aim.NONE

## On while the card must stay up although Foxy is busy: this gimmick holds her, or its own
## interaction prompt is showing.
var shows_while_busy := false
## Where a blow from Foxy would send the gimmick right now. Zero while she is out of reach.
var aimed_direction := Vector3.ZERO
var _arguments: Array = []
## The inspector values, restored by `reset`.
var _idle_prompt := ""
var _idle_key := Press.NONE
var _idle_ring := Ring.HIDDEN
var _idle_arguments: Array = []
var _sprite: Sprite3D
var _arrow: Sprite3D
var _color := STRIKE_COLOR
var _pulsing := true


func _ready() -> void:
	add_to_group(GROUP)
	_idle_prompt = prompt
	_idle_key = key
	_idle_ring = ring
	_sprite = make_ring(ring_diameter_meters)
	_sprite.position.y = ring_height_meters
	add_child(_sprite)
	if aim != Aim.NONE:
		_build_arrow()
	GimmickCueBoard.ensure_for(self)
	_show_ring(ring)


## A painted ring lying on the ground, all strokes lit. Also used for landing spots and echoes.
static func make_ring(diameter_meters: float) -> Sprite3D:
	var painted := Sprite3D.new()
	painted.name = "Ring"
	painted.texture = RING_TEXTURE
	painted.hframes = RING_FRAMES_PER_SIDE
	painted.vframes = RING_FRAMES_PER_SIDE
	painted.frame = DIAL_STEPS
	painted.axis = Vector3.AXIS_Y
	painted.pixel_size = diameter_meters * RING_FRAMES_PER_SIDE / float(RING_TEXTURE.get_width())
	painted.shaded = false
	painted.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return painted


## Sets the card. `arguments` fill the placeholders after the text is translated.
func say(text_key: String, press: Press = Press.NONE, arguments: Array = []) -> void:
	prompt = text_key
	key = press
	_arguments = arguments


## Ready to be struck: gold target ring plus a card with the attack button.
func invite_strike(text_key: String) -> void:
	say(text_key, Press.ATTACK)
	_show_ring(Ring.STRIKE)


## Back to the ring and card set in the inspector.
func reset() -> void:
	say(_idle_prompt, _idle_key, _idle_arguments)
	_show_ring(_idle_ring)


## Replaces the idle card, for gimmicks whose use depends on how the room sets them up.
func set_idle_prompt(text_key: String, arguments: Array = []) -> void:
	_idle_prompt = text_key
	_idle_arguments = arguments
	reset()


## Fills the ring to `fraction` (0..1): time left, power built or parts done.
func dial(fraction: float, color: Color = STRIKE_COLOR) -> void:
	_show_ring(Ring.DIAL)
	_color = color
	_pulsing = false
	# A clock that is still running never looks empty.
	var steps := ceili(clampf(fraction, 0.0, 1.0) * DIAL_STEPS - 0.001)
	_sprite.frame = clampi(steps, 0, DIAL_STEPS)
	_paint(1.0)


## Grey dial that fills while the gimmick recovers.
func recover(fraction: float, text_key: String = "") -> void:
	say(text_key)
	dial(fraction, REST_COLOR)


func block(text_key: String, arguments: Array = []) -> void:
	say(text_key, Press.NONE, arguments)
	_show_ring(Ring.BLOCKED)


## Nothing left to do here: no ring, no card.
func finish() -> void:
	say("")
	_show_ring(Ring.HIDDEN)


## Shows a short message at this gimmick wherever Foxy stands, for things she must not miss.
func announce(text_key: String, arguments: Array = []) -> void:
	var board := GimmickCueBoard.ensure_for(self)
	if board != null:
		board.announce(self, text_key, arguments)


## Counts one successful use towards learning this kind of gimmick.
func count_use() -> void:
	if learn_key.is_empty() or is_learned():
		return
	_uses[learn_key] = _uses.get(learn_key, 0) + 1
	if _uses[learn_key] >= USES_TO_LEARN:
		get_node("/root/GameManager").set_story_flag(StringName(LEARNED_FLAG % learn_key))


func is_learned() -> bool:
	return not learn_key.is_empty() and get_node("/root/GameManager").has_story_flag(
		StringName(LEARNED_FLAG % learn_key)
	)


func has_card() -> bool:
	if prompt.is_empty() or not is_visible_in_tree():
		return false
	return _is_status() or not is_learned()


## A countdown, or why the gimmick does not work right now, is news even to someone who knows
## how to use it. Status cards name no key and differ from the idle card.
func _is_status() -> bool:
	return key == Press.NONE and prompt != _idle_prompt


func card_text() -> String:
	return tr(prompt) % _arguments if not _arguments.is_empty() else tr(prompt)


func card_anchor() -> Vector3:
	return global_position + Vector3.UP * card_height_meters


## Called by the board every frame with Foxy's distance.
func animate(clock_seconds: float, distance_meters: float) -> void:
	if not _pulsing and ring != Ring.BLOCKED:
		return
	var closeness := clampf(inverse_lerp(NEAR_METERS * 2.0, NEAR_METERS, distance_meters), 0.0, 1.0)
	var alpha := lerpf(FAR_ALPHA, 1.0, closeness)
	var swell := 1.0
	if _pulsing:
		var wave := 0.5 + 0.5 * sin(clock_seconds * TAU * PULSES_PER_SECOND)
		alpha -= PULSE_ALPHA * wave * closeness
		swell += PULSE_SCALE * wave * closeness
	_sprite.scale = Vector3.ONE * swell
	_paint(alpha)


## Points the arrow along `direction`, or hides it when that is zero.
func point_arrow(direction: Vector3) -> void:
	if _arrow == null:
		return
	if aim == Aim.SIDEWAYS:
		direction = Vector3(1.0 if direction.x >= 0.0 else -1.0, 0.0, 0.0) * direction.length()
	_arrow.visible = ring == Ring.STRIKE and not direction.is_zero_approx()
	aimed_direction = direction.normalized() if _arrow.visible else Vector3.ZERO
	if not _arrow.visible:
		return
	var reach := (ring_diameter_meters + ARROW_LENGTH_METERS) * 0.5
	_arrow.global_position = _sprite.global_position + direction * reach
	# The art points up its image, which an upright Y sprite lays along -Z.
	_arrow.global_rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)


func _build_arrow() -> void:
	_arrow = Sprite3D.new()
	_arrow.name = "Arrow"
	_arrow.texture = ARROW_TEXTURE
	_arrow.axis = Vector3.AXIS_Y
	_arrow.pixel_size = ARROW_LENGTH_METERS / ARROW_TEXTURE.get_height()
	_arrow.shaded = false
	_arrow.modulate = STRIKE_COLOR
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.visible = false
	add_child(_arrow)


func _show_ring(new_ring: Ring) -> void:
	ring = new_ring
	if _sprite == null:
		return
	_sprite.visible = ring != Ring.HIDDEN
	_pulsing = ring == Ring.STRIKE or ring == Ring.STEP
	match ring:
		Ring.STRIKE:
			_sprite.frame = STRIKE_FRAME
			_color = STRIKE_COLOR
		Ring.STEP:
			_sprite.frame = STEP_FRAME
			_color = STEP_COLOR
		Ring.BLOCKED:
			_sprite.frame = BLOCKED_FRAME
			_color = BLOCKED_COLOR
	_paint(FAR_ALPHA)


func _paint(alpha: float) -> void:
	_sprite.modulate = Color(_color, alpha)
