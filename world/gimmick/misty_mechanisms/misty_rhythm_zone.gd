class_name MistyRhythmZone
extends Node3D
## A patch of ground that warns, acts, then rests, for Foxy and enemies alike: the base of the
## Misty hazards a player learns to read and turn against enemies (rising blood, spear lanes,
## rising roots). Subclasses decide what "acting" does; this script owns the shape, the timing,
## who stands inside, and the ground marking that shows each phase.
##
## PERIODIC zones loop warning -> active -> rest with an offset, so neighbours can take turns.
## ON_ENTER zones wait until someone steps in, warn, act once, then rest (recharge).
## MANUAL zones wait for `trigger_now` (a hit on a spore sac, say), then do the same. A
## MistyGimmickClock may also set them off on their own, with a longer warning.

signal phase_changed(phase: Phase)

enum Phase { REST, WARNING, ACTIVE }
enum Trigger { PERIODIC, ON_ENTER, MANUAL }

const PLAYER_GROUP := &"player"
const ENEMY_GROUP := &"enemy"
const BOSS_GROUP := &"boss"
const MARK_HEIGHT_METERS := 0.04
const POOL_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_zone_pool.png"
)
const LANE_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_zone_lane.png"
)
## The warning marking blinks this many times per second so it reads as "about to happen".
const WARNING_BLINKS_PER_SECOND := 3.0
## Nobody hit the zone, so it warns for longer when it goes off on its own.
const SELF_WARNING_SECONDS := 1.6

@export var trigger: Trigger = Trigger.PERIODIC
@export_group("Shape")
## Width (local X) and length (local Z) of a box zone. Ignored when `radius_meters` > 0.
@export var box_size := Vector2(3.0, 10.0)
## Circle zone radius. 0 = use `box_size`.
@export_range(0.0, 20.0, 0.1, "suffix:m") var radius_meters: float = 0.0
@export_group("Timing")
@export_range(0.1, 10.0, 0.05, "suffix:s") var warning_seconds: float = 1.5
@export_range(0.0, 30.0, 0.05, "suffix:s") var active_seconds: float = 4.0
@export_range(0.0, 60.0, 0.05, "suffix:s") var rest_seconds: float = 6.0
## Periodic zones start this far into their cycle, so a row of zones can take turns.
@export_range(0.0, 60.0, 0.05, "suffix:s") var phase_offset_seconds: float = 0.0
@export_group("Ground Marking")
@export var mark_color := Color(0.85, 0.15, 0.12, 1.0)
## Painted mark, white so `mark_color` tints it. Empty uses the pool for a circle and, for a
## box, a track whose arrows point along +Z.
@export var mark_texture: Texture2D
@export_range(0.0, 1.0, 0.01) var rest_alpha: float = 0.08
@export_range(0.0, 1.0, 0.01) var warning_alpha: float = 0.4
@export_range(0.0, 1.0, 0.01) var active_alpha: float = 0.7

var phase: Phase = Phase.REST
## Whether the running cycle was started by `set_off`, not by a hit.
var went_off_alone := false
var _phase_left := 0.0
var _mark := Sprite3D.new()


func _ready() -> void:
	_build_mark()
	if trigger == Trigger.PERIODIC:
		_start_cycle_at(phase_offset_seconds)
	else:
		_set_phase(Phase.REST, 0.0)


func _physics_process(delta: float) -> void:
	if trigger == Trigger.ON_ENTER and phase == Phase.REST and _phase_left <= 0.0:
		if not bodies_inside().is_empty():
			_set_phase(Phase.WARNING, warning_seconds)
		return
	_phase_left -= delta
	if phase == Phase.ACTIVE:
		_while_active(delta)
	if phase == Phase.WARNING:
		_blink_warning()
	if _phase_left > 0.0:
		return
	match phase:
		Phase.WARNING:
			_set_phase(Phase.ACTIVE, active_seconds)
		Phase.ACTIVE:
			_set_phase(Phase.REST, rest_seconds)
		Phase.REST:
			if trigger == Trigger.PERIODIC:
				_set_phase(Phase.WARNING, warning_seconds)


## Foxy and every non-boss enemy standing inside the zone right now.
func bodies_inside() -> Array[Node3D]:
	var inside: Array[Node3D] = []
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player != null and not player.dead and contains(player.global_position):
		inside.append(player)
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead or enemy.is_in_group(BOSS_GROUP):
			continue
		if contains(enemy.global_position):
			inside.append(enemy)
	return inside


func contains(point: Vector3) -> bool:
	var local := to_local(point)
	if radius_meters > 0.0:
		return Vector2(local.x, local.z).length() <= radius_meters
	return absf(local.x) <= box_size.x * 0.5 and absf(local.z) <= box_size.y * 0.5


## Starts the warning now if the zone is resting and recharged. Returns whether it started.
func trigger_now() -> bool:
	if phase != Phase.REST or _phase_left > 0.0:
		return false
	went_off_alone = false
	_set_phase(Phase.WARNING, warning_seconds)
	return true


## Like `trigger_now`, but unprompted: called by a MistyGimmickClock.
func set_off() -> bool:
	if phase != Phase.REST or _phase_left > 0.0:
		return false
	went_off_alone = true
	_set_phase(Phase.WARNING, maxf(warning_seconds, SELF_WARNING_SECONDS))
	return true


## Holds the zone in its rest phase for `seconds` (a root hit at its base, for example).
func hold_rest(seconds: float) -> void:
	_set_phase(Phase.REST, seconds)


## Called every physics frame while active.
func _while_active(_delta: float) -> void:
	pass


## Called on every phase change, after `phase` is set.
func _on_phase(_new_phase: Phase) -> void:
	pass


func _make_damage(amount_hp: float, origin: Vector3) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = self
	damage.source_team = CombatTeams.NONE
	damage.amount_hp = amount_hp
	damage.base_amount_hp = amount_hp
	damage.origin = origin
	damage.tag = &"misty_hazard"
	return damage


func _start_cycle_at(offset_seconds: float) -> void:
	var cycle := warning_seconds + active_seconds + rest_seconds
	var into := fmod(offset_seconds, cycle)
	if into < rest_seconds:
		_set_phase(Phase.REST, rest_seconds - into)
	elif into < rest_seconds + warning_seconds:
		_set_phase(Phase.WARNING, rest_seconds + warning_seconds - into)
	else:
		_set_phase(Phase.ACTIVE, cycle - into)


func _set_phase(new_phase: Phase, seconds: float) -> void:
	phase = new_phase
	_phase_left = seconds
	var alpha := rest_alpha
	if new_phase == Phase.WARNING:
		alpha = warning_alpha
	elif new_phase == Phase.ACTIVE:
		alpha = active_alpha
	_mark.modulate = Color(mark_color, alpha)
	_on_phase(new_phase)
	phase_changed.emit(new_phase)


func _blink_warning() -> void:
	var wave := 0.5 + 0.5 * sin(_phase_left * TAU * WARNING_BLINKS_PER_SECOND)
	_mark.modulate = Color(mark_color, lerpf(rest_alpha, warning_alpha, wave))


func _build_mark() -> void:
	var size := box_size
	var texture := LANE_TEXTURE
	if radius_meters > 0.0:
		size = Vector2.ONE * radius_meters * 2.0
		texture = POOL_TEXTURE
	if mark_texture != null:
		texture = mark_texture
	_mark.name = "GroundMark"
	_mark.texture = texture
	_mark.axis = Vector3.AXIS_Y
	_mark.pixel_size = size.x / texture.get_width()
	_mark.scale.z = size.y / (texture.get_height() * _mark.pixel_size)
	_mark.shaded = false
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.position.y = MARK_HEIGHT_METERS
	add_child(_mark)
