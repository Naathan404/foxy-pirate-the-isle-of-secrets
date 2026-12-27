class_name MistySleepingGuards
extends Node3D
## Guards asleep round a treasure (Misty room 08). Dry twigs lie in an arc round the big ones,
## open on one side: stepping on twigs snaps them and wakes every guard within `hear_meters`.
## The first hit on a guard still asleep takes `ambush_fraction` of its health and wakes only
## that one, so a patient player fights the room one guard at a time.

signal twigs_snapped(spot: Vector3)
signal guard_woke(guard: EnemyBase, ambushed: bool)

const CUE_SCENE := preload("res://world/gimmick/cue/gimmick_cue.tscn")
const BUBBLE_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_sleep_bubble.png"
)
const TWIGS_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_dry_twigs.png"
)
const SNAPPED_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_dry_twigs_snapped.png"
)
const SNAP_SOUND := preload("res://assets/audio/world/wood_break.wav")
const SNAP_PITCH := 1.5
const PLAYER_GROUP := &"player"
const AMBUSH_PROMPT := "MISTY_08_AMBUSH"
const LEARN_KEY := &"sleeping_guard"
const SNAP_TEXT := "MISTY_08_SNAP"
const DANGER_COLOR := Color(1.0, 0.42, 0.32)
const TWIGS_WIDTH_METERS := 2.1
const TWIGS_HEIGHT_METERS := 0.05
## Dead dry wood, paler than anything else on the dark floor of the hollow.
const TWIGS_TINT := Color(1.75, 1.6, 1.35)
const TWIGS_REACH_METERS := 0.95
## A red ring appears under twigs this close to Foxy while they can still wake somebody.
const WARN_METERS := 3.4
const GUARD_RING_METERS := 3.0
const CARD_HEIGHT_METERS := 3.0
const BUBBLE_METERS := 1.05
const BUBBLE_OFFSET := Vector3(0.95, 1.7, 0.3)
const BREATH_SECONDS := 2.6
const BREATH_SQUASH := 0.05
const POP_SECONDS := 0.16
## Sleep is a stun topped up well before it runs out.
const HOLD_SECONDS := 1.0

@export var guards: Array[EnemyBase] = []
## Centre of every twig patch, in room coordinates.
@export var twig_spots := PackedVector3Array()
@export_range(1.0, 30.0, 0.5, "suffix:m") var hear_meters: float = 9.0
@export_range(0.0, 1.0, 0.05) var ambush_fraction: float = 0.5

var _asleep: Dictionary[EnemyBase, Sleeper] = {}
var _twigs: Array[Twigs] = []
var _clock := 0.0


func _ready() -> void:
	for spot: Vector3 in twig_spots:
		_lay_twigs(spot)
	# Guards killed earlier in this cycle are on their way out of the tree by now.
	_put_to_sleep.call_deferred()


func is_asleep(guard: EnemyBase) -> bool:
	return _asleep.has(guard)


func intact_twig_spots() -> PackedVector3Array:
	var spots := PackedVector3Array()
	for twigs: Twigs in _twigs:
		if not twigs.snapped:
			spots.append(twigs.sprite.global_position)
	return spots


func _physics_process(delta: float) -> void:
	_clock += delta
	for guard: EnemyBase in _asleep.keys():
		if not is_instance_valid(guard) or guard.dead:
			_forget(guard)
			continue
		_hold(guard)
		_asleep[guard].breathe(_clock)
	_watch_twigs()


func _put_to_sleep() -> void:
	for guard: EnemyBase in guards:
		if not is_instance_valid(guard) or guard.dead or guard.is_queued_for_deletion():
			continue
		var sleeper := Sleeper.new()
		sleeper.phase = randf()
		sleeper.visual = guard.visual
		sleeper.rest_scale = guard.visual.scale
		sleeper.bubble = _make_bubble()
		add_child(sleeper.bubble)
		sleeper.bubble.global_position = guard.global_position + BUBBLE_OFFSET
		sleeper.cue = CUE_SCENE.instantiate() as GimmickCue
		sleeper.cue.prompt = AMBUSH_PROMPT
		sleeper.cue.learn_key = LEARN_KEY
		sleeper.cue.ring_diameter_meters = GUARD_RING_METERS
		sleeper.cue.card_height_meters = CARD_HEIGHT_METERS
		add_child(sleeper.cue)
		sleeper.cue.global_position = guard.global_position
		_asleep[guard] = sleeper
		guard.damaged.connect(_on_guard_hit.bind(guard))
		_hold(guard)


func _hold(guard: EnemyBase) -> void:
	if guard is FireflyEnemy:
		var firefly := guard as FireflyEnemy
		if not firefly.grounded_by_bell:
			firefly.ground_from_bell(HOLD_SECONDS)
		firefly.exhausted_remaining_seconds = HOLD_SECONDS
	else:
		guard.apply_charm_stun(HOLD_SECONDS)


func _on_guard_hit(applied_hp: float, guard: EnemyBase) -> void:
	if not _asleep.has(guard):
		return
	_wake(guard, true)
	var owed := guard.hp.get_max_hp() * ambush_fraction - applied_hp
	if owed > 0.0:
		guard.take_damage.call_deferred(owed)


func _wake(guard: EnemyBase, ambushed: bool) -> void:
	var sleeper := _asleep[guard]
	_forget(guard)
	if ambushed:
		sleeper.cue.count_use()
	else:
		sleeper.cue.announce(SNAP_TEXT)
	guard_woke.emit(guard, ambushed)


func _forget(guard: EnemyBase) -> void:
	var sleeper := _asleep[guard]
	_asleep.erase(guard)
	sleeper.cue.finish()
	if is_instance_valid(sleeper.visual):
		sleeper.visual.scale = sleeper.rest_scale
	var pop := sleeper.bubble.create_tween().set_parallel()
	pop.tween_property(sleeper.bubble, "scale", sleeper.bubble.scale * 1.6, POP_SECONDS)
	pop.tween_property(sleeper.bubble, "modulate:a", 0.0, POP_SECONDS)
	pop.chain().tween_callback(sleeper.bubble.queue_free)


func _watch_twigs() -> void:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player == null:
		return
	for twigs: Twigs in _twigs:
		if twigs.snapped:
			continue
		var at := twigs.sprite.global_position
		var distance := _flat(player.global_position, at)
		twigs.ring.visible = distance <= WARN_METERS and _can_hear(at)
		if distance <= TWIGS_REACH_METERS and player.is_on_floor():
			_snap(twigs)


func _snap(twigs: Twigs) -> void:
	twigs.snapped = true
	twigs.ring.hide()
	twigs.sprite.texture = SNAPPED_TEXTURE
	var at := twigs.sprite.global_position
	get_node("/root/AudioManager").play_sfx_3d(SNAP_SOUND, at, 0.0, SNAP_PITCH)
	for guard: EnemyBase in _asleep.keys():
		if is_instance_valid(guard) and _flat(guard.global_position, at) <= hear_meters:
			_wake(guard, false)
	twigs_snapped.emit(at)


func _can_hear(at: Vector3) -> bool:
	for guard: EnemyBase in _asleep:
		if is_instance_valid(guard) and _flat(guard.global_position, at) <= hear_meters:
			return true
	return false


func _lay_twigs(spot: Vector3) -> void:
	var twigs := Twigs.new()
	twigs.sprite = Sprite3D.new()
	twigs.sprite.texture = TWIGS_TEXTURE
	twigs.sprite.pixel_size = TWIGS_WIDTH_METERS / TWIGS_TEXTURE.get_width()
	twigs.sprite.axis = Vector3.AXIS_Y
	twigs.sprite.shaded = true
	twigs.sprite.modulate = TWIGS_TINT
	twigs.sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	twigs.sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	twigs.sprite.rotation.y = fposmod(spot.x * 1.7 + spot.z, PI)
	add_child(twigs.sprite)
	twigs.sprite.global_position = spot + Vector3.UP * TWIGS_HEIGHT_METERS
	twigs.ring = GimmickCue.make_ring(TWIGS_REACH_METERS * 2.0)
	twigs.ring.modulate = DANGER_COLOR
	twigs.ring.hide()
	add_child(twigs.ring)
	twigs.ring.global_position = twigs.sprite.global_position + Vector3.UP * TWIGS_HEIGHT_METERS
	_twigs.append(twigs)


func _make_bubble() -> Sprite3D:
	var bubble := Sprite3D.new()
	bubble.texture = BUBBLE_TEXTURE
	bubble.pixel_size = BUBBLE_METERS / BUBBLE_TEXTURE.get_width()
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.shaded = false
	bubble.render_priority = 1
	return bubble


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


class Twigs:
	extends RefCounted

	var sprite: Sprite3D
	var ring: Sprite3D
	var snapped := false


## A guard's sleep: it breathes slowly while a bubble swells and shrinks at its cheek.
class Sleeper:
	extends RefCounted

	var phase := 0.0
	var visual: Node3D
	var rest_scale := Vector3.ONE
	var bubble: Sprite3D
	var cue: GimmickCue

	func breathe(clock_seconds: float) -> void:
		var breath := 0.5 + 0.5 * sin((clock_seconds / BREATH_SECONDS + phase) * TAU)
		bubble.scale = Vector3.ONE * lerpf(0.35, 1.0, breath)
		var squash := BREATH_SQUASH * breath
		visual.scale = rest_scale * Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0)
