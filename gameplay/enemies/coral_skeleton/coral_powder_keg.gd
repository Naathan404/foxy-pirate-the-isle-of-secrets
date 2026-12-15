class_name CoralPowderKeg
extends Node3D
## A powder keg the elite coral skeleton lobs. It lands, sits with a lit fuse while its ring
## fills, then blows up and hurts whoever is still inside the ring.

const BLAST_SOUND_DB := -6.0
const BLAST_SOUND := preload("res://assets/audio/enemies/powder_blast.wav")
const VFX := preload("res://gameplay/enemies/coral_skeleton/coral_skeleton_vfx.tscn")
## The same barrel art and blast the Blubberbeard boss uses.
const BARREL_SHEET := preload("res://assets/sprites/bosses/blubberbeard/powder_barrel_sheet.png")
const EXPLOSION := preload("res://gameplay/bosses/blubberbeard/powder_explosion_vfx.tscn")
const SHEET_COLUMNS := 4
const SHEET_ROWS := 2
const BARREL_PIXEL_SIZE := 0.01484
const BARREL_HALF_HEIGHT_METERS := 1.45
const FRAME_SPIN_COUNT := 4
const FRAME_FUSE_LIT := 4
const FRAME_FUSE_GLOWING := 5
const FRAME_FUSE_RUPTURE := 6
const FUSE_GLOWING_AT := 0.4
const FUSE_RUPTURE_AT := 0.72
const FUSE_SWELL_START := 0.35
const FUSE_SWELL_AMOUNT := 0.16
const WOBBLE_START := 0.45
const WOBBLE_AMOUNT := 0.06
const WOBBLE_HZ := 44.0
const SPIN_FRAMES_PER_SECOND := 8.0
## The boss's barrel is huge; this one is a smaller lob.
const KEG_SCALE := 0.4
## The boss blast art is made for a ring about this wide.
const BLAST_ART_RADIUS_METERS := 2.5
const SHADOW_OFFSET := 0.025
const KEG_RADIUS_METERS := 0.3
const RING_LIFT_METERS := 0.04
const RING_START_SCALE := 0.35
const RING_THICKNESS_METERS := 0.1
const BLAST_HEIGHT_METERS := 1.6
const BLAST_MAX_HITS := 8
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

var _sprite: Sprite3D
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
		_sprite.frame = int(_elapsed * SPIN_FRAMES_PER_SECOND) % FRAME_SPIN_COUNT
		_update_shadow()
		if t >= 1.0:
			_land()
		return
	var fuse_progress := clampf((_elapsed - _flight_seconds) / _fuse_seconds, 0.0, 1.0)
	_animate_fuse(fuse_progress)
	_update_ring(fuse_progress)
	if fuse_progress >= 1.0:
		_explode()


func _land() -> void:
	_landed = true
	global_position = _target
	_sprite.position = Vector3.UP * BARREL_HALF_HEIGHT_METERS * KEG_SCALE
	_update_shadow()
	_sprite.frame = FRAME_FUSE_LIT
	_spawn_effect(&"dust", _target)


func _build_visuals() -> void:
	_sprite = Sprite3D.new()
	_sprite.name = "Keg"
	_sprite.texture = BARREL_SHEET
	_sprite.hframes = SHEET_COLUMNS
	_sprite.vframes = SHEET_ROWS
	_sprite.pixel_size = BARREL_PIXEL_SIZE
	_sprite.scale = Vector3.ONE * KEG_SCALE
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)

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


## Lit, then glowing seams, then about to rupture; it swells and shakes as it nears the end.
func _animate_fuse(fuse_progress: float) -> void:
	if fuse_progress < FUSE_GLOWING_AT:
		_sprite.frame = FRAME_FUSE_LIT
	elif fuse_progress < FUSE_RUPTURE_AT:
		_sprite.frame = FRAME_FUSE_GLOWING
	else:
		_sprite.frame = FRAME_FUSE_RUPTURE
	var swell := 1.0 + FUSE_SWELL_AMOUNT * maxf(0.0, (fuse_progress - FUSE_SWELL_START) / 0.65)
	var wobble := (
		sin((_elapsed - _flight_seconds) * WOBBLE_HZ)
		* WOBBLE_AMOUNT
		* maxf(0.0, (fuse_progress - WOBBLE_START) / 0.55)
	)
	_sprite.position = Vector3(wobble, BARREL_HALF_HEIGHT_METERS * KEG_SCALE * swell, 0.0)
	_sprite.scale = Vector3(swell + wobble * 0.3, swell, 1.0) * KEG_SCALE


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
	_spawn_explosion()
	queue_free()


func _spawn_explosion() -> void:
	var parent := get_parent()
	if not is_instance_valid(parent) or parent.is_queued_for_deletion():
		return
	var effect := EXPLOSION.instantiate() as Node3D
	parent.add_child(effect)
	effect.global_position = _target
	effect.scale = Vector3.ONE * (_radius / BLAST_ART_RADIUS_METERS)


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
