class_name MistyMudHand
extends MistyRhythmZone
## A patch of mud with something under it (Misty rooms 11 and 28). It bubbles as a warning, then
## a hand of mud shoots up and grips the feet of everyone standing there, Foxy and enemies alike.
## Nobody is hurt: a gripped enemy is an easy target, and so is a gripped Foxy until she swings
## `swings_to_break` times. Meant to be set off by a MistyGimmickClock (Trigger.MANUAL).

const BREAK_PROMPT := "MISTY_CUE_MUD_HAND"
const BUBBLE_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_mud_bubble.png"
)
const GRAB_SOUND := preload("res://assets/audio/foley/foot_mud_2.wav")
const GRAB_PITCH := 0.55
const GRAB_VOLUME_DB := 4.0
const BUBBLE_COUNT := 6
const BUBBLE_WIDTH_METERS := 0.85
const BUBBLE_SPREAD := 0.8
const BUBBLE_SWELL_SECONDS := 0.32
const BUBBLE_POP_SECONDS := 0.08
const RISE_SECONDS := 0.14
const SINK_SECONDS := 0.25
## Drawn after the bodies it grips.
const HAND_RENDER_PRIORITY := 4
const FLAT_SCALE := Vector3(1.2, 0.05, 1.0)
## The hand stands this far toward the camera, so its fingers close in front of the legs.
const IN_FRONT_METERS := 0.3
## Foxy strains against the grip but gets no further than this.
const LEASH_METERS := 0.35
## Past this something else has carried her off (a burrow, a cutscene), so the hand lets go.
const LOST_METERS := 2.5
const STRAIN_SPEED := 0.2
const STRAIN_SECONDS := 0.1
## After Foxy's own movement, so the leash has the last word.
const PHYSICS_PRIORITY := 10

@export_range(1, 10) var swings_to_break: int = 2
@export var hand_texture: Texture2D
@export_range(0.5, 4.0, 0.05, "suffix:m") var hand_height_meters: float = 1.4

var _foxy: Player
var _foxy_hand: Sprite3D
var _grip_point := Vector3.ZERO
var _swings_left := 0
## Hand -> the enemy it holds, or null for a hand that closed on nothing.
var _hands: Dictionary[Sprite3D, EnemyBase] = {}

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	process_physics_priority = PHYSICS_PRIORITY
	super()


func _exit_tree() -> void:
	_let_foxy_go()


func _physics_process(delta: float) -> void:
	super(delta)
	_follow_enemies()
	if _foxy != null:
		_hold_foxy()


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	match new_phase:
		Phase.WARNING:
			_bubble()
		Phase.ACTIVE:
			_grab_everyone()
		Phase.REST:
			_let_foxy_go()
			for hand: Sprite3D in _hands:
				_sink(hand)
			_hands.clear()


func _grab_everyone() -> void:
	get_node("/root/AudioManager").play_sfx_3d(
		GRAB_SOUND, global_position, GRAB_VOLUME_DB, GRAB_PITCH
	)
	for body: Node3D in bodies_inside():
		if body is Player:
			_grab_foxy(body as Player)
		elif body is FireflyEnemy and (body as FireflyEnemy).is_airborne():
			continue
		else:
			var enemy := body as EnemyBase
			enemy.apply_charm_stun(active_seconds)
			_hands[_raise_hand(enemy.global_position)] = enemy
	if _foxy == null and _hands.is_empty():
		_hands[_raise_hand(global_position)] = null


func _grab_foxy(foxy: Player) -> void:
	_foxy = foxy
	_grip_point = foxy.global_position
	_swings_left = swings_to_break
	_foxy_hand = _raise_hand(_grip_point)
	foxy.set_dash_blocked_by(get_instance_id(), true)
	foxy.weapon_controller.attack_started.connect(_on_foxy_swung)
	_cue.global_position = Vector3(_grip_point.x, global_position.y, _grip_point.z)
	_cue.shows_while_busy = true
	_cue.say(BREAK_PROMPT, GimmickCue.Press.ATTACK)


func _hold_foxy() -> void:
	var offset := _foxy.global_position - _grip_point
	offset.y = 0.0
	if _foxy.dead or offset.length() > LOST_METERS:
		_let_foxy_go()
		return
	_foxy.apply_snare(STRAIN_SECONDS, STRAIN_SPEED)
	if offset.length() > LEASH_METERS:
		var held := _grip_point + offset.limit_length(LEASH_METERS)
		_foxy.global_position = Vector3(held.x, _foxy.global_position.y, held.z)


func _on_foxy_swung(_context: AttackContext) -> void:
	_swings_left -= 1
	if _swings_left <= 0:
		_let_foxy_go()


func _let_foxy_go() -> void:
	if _foxy == null:
		return
	if is_instance_valid(_foxy):
		_foxy.set_dash_blocked_by(get_instance_id(), false)
		if is_instance_valid(_foxy.weapon_controller):
			_foxy.weapon_controller.attack_started.disconnect(_on_foxy_swung)
	_foxy = null
	_cue.shows_while_busy = false
	_cue.finish()
	_sink(_foxy_hand)
	_foxy_hand = null


## A blow can still shove a gripped enemy: the hand goes along with it.
func _follow_enemies() -> void:
	for hand: Sprite3D in _hands:
		var enemy := _hands[hand]
		if is_instance_valid(enemy) and not enemy.dead:
			hand.global_position = _hand_point(enemy.global_position)


func _hand_point(feet: Vector3) -> Vector3:
	return Vector3(feet.x, global_position.y, feet.z + IN_FRONT_METERS)


func _raise_hand(feet: Vector3) -> Sprite3D:
	var hand := _make_sprite(hand_texture, hand_height_meters / hand_texture.get_height())
	# Foxy shows through whatever hides her and enemies lean toward the camera, so depth alone
	# would leave the fingers behind the legs they hold.
	hand.no_depth_test = true
	hand.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	hand.render_priority = HAND_RENDER_PRIORITY
	add_child(hand)
	hand.global_position = _hand_point(feet)
	hand.flip_h = randf() < 0.5
	hand.scale = FLAT_SCALE
	var rise := hand.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(hand, "scale", Vector3.ONE, RISE_SECONDS)
	return hand


func _sink(hand: Sprite3D) -> void:
	if not is_instance_valid(hand) or not hand.is_inside_tree():
		return
	var sink := hand.create_tween()
	sink.tween_property(hand, "scale", FLAT_SCALE, SINK_SECONDS)
	sink.tween_callback(hand.queue_free)


## Mud bubbles swell and pop all over the patch until the hand comes up.
func _bubble() -> void:
	for index in BUBBLE_COUNT:
		var bubble := _make_sprite(BUBBLE_TEXTURE, BUBBLE_WIDTH_METERS / BUBBLE_TEXTURE.get_width())
		var angle := TAU * (index + randf() * 0.5) / BUBBLE_COUNT
		add_child(bubble)
		bubble.position = (
			Vector3(cos(angle), 0.0, sin(angle))
			* radius_meters
			* BUBBLE_SPREAD
			* randf_range(0.6, 1.0)
		)
		bubble.scale = FLAT_SCALE
		var boil := bubble.create_tween()
		boil.tween_interval(BUBBLE_SWELL_SECONDS * index / BUBBLE_COUNT)
		for _pop in floori(_phase_left / (BUBBLE_SWELL_SECONDS + BUBBLE_POP_SECONDS)):
			boil.tween_property(bubble, "scale", Vector3.ONE, BUBBLE_SWELL_SECONDS)
			boil.tween_property(bubble, "scale", FLAT_SCALE, BUBBLE_POP_SECONDS)
		boil.tween_callback(bubble.queue_free)


func _make_sprite(texture: Texture2D, pixel_size: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.offset = Vector2(0.0, texture.get_height() * 0.5)
	sprite.pixel_size = pixel_size
	# Leans like Foxy and the enemies do, or their bodies would cut through it.
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Lit art would vanish in the dark of the graveyard.
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sprite
