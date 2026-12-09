class_name SeraphinaHairBolt
extends Node3D
## Linear venom bolt fired from Seraphina's Medusa snake-hair or tail tips.

signal impacted(bolt: SeraphinaHairBolt)

const BOLT_TEXTURE := preload("res://assets/sprites/enemies/firefly/firefly_spark_mote.png")
const BOLT_HIT_RADIUS_METERS := 0.42
const BOLT_HEIGHT_METERS := 0.95
const BOLT_SPRITE_PIXEL_SIZE := 0.0085
const BOLT_TAIL_LENGTH_METERS := 0.95
const BOLT_TAIL_WIDTH_METERS := 0.24
const TOXIC_CORE_COLOR := Color(0.55, 1.0, 0.48, 0.96)
const TOXIC_TRAIL_COLOR := Color(0.24, 0.9, 0.34, 0.58)
const CRIMSON_CORE_COLOR := Color(1.0, 0.42, 0.34, 0.96)
const CRIMSON_TRAIL_COLOR := Color(0.95, 0.18, 0.24, 0.58)

var _source: Node
var _source_team: int = CombatTeams.ENEMY
var _direction: Vector3 = Vector3.BACK
var _speed_meters: float = 15.0
var _max_range_meters: float = 13.5
var _traveled_meters: float = 0.0
var _damage_hp: float = 1.5
var _is_crimson: bool = false
var _done: bool = false

var _hitbox: HitBox
var _core_sprite: Sprite3D
var _trail_mesh: MeshInstance3D


static func spawn_in(
	parent: Node,
	source: Node,
	origin: Vector3,
	direction: Vector3,
	speed_meters: float,
	max_range_meters: float,
	damage_hp: float,
	is_crimson: bool,
	active_bolts: Array[SeraphinaHairBolt],
) -> void:
	if not is_instance_valid(parent):
		return
	var bolt := new()
	bolt.setup(
		source,
		CombatTeams.ENEMY,
		origin,
		direction,
		speed_meters,
		max_range_meters,
		damage_hp,
		is_crimson
	)
	bolt.impacted.connect(func(b: SeraphinaHairBolt) -> void: active_bolts.erase(b))
	parent.add_child(bolt)
	active_bolts.append(bolt)


static func spawn_fan_in(
	parent: Node,
	source: Node,
	origin: Vector3,
	base_angle: float,
	spread_deg: float,
	speed_meters: float,
	max_range_meters: float,
	damage_hp: float,
	is_crimson: bool,
	active_bolts: Array[SeraphinaHairBolt],
) -> void:
	var spread_rad := deg_to_rad(spread_deg)
	for offset: float in [-spread_rad, 0.0, spread_rad]:
		var ang := base_angle + offset
		spawn_in(
			parent,
			source,
			origin,
			Vector3(sin(ang), 0.0, cos(ang)),
			speed_meters,
			max_range_meters,
			damage_hp,
			is_crimson,
			active_bolts
		)


func setup(
	source: Node,
	team: int,
	start_pos: Vector3,
	direction: Vector3,
	speed_meters: float,
	max_range_meters: float,
	damage_hp: float,
	is_crimson: bool = false,
) -> void:
	_source = source
	_source_team = team
	position = Vector3(start_pos.x, maxf(start_pos.y, BOLT_HEIGHT_METERS), start_pos.z)
	var flat_dir := Vector3(direction.x, 0.0, direction.z)
	_direction = flat_dir.normalized() if not flat_dir.is_zero_approx() else Vector3.BACK
	_speed_meters = maxf(2.0, speed_meters)
	_max_range_meters = maxf(1.0, max_range_meters)
	_damage_hp = maxf(0.0, damage_hp)
	_is_crimson = is_crimson


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	_build_visual()
	_build_hitbox()
	_orient_visual()


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := maxf(0.0, delta)
	var move_dist := _speed_meters * step
	global_position += _direction * move_dist
	_traveled_meters += move_dist
	if is_instance_valid(_core_sprite):
		_core_sprite.rotation.z += step * 10.0
	if _traveled_meters >= _max_range_meters:
		cancel()


func cancel() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(_hitbox):
		_hitbox.end_attack()
		_hitbox.monitoring = false
	impacted.emit(self)
	queue_free()


func _on_damage_applied(_damage: DamageContext, _target: Node, _applied_hp: float) -> void:
	cancel()


func _build_visual() -> void:
	_core_sprite = Sprite3D.new()
	_core_sprite.name = "BoltCore"
	_core_sprite.texture = BOLT_TEXTURE
	_core_sprite.pixel_size = BOLT_SPRITE_PIXEL_SIZE
	_core_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_core_sprite.no_depth_test = true
	_core_sprite.shaded = false
	_core_sprite.modulate = CRIMSON_CORE_COLOR if _is_crimson else TOXIC_CORE_COLOR
	add_child(_core_sprite)

	_trail_mesh = MeshInstance3D.new()
	_trail_mesh.name = "BoltTrail"
	_trail_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(BOLT_TAIL_WIDTH_METERS, BOLT_TAIL_LENGTH_METERS)
	quad.orientation = PlaneMesh.FACE_Y
	_trail_mesh.mesh = quad
	_trail_mesh.position = Vector3(0.0, -0.35, -BOLT_TAIL_LENGTH_METERS * 0.45)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = CRIMSON_TRAIL_COLOR if _is_crimson else TOXIC_TRAIL_COLOR
	_trail_mesh.material_override = mat
	add_child(_trail_mesh)


func _build_hitbox() -> void:
	_hitbox = HitBox.new()
	_hitbox.name = "BoltHitBox"
	_hitbox.actor = _source if is_instance_valid(_source) else self
	_hitbox.team = _source_team
	_hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
	_hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
	_hitbox.monitoring = true
	_hitbox.monitorable = false

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = BOLT_HIT_RADIUS_METERS
	col.shape = sphere
	_hitbox.add_child(col)
	add_child(_hitbox)

	_hitbox.damage_applied.connect(_on_damage_applied)
	if _damage_hp > 0.0:
		var ctx := DamageContext.new()
		ctx.source = _source if is_instance_valid(_source) else self
		ctx.source_team = _source_team
		ctx.base_amount_hp = _damage_hp
		ctx.amount_hp = _damage_hp
		ctx.tag = DamageContext.POISON_CONTACT_TAG
		ctx.origin = global_position
		_hitbox.begin_attack_with_context(ctx, HitBox.RehitPolicy.ONCE_PER_ATTACK)


func _orient_visual() -> void:
	if is_instance_valid(_trail_mesh):
		var yaw := atan2(_direction.x, _direction.z)
		_trail_mesh.rotation.y = yaw
		var back_offset := -_direction * (BOLT_TAIL_LENGTH_METERS * 0.45)
		_trail_mesh.position = Vector3(back_offset.x, -0.25, back_offset.z)
