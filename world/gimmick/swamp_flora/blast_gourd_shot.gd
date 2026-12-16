extends Node3D
## The flying gourd of a BlastGourd. It damages monsters only: Foxy, scenery, mechanisms and
## other plants are left alone, so a shot cannot solve a puzzle or hurt the one who fired it.

signal exploded(position: Vector3)

const TEXTURE := preload("res://assets/sprites/gimmick/swamp_flora/Blast_Gourd_Shot.png")
const EXPLOSION := preload("res://gameplay/bosses/blubberbeard/powder_explosion_vfx.tscn")
const BLAST_SOUND := preload("res://assets/audio/enemies/powder_blast.wav")
const BLAST_SOUND_DB := -8.0
## The borrowed blast art is drawn for a ring about this wide.
const BLAST_ART_RADIUS_METERS := 2.5
const BLAST_HEIGHT_METERS := 2.4
const BLAST_MAX_HITS := 32
const CONTACT_RADIUS_METERS := 0.45
const CONTACT_MAX_HITS := 8
const PIXEL_SIZE := 0.0075
const SPIN_RADIANS_PER_SECOND := 14.0

var _source: Node
var _direction := Vector3.FORWARD
var _speed_mps := 14.0
var _range_meters := 10.0
var _radius_meters := 3.0
var _damage_hp := 6.0
var _excluded: Array[RID] = []
var _travelled_meters := 0.0
var _exploded := false
var _contact_query := PhysicsShapeQueryParameters3D.new()
var _sprite := Sprite3D.new()


func configure(
	source: Node,
	direction: Vector3,
	speed_mps: float,
	range_meters: float,
	radius_meters: float,
	damage_hp: float,
	excluded: Array[RID]
) -> void:
	_source = source
	_direction = direction
	_speed_mps = speed_mps
	_range_meters = range_meters
	_radius_meters = radius_meters
	_damage_hp = damage_hp
	_excluded = excluded


func _ready() -> void:
	_sprite.texture = TEXTURE
	_sprite.pixel_size = PIXEL_SIZE
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(_sprite)
	var sphere := SphereShape3D.new()
	sphere.radius = CONTACT_RADIUS_METERS
	_contact_query.shape = sphere
	_contact_query.collision_mask = CombatLayers.WORLD | CombatLayers.ENEMY_HURTBOX
	_contact_query.collide_with_areas = true
	_contact_query.exclude = _excluded


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	# Sub-steps no longer than the contact radius keep a slow frame from skipping a thin wall.
	var remaining := minf(_speed_mps * delta, _range_meters - _travelled_meters)
	while remaining > 0.0:
		var step := minf(remaining, CONTACT_RADIUS_METERS)
		remaining -= step
		_travelled_meters += step
		global_position += _direction * step
		if _touches_obstacle():
			_explode()
			return
	_sprite.rotate_z(SPIN_RADIANS_PER_SECOND * delta)
	if _travelled_meters >= _range_meters:
		_explode()


func _touches_obstacle() -> bool:
	_contact_query.transform = Transform3D(Basis.IDENTITY, global_position)
	var space := get_world_3d().direct_space_state
	for hit: Dictionary in space.intersect_shape(_contact_query, CONTACT_MAX_HITS):
		var area := hit.get("collider") as Area3D
		if area == null or _is_monster_hurtbox(area):
			return true
	return false


func _is_monster_hurtbox(area: Area3D) -> bool:
	var hurtbox := area as HurtBox
	return (
		hurtbox != null
		and hurtbox.enabled
		and hurtbox.team == CombatTeams.ENEMY
		and is_instance_valid(hurtbox.actor)
		and not hurtbox.actor is DestructibleProp
	)


func _explode() -> void:
	_exploded = true
	_deal_blast_damage()
	get_node("/root/AudioManager").play_sfx_3d(BLAST_SOUND, global_position, BLAST_SOUND_DB, 1.15)
	var effect := EXPLOSION.instantiate() as Node3D
	get_parent().add_child(effect)
	effect.global_position = global_position
	effect.scale = Vector3.ONE * (_radius_meters / BLAST_ART_RADIUS_METERS)
	exploded.emit(global_position)
	queue_free()


func _deal_blast_damage() -> void:
	var shape := CylinderShape3D.new()
	shape.radius = _radius_meters
	shape.height = BLAST_HEIGHT_METERS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = CombatLayers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit_actors: Array[Node] = []
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, BLAST_MAX_HITS):
		var area := hit.get("collider") as Area3D
		if not _is_monster_hurtbox(area):
			continue
		var hurtbox := area as HurtBox
		if hurtbox.actor in hit_actors:
			continue
		hit_actors.append(hurtbox.actor)
		hurtbox.take_damage(_make_damage(hurtbox))


func _make_damage(hurtbox: HurtBox) -> DamageContext:
	var away := hurtbox.global_position - global_position
	away.y = 0.0
	var damage := DamageContext.new()
	damage.source = _source if is_instance_valid(_source) else self
	damage.source_team = CombatTeams.PLAYER
	damage.base_amount_hp = _damage_hp
	damage.amount_hp = _damage_hp
	damage.grants_chaos = false
	damage.tag = &"projectile"
	damage.origin = global_position
	damage.direction = away.normalized() if not away.is_zero_approx() else _direction
	return damage
