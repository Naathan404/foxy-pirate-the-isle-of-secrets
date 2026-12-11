class_name SeraphinaThornRing
extends Node3D
## Breakable mangrove thorn-root ring for Clinging Grasp and alternating Desperate Embrace waves.

signal ring_cleared(ring: SeraphinaThornRing)

const ELITE_ROOTS_SHEET := preload(
	"res://assets/sprites/enemies/venom_vine/venom_vine_elite_roots.png"
)

const TOTAL_RING_SLOTS := 12
const GAP_SLOT_SPAN := 2
const HITS_TO_BREAK_SEGMENT := 2
const VISUAL_RADIUS_METERS := 0.95
const HITBOX_RADIUS_METERS := 0.72
const HURTBOX_RADIUS_METERS := 0.92
const HITBOX_HEIGHT_METERS := 1.65
const MOUND_DESIGN_SPAN_PX := 315.0
const SPRITE_BASE_OFFSET_Y := 152.0
const FRAME_EMERGE := 5
const FRAME_PEAK := 6
const FRAME_RETRACT := 7
const GROUND_OFFSET_METERS := 0.035
const EMERGE_SECONDS := 0.22
const HITBOX_ACTIVE_SECONDS := 0.45
const RETRACT_SECONDS := 0.25
const ARC_GROUP_COUNT := 3
const ARC_SEGMENTS_PER_GROUP := 2
const MUD_ESCAPE_BUFFER_METERS := 1.4

var _source: Node
var _remaining_seconds: float = 4.5
var _retracting: bool = false
var _retract_left: float = 0.0
var _segments: Array[BreakableRootSegment] = []
var _gap_angles := PackedFloat32Array()
var _gap_width_meters: float = 0.0
var _is_crimson: bool = false
var _pending_angles: Array[float] = []
var _ring_center: Vector3 = Vector3.ZERO
var _ring_radius: float = 6.5


class BreakableRootSegment:
	extends Node3D

	const FLASH_DECAY_PER_SEC := 6.0

	var hits_remaining: int = 2
	var broken: bool = false
	var sprite: Sprite3D
	var hitbox: HitBox
	var hurtbox: HurtBox
	var blocker: StaticBody3D
	var blocker_shape: CollisionShape3D

	var _elapsed_seconds: float = 0.0
	var _active_left: float = 0.0
	var _flash_amount: float = 0.0
	var _base_tint: Color = Color.WHITE

	func setup_segment(
		owner_source: Node,
		world_pos: Vector3,
		damage_hp: float,
		is_crimson: bool,
	) -> void:
		position = world_pos
		_active_left = HITBOX_ACTIVE_SECONDS
		_base_tint = (Color(1.18, 0.76, 0.82, 1.0) if is_crimson else Color(0.95, 1.12, 0.92, 1.0))

		sprite = Sprite3D.new()
		sprite.name = "RootSprite"
		sprite.texture = ELITE_ROOTS_SHEET
		sprite.hframes = 4
		sprite.vframes = 2
		sprite.frame = FRAME_EMERGE
		sprite.offset = Vector2(0.0, SPRITE_BASE_OFFSET_Y)
		sprite.pixel_size = (VISUAL_RADIUS_METERS * 2.0) / MOUND_DESIGN_SPAN_PX
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.position = Vector3(0.0, GROUND_OFFSET_METERS, 0.0)
		sprite.scale = Vector3(1.0, 0.35, 1.0)
		sprite.modulate = _base_tint
		add_child(sprite)

		hitbox = HitBox.new()
		hitbox.name = "RootEruptHitBox"
		hitbox.actor = owner_source if is_instance_valid(owner_source) else self
		hitbox.team = CombatTeams.ENEMY
		hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
		hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
		var hit_col := CollisionShape3D.new()
		var hit_shape := CylinderShape3D.new()
		hit_shape.radius = HITBOX_RADIUS_METERS
		hit_shape.height = HITBOX_HEIGHT_METERS
		hit_col.shape = hit_shape
		hit_col.position = Vector3(0.0, HITBOX_HEIGHT_METERS * 0.5, 0.0)
		hitbox.add_child(hit_col)
		add_child(hitbox)

		if damage_hp > 0.0:
			var ctx := DamageContext.new()
			ctx.source = owner_source if is_instance_valid(owner_source) else self
			ctx.source_team = CombatTeams.ENEMY
			ctx.base_amount_hp = damage_hp
			ctx.amount_hp = damage_hp
			ctx.tag = &"seraphina_thorn_ring"
			ctx.origin = world_pos
			hitbox.begin_attack_with_context(ctx, HitBox.RehitPolicy.ONCE_PER_ATTACK)
			hitbox.sample_shape()

		hurtbox = HurtBox.new()
		hurtbox.name = "RootBreakHurtBox"
		hurtbox.actor = self
		hurtbox.team = CombatTeams.ENEMY
		hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
		hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
		var hurt_col := CollisionShape3D.new()
		var hurt_shape := CylinderShape3D.new()
		hurt_shape.radius = HURTBOX_RADIUS_METERS
		hurt_shape.height = HITBOX_HEIGHT_METERS
		hurt_col.shape = hurt_shape
		hurt_col.position = Vector3(0.0, HITBOX_HEIGHT_METERS * 0.5, 0.0)
		hurtbox.add_child(hurt_col)
		add_child(hurtbox)

		blocker = StaticBody3D.new()
		blocker.name = "RootBarrierBody"
		blocker.collision_layer = CombatLayers.ENEMY_BODY
		blocker.collision_mask = 0
		blocker_shape = CollisionShape3D.new()
		var block_cyl := CylinderShape3D.new()
		block_cyl.radius = HITBOX_RADIUS_METERS
		block_cyl.height = HITBOX_HEIGHT_METERS
		blocker_shape.shape = block_cyl
		blocker_shape.position = Vector3(0.0, HITBOX_HEIGHT_METERS * 0.5, 0.0)
		blocker.add_child(blocker_shape)
		add_child(blocker)

	func _physics_process(delta: float) -> void:
		if broken:
			return
		_elapsed_seconds += delta
		if _active_left > 0.0:
			_active_left -= delta
			if _active_left <= 0.0 and is_instance_valid(hitbox):
				hitbox.end_attack()
				hitbox.monitoring = false

		if _flash_amount > 0.0:
			_flash_amount = maxf(0.0, _flash_amount - delta * FLASH_DECAY_PER_SEC)

		if is_instance_valid(sprite):
			var emerge_t := clampf(_elapsed_seconds / EMERGE_SECONDS, 0.0, 1.0)
			if emerge_t >= 1.0:
				sprite.frame = FRAME_PEAK
			sprite.scale = Vector3(1.06, lerpf(0.35, 1.15, ease(emerge_t, 0.5)), 1.06)
			sprite.modulate = _base_tint.lerp(Color.WHITE, _flash_amount)

	func receive_damage(damage: DamageContext) -> float:
		if broken or damage == null or damage.amount_hp <= 0.0:
			return 0.0
		if damage.source_team != CombatTeams.PLAYER:
			return 0.0
		hits_remaining -= 1
		_flash_amount = 1.0
		if hits_remaining <= 0:
			shatter()
		return damage.amount_hp

	func shatter() -> void:
		if broken:
			return
		broken = true
		disable_combat()
		if is_instance_valid(sprite):
			sprite.frame = FRAME_RETRACT
			sprite.modulate = Color(1.0, 1.0, 1.0, 0.4)
		visible = false
		queue_free()

	func disable_combat() -> void:
		if is_instance_valid(hitbox):
			hitbox.end_attack()
			hitbox.monitoring = false
		if is_instance_valid(hurtbox):
			hurtbox.enabled = false
			hurtbox.set_deferred("monitorable", false)
		if is_instance_valid(blocker_shape):
			blocker_shape.disabled = true


static func compute_ring_layout(
	center_pos: Vector3,
	radius_meters: float,
	gap_count: int,
	mud_zones: Array[MudZone],
) -> Dictionary:
	var best_rotation := 0.0
	var best_score := -INF
	var safe_gaps := maxi(2, gap_count)
	var step := TAU / float(TOTAL_RING_SLOTS)

	for rot_idx in range(TOTAL_RING_SLOTS):
		var rot := float(rot_idx) * step
		var layout := _build_slot_layout(center_pos, radius_meters, safe_gaps, rot)
		var gap_angles: PackedFloat32Array = layout["gap_angles"]
		var dry_score := 0.0
		for ang: float in gap_angles:
			var pt := center_pos + Vector3(cos(ang), 0.0, sin(ang)) * radius_meters
			var dist := _min_distance_to_mud(pt, mud_zones)
			if dist >= MUD_ESCAPE_BUFFER_METERS:
				dry_score += 100.0 + dist
			else:
				dry_score += dist
		if dry_score > best_score:
			best_score = dry_score
			best_rotation = rot

	return _build_slot_layout(center_pos, radius_meters, safe_gaps, best_rotation)


static func _build_slot_layout(
	center_pos: Vector3,
	radius_meters: float,
	gap_count: int,
	rotation_offset: float,
) -> Dictionary:
	var gap_start_slots: Array[int] = []
	for g_idx in range(gap_count):
		var start_slot := int(floor(float(g_idx) * float(TOTAL_RING_SLOTS) / float(gap_count)))
		gap_start_slots.append(start_slot % TOTAL_RING_SLOTS)

	var is_gap_slot: Dictionary[int, bool] = {}
	var gap_angles := PackedFloat32Array()
	var step := TAU / float(TOTAL_RING_SLOTS)

	for start_slot: int in gap_start_slots:
		for offset in range(GAP_SLOT_SPAN):
			is_gap_slot[(start_slot + offset) % TOTAL_RING_SLOTS] = true
		var mid_slot := float(start_slot) + float(GAP_SLOT_SPAN - 1) * 0.5
		gap_angles.append(rotation_offset + mid_slot * step)

	var segment_angles := PackedFloat32Array()
	for slot_idx in range(TOTAL_RING_SLOTS):
		if not is_gap_slot.has(slot_idx):
			segment_angles.append(rotation_offset + float(slot_idx) * step)

	# Gap spans GAP_SLOT_SPAN + 1 inter-slot angles between neighboring segment centers.
	var angular_gap := float(GAP_SLOT_SPAN + 1) * step
	var gap_width_meters := 2.0 * radius_meters * sin(angular_gap * 0.5)
	return {
		"segment_angles": segment_angles,
		"gap_angles": gap_angles,
		"gap_width_meters": gap_width_meters,
		"center": center_pos,
	}


static func _min_distance_to_mud(world_pos: Vector3, mud_zones: Array[MudZone]) -> float:
	if mud_zones.is_empty():
		return 10.0
	var min_clearance := INF
	for mud: MudZone in mud_zones:
		if mud == null or not is_instance_valid(mud) or not mud.enabled:
			continue
		var mud_radius := maxf(mud.size.x, mud.size.y) * 0.5
		var flat_dist := (
			Vector2(world_pos.x - mud.global_position.x, world_pos.z - mud.global_position.z)
			. length()
		)
		min_clearance = minf(min_clearance, flat_dist - mud_radius)
	return min_clearance if min_clearance < INF else 10.0


static func spawn_ring_in(
	parent: Node,
	source: Node,
	center_pos: Vector3,
	radius_meters: float,
	duration_seconds: float,
	gap_count: int,
	damage_hp: float,
	mud_zones: Array[MudZone],
	is_crimson: bool,
	active_rings: Array[SeraphinaThornRing],
) -> SeraphinaThornRing:
	if not is_instance_valid(parent):
		return null
	var ring := new()
	parent.add_child(ring)
	ring.ring_cleared.connect(func(r: SeraphinaThornRing) -> void: active_rings.erase(r))
	ring.spawn_ring(
		source,
		center_pos,
		radius_meters,
		duration_seconds,
		gap_count,
		damage_hp,
		mud_zones,
		is_crimson
	)
	active_rings.append(ring)
	return ring


static func spawn_progressive_in(
	parent: Node,
	source: Node,
	center_pos: Vector3,
	radius_meters: float,
	duration_seconds: float,
	gap_count: int,
	mud_zones: Array[MudZone],
	is_crimson: bool,
	active_rings: Array[SeraphinaThornRing],
) -> SeraphinaThornRing:
	if not is_instance_valid(parent):
		return null
	var ring := new()
	parent.add_child(ring)
	ring.ring_cleared.connect(func(r: SeraphinaThornRing) -> void: active_rings.erase(r))
	ring.begin_progressive_ring(
		source, center_pos, radius_meters, duration_seconds, gap_count, mud_zones, is_crimson
	)
	active_rings.append(ring)
	return ring


func begin_progressive_ring(
	source: Node,
	center_pos: Vector3,
	radius_meters: float,
	duration_seconds: float,
	gap_count: int,
	mud_zones: Array[MudZone],
	is_crimson: bool = false,
) -> void:
	_clear_segments_immediate()
	_source = source
	_ring_center = center_pos
	_ring_radius = radius_meters
	_remaining_seconds = maxf(0.5, duration_seconds)
	_retracting = false
	_is_crimson = is_crimson
	var layout := compute_ring_layout(center_pos, radius_meters, gap_count, mud_zones)
	var seg_angles: PackedFloat32Array = layout["segment_angles"]
	_gap_angles = layout["gap_angles"]
	_gap_width_meters = float(layout["gap_width_meters"])
	_pending_angles.clear()
	for ang: float in seg_angles:
		_pending_angles.append(ang)


func erupt_near_angle(world_angle_rad: float, angle_window_rad: float = 0.65) -> void:
	if _retracting or _pending_angles.is_empty():
		return
	var remaining: Array[float] = []
	for ang: float in _pending_angles:
		if absf(wrapf(ang - world_angle_rad, -PI, PI)) <= angle_window_rad:
			var pos := Vector3(
				_ring_center.x + cos(ang) * _ring_radius,
				_ring_center.y,
				_ring_center.z + sin(ang) * _ring_radius,
			)
			_spawn_segment(pos, 0.0)
		else:
			remaining.append(ang)
	_pending_angles = remaining


func erupt_all_remaining() -> void:
	if _retracting or _pending_angles.is_empty():
		return
	for ang: float in _pending_angles:
		var pos := Vector3(
			_ring_center.x + cos(ang) * _ring_radius,
			_ring_center.y,
			_ring_center.z + sin(ang) * _ring_radius,
		)
		_spawn_segment(pos, 0.0)
	_pending_angles.clear()


static func spawn_arc_in(
	parent: Node,
	source: Node,
	center_pos: Vector3,
	radius_meters: float,
	duration_seconds: float,
	phase_offset_rad: float,
	damage_hp: float,
	active_rings: Array[SeraphinaThornRing],
) -> SeraphinaThornRing:
	if not is_instance_valid(parent):
		return null
	var ring := new()
	parent.add_child(ring)
	ring.ring_cleared.connect(func(r: SeraphinaThornRing) -> void: active_rings.erase(r))
	ring.spawn_arc_wave(
		source, center_pos, radius_meters, duration_seconds, phase_offset_rad, damage_hp
	)
	active_rings.append(ring)
	return ring


func spawn_ring(
	source: Node,
	center_pos: Vector3,
	radius_meters: float,
	duration_seconds: float,
	gap_count: int,
	damage_hp: float,
	mud_zones: Array[MudZone],
	is_crimson: bool = false,
) -> PackedFloat32Array:
	_clear_segments_immediate()
	_source = source
	_remaining_seconds = maxf(0.5, duration_seconds)
	_retracting = false
	_is_crimson = is_crimson

	var layout := compute_ring_layout(center_pos, radius_meters, gap_count, mud_zones)
	var seg_angles: PackedFloat32Array = layout["segment_angles"]
	_gap_angles = layout["gap_angles"]
	_gap_width_meters = float(layout["gap_width_meters"])

	for ang: float in seg_angles:
		var pos := Vector3(
			center_pos.x + cos(ang) * radius_meters,
			center_pos.y,
			center_pos.z + sin(ang) * radius_meters,
		)
		_spawn_segment(pos, damage_hp)
	return seg_angles


func spawn_arc_wave(
	source: Node,
	center_pos: Vector3,
	radius_meters: float,
	duration_seconds: float,
	phase_offset_rad: float,
	damage_hp: float,
) -> PackedFloat32Array:
	_clear_segments_immediate()
	_source = source
	_remaining_seconds = maxf(0.5, duration_seconds)
	_retracting = false
	_is_crimson = true

	var step := TAU / float(ARC_GROUP_COUNT)
	var inner_step := TAU / float(TOTAL_RING_SLOTS)
	var seg_angles := PackedFloat32Array()
	_gap_angles = PackedFloat32Array()
	_gap_width_meters = 2.0 * radius_meters * sin(inner_step)

	for group_idx in range(ARC_GROUP_COUNT):
		var base_ang := phase_offset_rad + float(group_idx) * step
		for seg_i in range(ARC_SEGMENTS_PER_GROUP):
			var ang := base_ang + float(seg_i) * inner_step
			seg_angles.append(ang)
			var pos := Vector3(
				center_pos.x + cos(ang) * radius_meters,
				center_pos.y,
				center_pos.z + sin(ang) * radius_meters,
			)
			_spawn_segment(pos, damage_hp)
		_gap_angles.append(base_ang + inner_step * 2.5)
	return seg_angles


func _physics_process(delta: float) -> void:
	var step := maxf(0.0, delta)
	if _retracting:
		_retract_left -= step
		var ratio := clampf(_retract_left / RETRACT_SECONDS, 0.0, 1.0)
		_prune_freed_segments()
		for seg: BreakableRootSegment in _segments:
			if seg.broken:
				continue
			if is_instance_valid(seg.sprite):
				seg.sprite.scale = Vector3(1.0, maxf(0.15, ratio), 1.0)
				seg.sprite.modulate.a = ratio
		if _retract_left <= 0.0:
			_finish_cleanup()
		return

	_prune_freed_segments()
	_remaining_seconds -= step
	if (
		_remaining_seconds <= 0.0
		or (_pending_angles.is_empty() and get_active_segment_count() <= 0)
	):
		retract_all()


func retract_all() -> void:
	if _retracting:
		return
	_retracting = true
	_retract_left = RETRACT_SECONDS
	_prune_freed_segments()
	for seg: BreakableRootSegment in _segments:
		seg.disable_combat()
		if is_instance_valid(seg.sprite):
			seg.sprite.frame = FRAME_RETRACT


func get_active_segment_count() -> int:
	_prune_freed_segments()
	var count := 0
	for seg: BreakableRootSegment in _segments:
		if not seg.broken:
			count += 1
	return count


func get_gap_angles() -> PackedFloat32Array:
	return _gap_angles


func get_gap_width_meters() -> float:
	return _gap_width_meters


func hit_segment_for_test(index: int) -> bool:
	_prune_freed_segments()
	var live_idx := 0
	for seg: BreakableRootSegment in _segments:
		if seg.broken:
			continue
		if live_idx == index:
			var dmg := DamageContext.new()
			dmg.source_team = CombatTeams.PLAYER
			dmg.amount_hp = 1.0
			return seg.receive_damage(dmg) > 0.0
		live_idx += 1
	return false


func _spawn_segment(world_pos: Vector3, damage_hp: float) -> void:
	var seg := BreakableRootSegment.new()
	seg.hits_remaining = HITS_TO_BREAK_SEGMENT
	add_child(seg)
	seg.setup_segment(_source, world_pos, damage_hp, _is_crimson)
	_segments.append(seg)


func _prune_freed_segments() -> void:
	var live: Array[BreakableRootSegment] = []
	for idx in range(_segments.size()):
		if is_instance_valid(_segments[idx]):
			live.append(_segments[idx])
	_segments = live


func _finish_cleanup() -> void:
	_clear_segments_immediate()
	ring_cleared.emit(self)
	queue_free()


func _clear_segments_immediate() -> void:
	for idx in range(_segments.size()):
		if is_instance_valid(_segments[idx]):
			_segments[idx].queue_free()
	_segments.clear()
