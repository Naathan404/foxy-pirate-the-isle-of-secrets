class_name MistyAnchorBell
extends Node3D
## A bell hung on a broken mast (Misty rooms 08, 10, 25, 27, 36, 41). Foxy rings it with any hit;
## the toll spreads `echo_meters` and lasts `echo_seconds`, then the bell rests `rest_seconds`.
##
## - `holds_pillars`: Sustain pillars in range stop burning down during the echo, so Foxy
##   can light all of them before the first goes dark (room 41).
## - `stun_seconds` > 0: enemies in range are stunned once by the toll (room 10).
## - `hint_after_fades` > 0: until Foxy first rings it, every that many times a held pillar
##   goes dark the bell sways and glows softly on its own, so a player stuck on pillars that
##   burn out too fast notices it.

const RING_SWING_DEGREES := 18.0
const RING_SWING_SECONDS := 0.18
const BODY_RADIUS_METERS := 0.6
const BODY_HEIGHT_METERS := 2.4
const HINT_SWING_SCALE := 0.5
const HINT_GLOW_SCALE := 0.5
const ECHO_HEIGHT_METERS := 0.1
const ECHO_START_SCALE := 0.05
const ECHO_SPREAD_SECONDS := 0.9
const STUN_PROMPT := "MISTY_CUE_BELL_STUN"
## A soft halo around the bell while it can be rung: warm, against the blue-grey fog, and drawn
## over it, or thick fog hides it.
const GLOW_TEXTURE := preload("res://world/gimmick/misty_mechanisms/misty_bell_glow.tres")
const GLOW_DIAMETER_METERS := 4.2
const GLOW_HEIGHT_METERS := 1.9
const GLOW_BRIGHT_ALPHA := 0.9
const GLOW_DIM_ALPHA := 0.55
const GLOW_BREATH_SECONDS := 1.4
const GLOW_FADE_SECONDS := 0.4
const GLOW_RENDER_PRIORITY := 40
const ECHO_COLOR := Color(0.75, 0.88, 1.0)

@export_range(1.0, 40.0, 0.5, "suffix:m") var echo_meters: float = 18.0
@export_range(0.5, 20.0, 0.5, "suffix:s") var echo_seconds: float = 6.0
@export_range(0.0, 30.0, 0.5, "suffix:s") var rest_seconds: float = 4.0
@export var holds_pillars := true
@export_range(0.0, 5.0, 0.1, "suffix:s") var stun_seconds: float = 0.0
@export var ring_color := Color(0.75, 0.85, 1.0, 0.45)
@export_range(0, 10) var hint_after_fades: int = 2
## Shown on `Visual` while the bell swings. Same frame as the still bell.
@export var ringing_texture: Texture2D

var _rest_left := 0.0
var _visual: Sprite3D
var _glow: Sprite3D
var _glow_breath: Tween
var _rung := false
var _fades := 0
var _pillars: Array[MistySustainPillar] = []

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D
	_build()
	_glow = _make_glow()
	add_child(_glow)
	_set_glowing(true)
	if not holds_pillars:
		_cue.set_idle_prompt(STUN_PROMPT)
	if holds_pillars:
		_watch_pillars.call_deferred()


func is_resting() -> bool:
	return _rest_left > 0.0


func receive_damage(damage: DamageContext) -> float:
	if _rest_left > 0.0:
		return 0.0
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	ring()
	return 0.0


func ring() -> void:
	_rung = true
	_cue.count_use()
	_rest_left = echo_seconds + rest_seconds
	var room := get_tree().current_scene
	for node: Node in room.find_children("*", "MistySustainPillar", true, false):
		var pillar := node as MistySustainPillar
		if holds_pillars and pillar != null and _in_range(pillar):
			pillar.hold(echo_seconds)
	if stun_seconds > 0.0:
		for node: Node in get_tree().get_nodes_in_group(&"enemy"):
			var enemy := node as EnemyBase
			if enemy == null or enemy.dead or not _in_range(enemy):
				continue
			if enemy is FireflyEnemy:
				(enemy as FireflyEnemy).ground_from_bell(stun_seconds)
			else:
				enemy.apply_charm_stun(stun_seconds)
	_swing()
	_pulse()
	_set_glowing(false)


func _watch_pillars() -> void:
	for node: Node in get_tree().current_scene.find_children(
		"*", "MistySustainPillar", true, false
	):
		var pillar := node as MistySustainPillar
		if pillar != null and _in_range(pillar):
			_pillars.append(pillar)
			pillar.settled.connect(_invite)
			if hint_after_fades > 0:
				pillar.lit_changed.connect(_on_pillar_lit_changed)
	_invite()


## Asks for a blow only while one would help: not mid-toll, nor once every pillar stays lit.
func _invite() -> void:
	if is_resting():
		return
	var is_needed := (
		not holds_pillars
		or _pillars.any(func(pillar: MistySustainPillar) -> bool: return not pillar.is_settled())
	)
	if is_needed:
		_cue.reset()
	else:
		_cue.finish()
	_set_glowing(is_needed)


func _on_pillar_lit_changed(lit: bool) -> void:
	if lit or _rung or _rest_left > 0.0:
		return
	_fades += 1
	if _fades % hint_after_fades == 0:
		_swing(HINT_SWING_SCALE)
		_pulse(HINT_GLOW_SCALE)


func _physics_process(delta: float) -> void:
	if _rest_left > 0.0:
		_rest_left = maxf(_rest_left - delta, 0.0)
		_show_echo()


## The ring empties while the toll still works, then fills again as the bell recovers.
func _show_echo() -> void:
	if _rest_left > rest_seconds:
		_cue.say("")
		_cue.dial((_rest_left - rest_seconds) / echo_seconds, ECHO_COLOR)
	elif _rest_left > 0.0:
		_cue.recover(1.0 - _rest_left / rest_seconds)
	else:
		_invite()


func _make_glow() -> Sprite3D:
	var glow := Sprite3D.new()
	glow.texture = GLOW_TEXTURE
	glow.pixel_size = GLOW_DIAMETER_METERS / GLOW_TEXTURE.get_width()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.modulate.a = 0.0
	glow.render_priority = GLOW_RENDER_PRIORITY
	glow.position.y = GLOW_HEIGHT_METERS
	return glow


func _set_glowing(glowing: bool) -> void:
	if _glow_breath != null:
		_glow_breath.kill()
	_glow_breath = create_tween().set_trans(Tween.TRANS_SINE)
	if not glowing:
		_glow_breath.tween_property(_glow, "modulate:a", 0.0, GLOW_FADE_SECONDS)
		return
	_glow_breath.set_loops()
	_glow_breath.tween_property(_glow, "modulate:a", GLOW_BRIGHT_ALPHA, GLOW_BREATH_SECONDS)
	_glow_breath.tween_property(_glow, "modulate:a", GLOW_DIM_ALPHA, GLOW_BREATH_SECONDS)


func _in_range(node: Node3D) -> bool:
	var offset := node.global_position - global_position
	return Vector2(offset.x, offset.z).length() <= echo_meters


func _swing(strength: float = 1.0) -> void:
	if _visual == null:
		return
	if ringing_texture != null:
		# The art swings the bell itself; the mast stays upright.
		var sprite := _visual as Sprite3D
		var still := sprite.texture
		sprite.texture = ringing_texture
		var back := create_tween()
		back.tween_interval(RING_SWING_SECONDS * 4.0 * strength)
		back.tween_property(sprite, "texture", still, 0.0)
		return
	var tween := create_tween()
	for side: float in [1.0, -1.0, 0.5, 0.0]:
		tween.tween_property(
			_visual,
			"rotation:z",
			deg_to_rad(RING_SWING_DEGREES * side * strength),
			RING_SWING_SECONDS
		)


## A ring of light runs out over the ground to the edge of the echo.
func _pulse(strength: float = 1.0) -> void:
	var echo := GimmickCue.make_ring(echo_meters * strength * 2.0)
	echo.modulate = Color(ring_color, ring_color.a * strength)
	echo.position.y = ECHO_HEIGHT_METERS
	echo.scale = Vector3.ONE * ECHO_START_SCALE
	add_child(echo)
	var tween := create_tween().set_parallel()
	tween.tween_property(echo, "scale", Vector3.ONE, ECHO_SPREAD_SECONDS)
	tween.tween_property(echo, "modulate:a", 0.0, ECHO_SPREAD_SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(echo.queue_free)


func _build() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatLayers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = BODY_RADIUS_METERS
	cylinder.height = BODY_HEIGHT_METERS
	shape.shape = cylinder
	shape.position.y = BODY_HEIGHT_METERS * 0.5
	body.add_child(shape)
	add_child(body)
	GimmickHurtBox.attach(
		self, Vector3(1.6, BODY_HEIGHT_METERS, 1.6), _visual, DestructibleProp.SoundMaterial.METAL
	)
