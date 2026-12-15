class_name CoralPowderKeg
extends Node3D
## A powder keg the elite coral skeleton lobs. It lands, sits with a lit fuse while its ring
## fills, then blows up and hurts whoever is still inside the ring.

const BLAST_SOUND_DB := -6.0
const BLAST_SOUND := preload("res://assets/audio/enemies/powder_blast.wav")
const VFX := preload("res://gameplay/enemies/coral_skeleton/coral_skeleton_vfx.tscn")
const SHADOW_OFFSET := 0.025
const RING_LIFT_METERS := 0.04
const RING_START_SCALE := 0.35
const RING_THICKNESS_METERS := 0.1
const BLAST_HEIGHT_METERS := 1.6
const BLAST_MAX_HITS := 8
const KEG_RADIUS_METERS := 0.3
const KEG_HEIGHT_METERS := 0.56
const KEG_SPIN_RADIANS_PER_SECOND := 7.0
const BLINK_SLOW_HZ := 3.0
const BLINK_FAST_HZ := 14.0
const KEG_COLOR := Color(0.36, 0.2, 0.1, 1.0)
const KEG_HOT_COLOR := Color(1.0, 0.35, 0.12, 1.0)
const RING_COLOR := Color(1.0, 0.3, 0.1, 0.6)

var _source: Node
var _source_team: int = CombatTeams.ENEMY
var _start: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _flight_seconds: float = 0.8
var _arc_height: float = 3.0
var _fuse_seconds: float = 1.2
var _radius: float = 2.0
var _damage: float = 2.0
var _elapsed: float = 0.0
var _landed: bool = false
var _exploded: bool = false
var _blink_phase: float = 0.0

var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _shadow: MeshInstance3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D


func setup(
	owner_node: Node,
	owner_team: int,
	start_position: Vector3,
	target_ground: Vector3,
	flight_seconds: float,
	arc_height: float,
	fuse_seconds: float,
	blast_radius: float,
	blast_damage: float
) -> void:
	_source = owner_node
	_source_team = owner_team
	_start = start_position
	_target = target_ground
	_flight_seconds = maxf(0.15, flight_seconds)
	_arc_height = maxf(0.5, arc_height)
	_fuse_seconds = maxf(0.2, fuse_seconds)
	_radius = maxf(0.4, blast_radius)
	_damage = maxf(0.0, blast_damage)


func _ready() -> void:
	add_to_group(TimeDilation.GROUP)
	global_position = _start
	_build_visuals()
	_update_ring(0.0)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	var step := maxf(0.0, delta)
	_elapsed += step
	if not _landed:
		var t := minf(1.0, _elapsed / _flight_seconds)
		global_position = _start.lerp(_target, t) + Vector3.UP * sin(PI * t) * _arc_height
		_mesh.rotate_x(KEG_SPIN_RADIANS_PER_SECOND * step)
		_update_shadow()
		if t >= 1.0:
			_land()
		return
	var fuse_progress := clampf((_elapsed - _flight_seconds) / _fuse_seconds, 0.0, 1.0)
	_blink_phase += step * lerpf(BLINK_SLOW_HZ, BLINK_FAST_HZ, fuse_progress) * TAU
	var lit := 0.5 + 0.5 * sin(_blink_phase)
	_material.albedo_color = KEG_COLOR.lerp(KEG_HOT_COLOR, lit)
	_material.emission = KEG_HOT_COLOR * lit
	_update_ring(fuse_progress)
	if fuse_progress >= 1.0:
		_explode()


func _land() -> void:
	_landed = true
	global_position = _target + Vector3.UP * (KEG_HEIGHT_METERS * 0.5)
	_mesh.rotation = Vector3.ZERO
	_update_shadow()
	_material.emission_enabled = true
	_spawn_effect(&"dust", _target)


func _build_visuals() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = KEG_COLOR
	_material.emission = Color.BLACK
	var barrel := CylinderMesh.new()
	barrel.top_radius = KEG_RADIUS_METERS
	barrel.bottom_radius = KEG_RADIUS_METERS
	barrel.height = KEG_HEIGHT_METERS
	barrel.material = _material
	_mesh = MeshInstance3D.new()
	_mesh.name = "Keg"
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.mesh = barrel
	add_child(_mesh)

	var shadow_material := StandardMaterial3D.new()
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.albedo_color = Color(0.03, 0.02, 0.02, 0.42)
	var shadow_disc := SphereMesh.new()
	shadow_disc.radius = KEG_RADIUS_METERS * 1.2
	shadow_disc.height = KEG_RADIUS_METERS * 2.4
	shadow_disc.material = shadow_material
	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.mesh = shadow_disc
	_shadow.top_level = true
	add_child(_shadow)

	_ring_material = StandardMaterial3D.new()
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.albedo_color = RING_COLOR
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.1, _radius - RING_THICKNESS_METERS)
	torus.outer_radius = _radius
	torus.rings = 28
	torus.ring_segments = 6
	torus.material = _ring_material
	_ring = MeshInstance3D.new()
	_ring.name = "BlastRing"
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.mesh = torus
	_ring.top_level = true
	add_child(_ring)
	_ring.global_position = _target + Vector3.UP * RING_LIFT_METERS


func _update_shadow() -> void:
	var height := maxf(0.0, global_position.y - _target.y)
	var size := clampf(1.0 - height * 0.08, 0.4, 1.0)
	_shadow.global_position = Vector3(
		global_position.x, _target.y + SHADOW_OFFSET, global_position.z
	)
	_shadow.scale = Vector3(size, 0.02, size)


## The ring grows to the blast's full size as the fuse burns down.
func _update_ring(fuse_progress: float) -> void:
	var ring_scale := lerpf(RING_START_SCALE, 1.0, fuse_progress)
	_ring.global_position = _target + Vector3.UP * RING_LIFT_METERS
	_ring.scale = Vector3(ring_scale, 1.0, ring_scale)


func _explode() -> void:
	_exploded = true
	get_node("/root/AudioManager").play_sfx_3d(BLAST_SOUND, _target, BLAST_SOUND_DB, 1.0)
	_deal_blast_damage()
	for effect_kind: StringName in [&"blast", &"smoke"]:
		_spawn_effect(effect_kind, _target + Vector3.UP * 0.3)
	queue_free()


func _spawn_effect(effect_kind: StringName, at: Vector3) -> void:
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var effect := VFX.instantiate()
	effect.effect = effect_kind
	parent.add_child(effect)
	effect.global_position = at


func _deal_blast_damage() -> void:
	if _damage <= 0.0 or not is_inside_tree():
		return
	var shape := CylinderShape3D.new()
	shape.radius = _radius
	shape.height = BLAST_HEIGHT_METERS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, _target + Vector3.UP * BLAST_HEIGHT_METERS * 0.5)
	query.collision_mask = CombatLayers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in get_world_3d().direct_space_state.intersect_shape(query, BLAST_MAX_HITS):
		var hurtbox := hit.get("collider") as HurtBox
		if hurtbox == null:
			continue
		var away := hurtbox.global_position - _target
		away.y = 0.0
		var context := DamageContext.new()
		context.source = _source if is_instance_valid(_source) else self
		context.source_team = _source_team
		context.base_amount_hp = _damage
		context.amount_hp = _damage
		context.tag = &"projectile"
		context.direction = away.normalized() if not away.is_zero_approx() else Vector3.BACK
		hurtbox.take_damage(context)
