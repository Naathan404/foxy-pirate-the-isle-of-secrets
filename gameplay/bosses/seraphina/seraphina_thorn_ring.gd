class_name SeraphinaThornRing
extends Node3D
## A wall of thorny roots around Foxy, with gaps to run through. Every piece can be cut down.

signal ring_cleared(ring: SeraphinaThornRing)

const ELITE_ROOTS_SHEET := preload(
	"res://assets/sprites/enemies/venom_vine/venom_vine_elite_roots.png"
)

const ROOT_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_cursed_root.gdshader")
const IMPACT := preload("res://gameplay/bosses/seraphina/seraphina_impact_vfx.gd")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")

const TOTAL_RING_SLOTS := 12
const GAP_SLOT_SPAN := 2
const HITS_TO_BREAK_SEGMENT := 2
const WALL_DEPTH_METERS := 1.0
const HURTBOX_MARGIN_METERS := 0.35
# Half of the body plus half of the wall.
const BODY_CLEARANCE_METERS := 1.4
const HITBOX_HEIGHT_METERS := 1.65
const FRAME_MOUND := 4
const FRAME_EMERGE := 5
const FRAME_RETRACT := 7
# Two different roots per piece, so neighbors grow into one wall instead of a row of copies.
const GROWN_FRAMES := [6, 1]
const ROOT_FRAME_METERS := [3.5, 3.1]
const ROOT_OFFSET_SHARE := 0.27
const ROOT_SOIL_SHARE := 0.074
const MOUND_SECONDS := 0.32
const GROW_SECONDS := 0.26
const GROW_OVERSHOOT := 0.20
const BREAK_SECONDS := 0.22
const VENOM_STRENGTH := 0.85
const CRACK_RADIUS_METERS := 1.9
const POISON_COLOR := Color(0.60, 0.32, 1.0, 1.0)
const CRIMSON_COLOR := Color(1.0, 0.22, 0.30, 1.0)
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
var _due_angles: Dictionary[float, bool] = {}
var _ring_center: Vector3 = Vector3.ZERO
var _ring_radius: float = 6.5


class BreakableRootSegment:
	extends Node3D

	const FLASH_DECAY_PER_SEC := 6.0

	var hits_remaining: int = 2
	var broken: bool = false
	var hitbox: HitBox
	var hurtbox: HurtBox
	var blocker_shape: CollisionShape3D

	var _elapsed_seconds: float = 0.0
	var _active_left: float = 0.0
	var _break_left: float = 0.0
	var _flash_amount: float = 0.0
	var _roots: Array[MeshInstance3D] = []
	var _cracks: MeshInstance3D

	func setup_segment(
		owner_source: Node, along: Vector3, length: float, damage_hp: float, is_crimson: bool
	) -> void:
		## `along` is the direction of the wall and `length` how much of the ring it closes.
		_active_left = MOUND_SECONDS + HITBOX_ACTIVE_SECONDS
		var glow := CRIMSON_COLOR if is_crimson else POISON_COLOR
		for i: int in range(GROWN_FRAMES.size()):
			var side := -1.0 if i == 0 else 1.0
			_add_root(along * (side * length * ROOT_OFFSET_SHARE), float(ROOT_FRAME_METERS[i]), glow)
		_cracks = IMPACT.add_cracks(self, global_position, CRACK_RADIUS_METERS, glow)

		var source: Node = owner_source if is_instance_valid(owner_source) else self
		var facing := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		hitbox = HitBox.new()
		hitbox.name = "RootEruptHitBox"
		hitbox.actor = source
		hitbox.team = CombatTeams.ENEMY
		hitbox.collision_layer = CombatLayers.ENEMY_ATTACK
		hitbox.collision_mask = CombatLayers.PLAYER_HURTBOX
		hitbox.add_child(_wall_shape(facing, length, 0.0))
		add_child(hitbox)
		if damage_hp > 0.0:
			var ctx := DamageContext.new()
			ctx.source = source
			ctx.source_team = CombatTeams.ENEMY
			ctx.base_amount_hp = damage_hp
			ctx.amount_hp = damage_hp
			ctx.tag = &"seraphina_thorn_ring"
			ctx.origin = global_position
			hitbox.begin_attack_with_context(ctx, HitBox.RehitPolicy.ONCE_PER_ATTACK)
			hitbox.sample_shape()

		hurtbox = HurtBox.new()
		hurtbox.name = "RootBreakHurtBox"
		hurtbox.actor = self
		hurtbox.team = CombatTeams.ENEMY
		hurtbox.collision_layer = CombatLayers.ENEMY_HURTBOX
		hurtbox.collision_mask = CombatLayers.PLAYER_ATTACK
		hurtbox.add_child(_wall_shape(facing, length, HURTBOX_MARGIN_METERS))
		add_child(hurtbox)

		var blocker := StaticBody3D.new()
		blocker.name = "RootBarrierBody"
		blocker.collision_layer = CombatLayers.ENEMY_BODY
		blocker.collision_mask = 0
		blocker_shape = _wall_shape(facing, length, 0.0)
		# Foxy can still step off the mound while it only bulges.
		blocker_shape.disabled = true
		blocker.add_child(blocker_shape)
		add_child(blocker)
		if source is PhysicsBody3D:
			# Her own thorns must not push her off her path around Foxy.
			(source as PhysicsBody3D).add_collision_exception_with(blocker)

	func _physics_process(delta: float) -> void:
		_flash_amount = maxf(0.0, _flash_amount - delta * FLASH_DECAY_PER_SEC)
		if broken:
			_break_left -= delta
			sink(clampf(_break_left / BREAK_SECONDS, 0.0, 1.0))
			if _break_left <= 0.0:
				queue_free()
			return
		_elapsed_seconds += delta
		if _active_left > 0.0:
			_active_left -= delta
			if _active_left <= 0.0 and is_instance_valid(hitbox):
				hitbox.end_attack()
				hitbox.monitoring = false
		_grow()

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
		_break_left = BREAK_SECONDS
		disable_combat()
		wither()
		if is_inside_tree():
			MIST.mist_burst(get_parent(), global_position, CRACK_RADIUS_METERS)

	func wither() -> void:
		for root: MeshInstance3D in _roots:
			_set_root(root, &"frame", FRAME_RETRACT)

	func sink(remaining: float) -> void:
		for root: MeshInstance3D in _roots:
			root.scale.y = maxf(0.05, remaining)
			_set_root(root, &"hit_flash", _flash_amount * 0.8)
		(_cracks.material_override as ShaderMaterial).set_shader_parameter(&"fade", 1.0 - remaining)

	func disable_combat() -> void:
		if is_instance_valid(hitbox):
			hitbox.end_attack()
			hitbox.monitoring = false
		if is_instance_valid(hurtbox):
			hurtbox.enabled = false
			hurtbox.set_deferred("monitorable", false)
		if is_instance_valid(blocker_shape):
			blocker_shape.set_deferred("disabled", true)

	func _grow() -> void:
		var grown := clampf((_elapsed_seconds - MOUND_SECONDS) / GROW_SECONDS, 0.0, 1.0)
		if grown > 0.0 and blocker_shape.disabled:
			blocker_shape.set_deferred("disabled", false)
		# Shoots up past its full height, then settles.
		var height := lerpf(0.55, 1.0, grown) + sin(grown * PI) * GROW_OVERSHOOT
		for i: int in range(_roots.size()):
			var frame := int(GROWN_FRAMES[i])
			if grown <= 0.0:
				frame = FRAME_MOUND
			elif grown < 0.5:
				frame = FRAME_EMERGE
			_roots[i].scale.y = height
			_set_root(_roots[i], &"frame", frame)
			_set_root(_roots[i], &"hit_flash", _flash_amount * 0.8)
		(_cracks.material_override as ShaderMaterial).set_shader_parameter(
			&"growth", smoothstep(0.0, MOUND_SECONDS, _elapsed_seconds)
		)

	func _add_root(offset: Vector3, size: float, glow: Color) -> void:
		var material := ShaderMaterial.new()
		material.shader = ROOT_SHADER
		material.set_shader_parameter(&"sheet", ELITE_ROOTS_SHEET)
		material.set_shader_parameter(&"frame", FRAME_MOUND)
		material.set_shader_parameter(&"venom_color", glow)
		material.set_shader_parameter(&"venom_strength", VENOM_STRENGTH)
		material.set_shader_parameter(&"sway_meters", 0.08)
		material.set_shader_parameter(&"sway_phase", randf() * TAU)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size
		quad.center_offset.y = size * (0.5 - ROOT_SOIL_SHARE)
		var root := MeshInstance3D.new()
		root.name = "ThornRoot"
		root.mesh = quad
		root.material_override = material
		root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.position = offset
		add_child(root)
		_roots.append(root)

	func _wall_shape(facing: Basis, length: float, margin: float) -> CollisionShape3D:
		var box := BoxShape3D.new()
		box.size = Vector3(
			length + margin, HITBOX_HEIGHT_METERS, WALL_DEPTH_METERS + margin * 2.0
		)
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.transform = Transform3D(facing, Vector3.UP * HITBOX_HEIGHT_METERS * 0.5)
		return shape

	func _set_root(root: MeshInstance3D, parameter: StringName, value: Variant) -> void:
		(root.material_override as ShaderMaterial).set_shader_parameter(parameter, value)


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
	_due_angles.clear()
	for ang: float in seg_angles:
		_pending_angles.append(ang)


func erupt_near_angle(
	world_angle_rad: float, body: PackedVector3Array, angle_window_rad: float = 0.65
) -> void:
	## Thorns follow the head around, but wait wherever her own body still lies on the spot.
	if _retracting:
		return
	var waiting: Array[float] = []
	for angle: float in _pending_angles:
		if absf(wrapf(angle - world_angle_rad, -PI, PI)) <= angle_window_rad:
			_due_angles[angle] = true
		if _due_angles.has(angle) and _is_clear(angle, body):
			_spawn_segment(_ring_center, _ring_radius, angle, 0.0)
		else:
			waiting.append(angle)
	_pending_angles = waiting


func drop_pending() -> void:
	## The spots her body never left stay open.
	_pending_angles.clear()


func get_pending_angles() -> PackedFloat32Array:
	return PackedFloat32Array(_pending_angles)


func _is_clear(angle: float, body: PackedVector3Array) -> bool:
	var spot := _ring_center + Vector3(cos(angle), 0.0, sin(angle)) * _ring_radius
	for joint: Vector3 in body:
		if SeraphinaLocomotion.planar_distance(joint, spot) < BODY_CLEARANCE_METERS:
			return false
	return true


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
		_spawn_segment(center_pos, radius_meters, ang, damage_hp)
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
			_spawn_segment(center_pos, radius_meters, ang, damage_hp)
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
			seg.sink(ratio)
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
		seg.wither()
		# The ring lowers the roots from here on.
		seg.set_physics_process(false)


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


func _spawn_segment(center: Vector3, radius: float, angle: float, damage_hp: float) -> void:
	var seg := BreakableRootSegment.new()
	seg.hits_remaining = HITS_TO_BREAK_SEGMENT
	add_child(seg)
	seg.global_position = center + Vector3(cos(angle), 0.0, sin(angle)) * radius
	var along := Vector3(-sin(angle), 0.0, cos(angle))
	var length := 2.0 * radius * tan(PI / float(TOTAL_RING_SLOTS))
	seg.setup_segment(_source, along, length, damage_hp, _is_crimson)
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
