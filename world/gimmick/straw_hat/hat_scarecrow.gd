class_name HatScarecrow
extends CharacterBody3D
## The scarecrow that wants its hat back. It stands still while Foxy faces it and hops after her
## while it is behind her. Within arm's reach of her back it raises its arms and strikes, unless
## she turns round in time. It never looks for monsters, but whatever comes near is struck, even
## while Foxy watches. It cannot be destroyed: her blows only shove it back.

signal arrived_home

enum State { ASLEEP, HUNT, WIND_UP, REST, STAGGER, GO_HOME }

const RUSTLE := preload("res://assets/audio/world/foliage_hit.wav")
const STRIKE_SOUND := preload("res://assets/audio/world/wood_hit.wav")
const RUSTLE_FAR_DB := -20.0
const RUSTLE_NEAR_DB := -6.0
const RUSTLE_FAR_METERS := 12.0
const STRIKE_DB := -8.0
const HURT_BOX_SIZE := Vector3(1.2, 2.4, 1.2)
## Cosine past Foxy's side at which a scarecrow that stands still starts to move. Without this
## margin it would stutter while she stands exactly side-on.
const BEHIND_MARGIN := 0.12
const HOP_METERS := 0.32
const HOP_LENGTH_METERS := 1.15
const TURN_FRAMES_PER_SECOND := 16.0
const RAISED_SCALE := Vector3(0.88, 1.16, 1.0)
const RAISED_COLOR := Color(1.5, 0.8, 0.6)
const REACH_SLACK := 1.3
const KNOCKBACK_DECAY := 16.0
## Hopping straight at Foxy can end at a tree; it then tries round one side, then the other.
const STUCK_SPEED_SHARE := 0.35
const STUCK_SECONDS := 0.4
const DETOUR_SECONDS := 0.9
const DETOUR_ANGLE := deg_to_rad(80.0)

@export_range(0.5, 10.0, 0.1, "suffix:m/s") var speed_mps: float = 6.0
@export_range(0.5, 4.0, 0.1, "suffix:m") var reach_meters: float = 1.7
@export_group("Foxy")
@export_range(0.0, 10.0, 0.5) var player_damage_hp: float = 1.0
@export_range(0.1, 3.0, 0.05, "suffix:s") var player_wind_up_seconds: float = 0.6
@export_range(0.0, 10.0, 0.1, "suffix:s") var player_rest_seconds: float = 3.0
@export_group("Monsters")
@export_range(0.0, 20.0, 0.5) var enemy_damage_hp: float = 2.5
@export_range(0.1, 3.0, 0.05, "suffix:s") var enemy_wind_up_seconds: float = 0.4
@export_range(0.0, 10.0, 0.1, "suffix:s") var enemy_rest_seconds: float = 0.8
@export_group("Struck by Foxy")
@export_range(0.0, 20.0, 0.5, "suffix:m/s") var knockback_mps: float = 8.0
@export_range(0.0, 5.0, 0.1, "suffix:s") var stagger_seconds: float = 0.9
@export_group("Look")
## Frames of one turn on its pole, shown as it strikes.
@export var turn_textures: Array[Texture2D] = []

var _state := State.ASLEEP
var _state_left := 0.0
var _turn_left := 0.0
var _hopped_meters := 0.0
var _was_watched := false
var _prey: Node3D
var _home := Vector3.ZERO
var _stuck_seconds := 0.0
var _detour_left := 0.0
var _detour_side := 1.0
var _standing_texture: Texture2D
var _standing_color := Color.WHITE

@onready var _figure := $Figure as Sprite3D
@onready var _session: Node = get_node("/root/GameManager")
@onready var _audio: Node = get_node("/root/AudioManager")


func _ready() -> void:
	_standing_texture = _figure.texture
	_standing_color = _figure.modulate
	_build_hurt_box()


func _physics_process(delta: float) -> void:
	_state_left = maxf(0.0, _state_left - delta)
	_animate_turn(delta)
	match _state:
		State.HUNT:
			_hunt(delta)
		State.WIND_UP:
			_wind_up()
		State.STAGGER:
			velocity = velocity.move_toward(Vector3.ZERO, KNOCKBACK_DECAY * delta)
			move_and_slide()
			_resume_when_done()
		State.REST:
			_resume_when_done()
		State.GO_HOME:
			_go_home(delta)


## Starts hunting Foxy after standing for `delay_seconds`.
func wake(delay_seconds: float) -> void:
	_enter(State.REST, delay_seconds)


## Leaves Foxy alone and hops to `spot`, then emits `arrived_home`.
func go_home(spot: Vector3) -> void:
	_home = spot
	_enter(State.GO_HOME)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or damage.source_team != CombatTeams.PLAYER:
		return 0.0
	_rustle(RUSTLE_NEAR_DB)
	if _state == State.ASLEEP or _state == State.GO_HOME:
		return 0.0
	var foxy := _session.player as Player
	var away := damage.direction
	if away.is_zero_approx() and is_instance_valid(foxy):
		away = global_position - foxy.global_position
	away.y = 0.0
	velocity = away.normalized() * knockback_mps
	_enter(State.STAGGER, stagger_seconds)
	return 0.0


func _enter(state: State, seconds: float = 0.0) -> void:
	_state = state
	_state_left = seconds
	_figure.position.y = 0.0
	_figure.scale = RAISED_SCALE if state == State.WIND_UP else Vector3.ONE
	_figure.modulate = RAISED_COLOR if state == State.WIND_UP else _standing_color


func _resume_when_done() -> void:
	if _state_left <= 0.0:
		_enter(State.HUNT)


func _hunt(delta: float) -> void:
	var monster := _find_monster_in_reach()
	if monster != null:
		_raise_arms(monster, enemy_wind_up_seconds)
		return
	var foxy := _session.player as Player
	if not _can_hunt(foxy) or _is_watched_by(foxy):
		_figure.position.y = move_toward(_figure.position.y, 0.0, delta)
		return
	if _distance_to(foxy) <= reach_meters:
		_raise_arms(foxy, player_wind_up_seconds)
		return
	_hop_towards(foxy.global_position, delta)


## Foxy in a haystack is lost from its sight too.
func _can_hunt(foxy: Player) -> bool:
	return (
		is_instance_valid(foxy)
		and not foxy.dead
		and not foxy.blocked
		and not foxy.has_meta(EnemyBase.HIDDEN_META)
	)


## Anything in the half circle before Foxy counts as seen, so standing diagonally to it and
## facing either way towards it is enough, although she only turns in four directions.
func _is_watched_by(foxy: Player) -> bool:
	var towards_me := _flat(global_position - foxy.global_position).normalized()
	var facing := _flat(foxy.last_facing_direction).normalized()
	var threshold := -BEHIND_MARGIN if _was_watched else 0.0
	_was_watched = not towards_me.is_zero_approx() and facing.dot(towards_me) >= threshold
	return _was_watched


func _raise_arms(prey: Node3D, seconds: float) -> void:
	_prey = prey
	_rustle(RUSTLE_NEAR_DB)
	_enter(State.WIND_UP, seconds)


func _wind_up() -> void:
	if not is_instance_valid(_prey):
		_enter(State.HUNT)
		return
	var foxy := _prey as Player
	if foxy != null and (not _can_hunt(foxy) or _is_watched_by(foxy)):
		_enter(State.HUNT)
		return
	if _state_left > 0.0:
		return
	_turn_left = turn_textures.size() / TURN_FRAMES_PER_SECOND
	_audio.play_sfx_3d(STRIKE_SOUND, global_position, STRIKE_DB)
	if _distance_to(_prey) <= reach_meters * REACH_SLACK:
		if foxy != null:
			foxy.receive_damage(_make_damage(player_damage_hp))
		else:
			(_prey as EnemyBase).receive_damage(_make_damage(enemy_damage_hp))
	_enter(State.REST, player_rest_seconds if foxy != null else enemy_rest_seconds)


func _find_monster_in_reach() -> EnemyBase:
	for node: Node in get_tree().get_nodes_in_group(MistyRhythmZone.ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead and _distance_to(enemy) <= reach_meters:
			return enemy
	return null


func _hop_towards(spot: Vector3, delta: float) -> void:
	var way := _flat(spot - global_position).normalized()
	if _detour_left > 0.0:
		_detour_left -= delta
		way = way.rotated(Vector3.UP, DETOUR_ANGLE * _detour_side)
	var before := global_position
	velocity = way * speed_mps
	move_and_slide()
	var moved := _flat(global_position - before).length()
	_watch_for_obstacles(moved, delta)
	if absf(way.x) > BEHIND_MARGIN:
		_figure.flip_h = way.x < 0.0
	var hops := floorf(_hopped_meters / HOP_LENGTH_METERS)
	_hopped_meters += moved
	_figure.position.y = absf(sin(_hopped_meters / HOP_LENGTH_METERS * PI)) * HOP_METERS
	if floorf(_hopped_meters / HOP_LENGTH_METERS) > hops:
		_rustle_by_distance(spot)


func _watch_for_obstacles(moved_meters: float, delta: float) -> void:
	if moved_meters > speed_mps * delta * STUCK_SPEED_SHARE:
		_stuck_seconds = 0.0
		return
	_stuck_seconds += delta
	if _stuck_seconds >= STUCK_SECONDS:
		_stuck_seconds = 0.0
		_detour_side = -_detour_side
		_detour_left = DETOUR_SECONDS


func _go_home(delta: float) -> void:
	# Its own field: nothing there may keep it from the post.
	var before := global_position
	global_position = before.move_toward(_home, speed_mps * delta)
	_hopped_meters += global_position.distance_to(before)
	_figure.position.y = absf(sin(_hopped_meters / HOP_LENGTH_METERS * PI)) * HOP_METERS
	if global_position.is_equal_approx(_home):
		_enter(State.ASLEEP)
		arrived_home.emit()


func _rustle_by_distance(listener: Vector3) -> void:
	var nearness := (
		1.0 - clampf(global_position.distance_to(listener) / RUSTLE_FAR_METERS, 0.0, 1.0)
	)
	_rustle(lerpf(RUSTLE_FAR_DB, RUSTLE_NEAR_DB, nearness))


func _rustle(volume_db: float) -> void:
	_audio.play_sfx_3d(RUSTLE, global_position, volume_db, randf_range(0.8, 0.95))


func _animate_turn(delta: float) -> void:
	if _turn_left <= 0.0:
		return
	_turn_left -= delta
	if _turn_left <= 0.0:
		_figure.texture = _standing_texture
		return
	var frame := turn_textures.size() - 1 - int(_turn_left * TURN_FRAMES_PER_SECOND)
	_figure.texture = turn_textures[clampi(frame, 0, turn_textures.size() - 1)]


func _distance_to(other: Node3D) -> float:
	return _flat(other.global_position - global_position).length()


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


func _make_damage(amount_hp: float) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = self
	damage.source_team = CombatTeams.NONE
	damage.amount_hp = amount_hp
	damage.base_amount_hp = amount_hp
	damage.origin = global_position
	return damage


func _build_hurt_box() -> void:
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = HURT_BOX_SIZE
	shape.shape = box
	shape.position.y = HURT_BOX_SIZE.y * 0.5
	hurt_box.add_child(shape)
	add_child(hurt_box)
