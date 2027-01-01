class_name MistyStrike
extends Node3D
## Base of all its attacks. A strike hurts only inside the marked ground and only while it lands,
## and tells the skeleton when it caught somebody.

const HIT_HEIGHT_METERS := 1.8
const MAX_HITS := 4
## Where the brushed edge of a warning circle is drawn on average, as a share of its radius.
const DRAWN_EDGE_SHARE := 0.97

var _source: MistySkeleton
var _team: int = CombatTeams.ENEMY
var _damage := 1.0
var _tag: StringName = &"normal"
## How hard it throws its victim away from the middle of the strike, 1 being a usual hit, and how
## much of that goes upwards.
var _push := 0.0
var _hop_ratio := 1.0
var _hit_actors: Dictionary[int, bool] = {}
var _reach := CylinderShape3D.new()


func _init() -> void:
	_reach.height = HIT_HEIGHT_METERS


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)


func _setup_source(source: MistySkeleton) -> void:
	_source = source
	_team = source.team
	_damage = source.data.attack_damage


## The skeleton was interrupted before the strike landed.
func cancel() -> void:
	pass


## Hurts everyone whose feet are inside the warning circle of `radius` around `at`, once per strike.
## A body is much wider than its feet, so touching the hurtbox alone is not enough: outside the
## drawn edge is always safe. Returns who was hurt.
func _hit_around(at: Vector3, radius: float, direction: Vector3) -> Array[Node]:
	var hurt: Array[Node] = []
	var edge := radius * DRAWN_EDGE_SHARE
	_reach.radius = edge
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _reach
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * HIT_HEIGHT_METERS * 0.5)
	query.collision_mask = CombatLayers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_HITS):
		var hurtbox := hit["collider"] as HurtBox
		if hurtbox == null or not is_instance_valid(hurtbox.actor):
			continue
		var actor := hurtbox.actor
		if _hit_actors.has(actor.get_instance_id()):
			continue
		var feet := (actor as Node3D).global_position - at
		if Vector2(feet.x, feet.z).length() > edge:
			continue
		var damage := DamageContext.new()
		damage.source = _source if is_instance_valid(_source) else self
		damage.source_team = _team
		damage.origin = at
		damage.direction = direction
		damage.base_amount_hp = _damage
		damage.amount_hp = _damage
		damage.tag = _tag
		damage.knockback_multiplier = _push
		damage.knockback_hop_ratio = _hop_ratio
		if hurtbox.take_damage(damage) <= 0.0:
			continue
		_hit_actors[actor.get_instance_id()] = true
		hurt.append(actor)
		if is_instance_valid(_source):
			_source.note_caught(actor as Node3D)
	return hurt
