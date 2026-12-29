class_name MistyCoffin
extends MistyGimmickProp
## A sailor's coffin of the Misty graveyard raid (room 24). It rises from the ground with wave
## `appear_wave` and lets one monster out beside it every `spawn_seconds` until Foxy breaks it.
## The raid counts it among its enemies, so no wave ends while one of its coffins stands.
##
## Without a `stage` it guards `pillars` instead (room 41): it rises when Foxy lights
## one and sinks for good once all stay lit. Broken, it is back after `return_seconds`, as
## soon as a pillar burns.

const RISE_DEPTH_METERS := 2.6
const RISE_SECONDS := 0.6
const SPAWN_COLOR := Color(1.0, 0.45, 0.32)
const PLAYER_GROUP := &"player"
const ENEMY_GROUP := &"enemy"
## A rising coffin turns solid only once nobody stands inside it.
const CLEAR_METERS := 1.9

@export var stage: RaidStage
@export var pillars: Array[MistySustainPillar] = []
## Raises the monsters of a coffin that has no `stage`.
@export var spawner: RaidGroundSpawner
@export_range(1.0, 60.0, 0.5, "suffix:s") var return_seconds: float = 9.0
@export_range(1, 16) var appear_wave: int = 1
@export_range(1.0, 30.0, 0.5, "suffix:s") var spawn_seconds: float = 5.0
## Let out in turn, starting over at the end.
@export var monsters: Array[PackedScene] = []
@export_range(0.5, 5.0, 0.1, "suffix:m") var spawn_distance_meters: float = 2.6
## It waits while this many of its own monsters are alive, so a coffin left alone cannot flood
## the room.
@export_range(1, 10) var max_alive: int = 3
## Shown once half of its health is gone. Same frame as the whole one.
@export var cracked_texture: Texture2D

var _until_spawn := 0.0
var _released := 0
var _own: Array[EnemyBase] = []
var _whole_texture: Texture2D
var _can_rise := true


func _ready() -> void:
	super()
	set_physics_process(false)
	_whole_texture = _sprite.texture
	_bury()
	if stage != null:
		spawner = stage.spawner
		stage.wave_started.connect(_on_wave_started)
		return
	for pillar: MistySustainPillar in pillars:
		pillar.lit_changed.connect(_on_pillar_lit_changed)
		pillar.settled.connect(_on_pillar_settled)


func is_risen() -> bool:
	return is_physics_processing()


func _physics_process(delta: float) -> void:
	_own = _own.filter(
		func(enemy: Variant) -> bool: return is_instance_valid(enemy) and not enemy.dead
	)
	if _own.size() >= max_alive:
		return
	_until_spawn -= delta
	_cue.dial(1.0 - _until_spawn / spawn_seconds, SPAWN_COLOR)
	if _until_spawn <= 0.0:
		_until_spawn = spawn_seconds
		_let_one_out()


func _apply_damage(amount_hp: float, damage: DamageContext = null) -> float:
	if stage == null and amount_hp >= _health.get_current_hp():
		return _break_for_a_while()
	var applied := super(amount_hp, damage)
	if applied > 0.0 and _health.get_current_hp() <= max_hp * 0.5:
		_sprite.texture = cracked_texture
	return applied


func _let_one_out() -> void:
	var spec := RaidSpawnSpec.new()
	spec.scene = monsters[_released % monsters.size()]
	spec.anchor = RaidSpawnSpec.Anchor.ISLAND_CENTER
	# Left, right, then in front of the lid.
	var side := Vector3.FORWARD.rotated(Vector3.UP, TAU * (_released % 3 + 1) / 4.0)
	var at := global_position + side * spawn_distance_meters - spawner.global_position
	spec.offset_meters = Vector2(at.x, at.z)
	_released += 1
	var enemy: EnemyBase = await spawner.spawn_extra(spec)
	if enemy != null:
		_own.append(enemy)


func _on_wave_started(number: int) -> void:
	if number == appear_wave:
		stage.hold_for(self)
		_rise()


func _on_pillar_lit_changed(lit: bool) -> void:
	if lit:
		_rise_if_ready()


func _rise_if_ready() -> void:
	if _can_rise and _is_needed():
		_can_rise = false
		_rise()


func _on_pillar_settled() -> void:
	if _is_needed():
		return
	set_physics_process(false)
	_bury()


## Whether some pillar it guards can still go dark.
func _is_needed() -> bool:
	return pillars.any(func(pillar: MistySustainPillar) -> bool: return not pillar.is_settled())


func _break_for_a_while() -> float:
	var applied_hp := _health.get_current_hp()
	_play_material_sound(true)
	_spawn_smoke(destroy_smoke_amount)
	_spawn_fragments()
	set_physics_process(false)
	_bury()
	_health.set_current_hp(max_hp)
	_sprite.texture = _whole_texture
	create_tween().tween_callback(_come_back).set_delay(return_seconds)
	return applied_hp


func _come_back() -> void:
	_can_rise = true
	if pillars.any(func(pillar: MistySustainPillar) -> bool: return pillar.is_lit()):
		_rise_if_ready()


func _bury() -> void:
	visual_root.hide()
	_hurtbox.enabled = false
	_set_movement_collision_disabled(true)
	_cue.finish()


func _rise() -> void:
	var rest := visual_root.position
	visual_root.position = rest + Vector3.DOWN * RISE_DEPTH_METERS
	visual_root.show()
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual_root, "position", rest, RISE_SECONDS)
	await tween.finished
	if stage == null and not _is_needed():
		_bury()
		return
	_hurtbox.enabled = true
	_until_spawn = spawn_seconds
	_cue.reset()
	set_physics_process(true)
	while _is_someone_inside():
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	_set_movement_collision_disabled(false)


func _is_someone_inside() -> bool:
	var tree := get_tree()
	var bodies := tree.get_nodes_in_group(PLAYER_GROUP) + tree.get_nodes_in_group(ENEMY_GROUP)
	return bodies.any(
		func(body: Node3D) -> bool:
			var offset := body.global_position - global_position
			return Vector2(offset.x, offset.z).length() < CLEAR_METERS
	)
