class_name MistyScarecrow
extends MistyRhythmZone
## A scarecrow decoy (Misty room 19). A hit from Foxy sets it spinning and rattling for
## `active_seconds`: every enemy within `lure_meters` leaves Foxy and goes for the scarecrow.
## Its bamboo arms lash everyone in the circle, Foxy too, every `lash_seconds`.
## It breaks after `uses` hits; the wind may also spin it now and then, which costs nothing.

const HURT_BOX_SIZE := Vector3(1.2, 2.4, 1.2)
const WOBBLE_PER_SECOND := 2.5
const WOBBLE_SQUASH := 0.35
const SPIN_FRAMES_PER_SECOND := 10.0

@export_range(1.0, 30.0, 0.5, "suffix:m") var lure_meters: float = 10.0
@export_range(0.0, 20.0, 0.5) var lash_damage_hp: float = 2.0
@export_range(0.0, 10.0, 0.5) var player_lash_damage_hp: float = 1.0
@export_range(0.2, 5.0, 0.1, "suffix:s") var lash_seconds: float = 1.0
@export_range(1, 10) var uses: int = 2
@export_group("Look")
## Frames shown in turn while it spins. Same frame size as the standing art on `Visual`.
@export var spin_textures: Array[Texture2D] = []
@export var broken_texture: Texture2D

var _lured: Array[EnemyBase] = []
var _lash_left := 0.0
var _spin_time := 0.0
var _visual: Node3D
var _hurt_box: HurtBox
var _standing_texture: Texture2D

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	trigger = Trigger.MANUAL
	_visual = get_node_or_null("Visual") as Node3D
	if _visual is Sprite3D:
		_standing_texture = (_visual as Sprite3D).texture
	_build_hurt_box()
	super()


## Only Foxy's hits start it: enemies swinging at a spinning scarecrow must not restart it.
func receive_damage(damage: DamageContext) -> float:
	if damage != null and damage.source_team == CombatTeams.PLAYER:
		trigger_now()
	return 0.0


func is_broken() -> bool:
	return uses <= 0


func set_off() -> bool:
	return not is_broken() and super()


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	if new_phase == Phase.REST:
		_cue.reset()
	else:
		_cue.finish()
	if new_phase == Phase.ACTIVE:
		_lash_left = 0.0
		_spin_time = 0.0
		if not went_off_alone:
			_cue.count_use()
		_lured.clear()
		for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
			var enemy := node as EnemyBase
			if enemy == null or enemy.dead or enemy.is_in_group(BOSS_GROUP):
				continue
			if enemy.global_position.distance_to(global_position) <= lure_meters:
				_lured.append(enemy)
		return
	if new_phase == Phase.REST and _spin_time > 0.0:
		_release()
		if not went_off_alone:
			uses -= 1
		if is_broken():
			_break()


func _while_active(delta: float) -> void:
	_spin_time += delta
	if _visual is Sprite3D and not spin_textures.is_empty():
		var frame := int(_spin_time * SPIN_FRAMES_PER_SECOND) % spin_textures.size()
		(_visual as Sprite3D).texture = spin_textures[frame]
	elif _visual != null:
		_visual.scale.x = 1.0 - WOBBLE_SQUASH * absf(sin(_spin_time * TAU * WOBBLE_PER_SECOND))
	for enemy: EnemyBase in _lured:
		if is_instance_valid(enemy) and not enemy.dead and enemy.target != self:
			enemy.set_target(self)
	_lash_left -= delta
	if _lash_left > 0.0:
		return
	_lash_left = lash_seconds
	for body: Node3D in bodies_inside():
		if body is Player:
			(body as Player).receive_damage(_make_damage(player_lash_damage_hp, global_position))
		elif body is EnemyBase:
			(body as EnemyBase).receive_damage(_make_damage(lash_damage_hp, global_position))


func _release() -> void:
	if _visual != null:
		_visual.scale.x = 1.0
	if _visual is Sprite3D and _standing_texture != null:
		(_visual as Sprite3D).texture = _standing_texture
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	for enemy: EnemyBase in _lured:
		if is_instance_valid(enemy) and not enemy.dead and enemy.target == self:
			enemy.set_target(player if player != null and not player.dead else null)
	_lured.clear()


func _break() -> void:
	set_physics_process(false)
	_hurt_box.queue_free()
	_cue.finish()
	if _visual is Sprite3D and broken_texture != null:
		(_visual as Sprite3D).texture = broken_texture
	elif _visual != null:
		# Topples and stays down as a broken scarecrow.
		create_tween().tween_property(_visual, "rotation:z", deg_to_rad(80.0), 0.4)


func _build_hurt_box() -> void:
	_hurt_box = HurtBox.new()
	_hurt_box.actor = self
	_hurt_box.team = CombatTeams.NONE
	_hurt_box.collision_layer = CombatLayers.PLAYER_HURTBOX | CombatLayers.ENEMY_HURTBOX
	_hurt_box.collision_mask = 0
	_hurt_box.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = HURT_BOX_SIZE
	shape.shape = box
	shape.position.y = HURT_BOX_SIZE.y * 0.5
	_hurt_box.add_child(shape)
	add_child(_hurt_box)
