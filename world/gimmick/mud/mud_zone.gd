@tool
class_name MudZone
extends Node3D
## Swamp mud terrain biome composed of overlapping circular pools that seamlessly merge across
## nearby MudZones without borders, applying 30% speed, Dash lock, and fast-fading footprints.

signal player_entered(player_node: Node3D)
signal player_exited(player_node: Node3D)

enum TerrainStyle {
	RANDOM = -1,
	BOG_PEAT = 0,
	WET_SILT = 1,
}

enum TerrainShape {
	ORGANIC_BOG = 0,
	CHANNEL_BELT = 1,
	BROAD_MARSH = 2,
}

const MUD_ZONE_GROUP := &"mud_zones"
const ANIM_POOL_SCRIPT := preload("res://world/gimmick/mud/mud_anim_pool.gd")
const SURFACE_SHADER := preload("res://world/gimmick/mud/mud_surface.gdshader")
const TERRAIN_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/gimmick/mud/Mud_Terrain_Bog.png"),
	preload("res://assets/sprites/gimmick/mud/Mud_Terrain_Silt.png"),
]

const BUBBLE_POOL_COUNT: int = 12
## Covers the soft edge (edge_softness 0.6), its noise wobble and the capped metaball bulge.
const CLUSTER_BOUNDS_PADDING_METERS: float = 1.6
const DECAL_GROUND_OFFSET_METERS: float = 0.032
const ENTRY_PRINT_RADIUS_METERS: float = 0.32
const MAX_CLUSTER_CIRCLES: int = 40
const MIN_SIZE_METERS: float = 2.0
## Ground layer: below every default-priority sprite so mud never paints over actors.
const SURFACE_RENDER_PRIORITY: int = -2
const SPLASH_POOL_COUNT: int = 6
const SPREAD_POOL_COUNT: int = 8
const STEP_PRINT_RADIUS_METERS: float = 0.25
const STEP_STRIDE_METERS: float = 0.54
const STEP_WIDTH_METERS: float = 0.16
const TELEPORT_DISTANCE_METERS: float = 2.5
const TRAIL_FADE_TICK_SECONDS: float = 0.04
const TRAIL_MAP_SIZE: int = 128

@export_group("Hazard & Terrain Shape")
@export var enabled: bool = true:
	set(value):
		enabled = value
		visible = value
		if not enabled:
			_is_cluster_leader = false
			_render_host = null
			_clear_player_effects()
			_sync_visual_state()
		_refresh_all_mud_clusters()
## Approximate span (X, Z) of the circular mud pool cluster in meters.
@export var size := Vector2(10.5, 6.4):
	set(value):
		size = Vector2(maxf(value.x, MIN_SIZE_METERS), maxf(value.y, MIN_SIZE_METERS))
		_request_rebuild()
@export var terrain_shape: TerrainShape = TerrainShape.ORGANIC_BOG:
	set(value):
		terrain_shape = value
		_request_rebuild()
## Deprecated compatibility toggle; mud zones always use multi-circle silhouettes.
@export var use_ellipse_containment: bool = true:
	set(value):
		use_ellipse_containment = value
		_request_rebuild()
@export_range(0.5, 1.0, 0.02) var ellipse_fill_ratio: float = 0.76:
	set(value):
		ellipse_fill_ratio = clampf(value, 0.5, 1.0)
		_request_rebuild()
## Smooth metaball blend neck width (in meters) joining circles seamlessly.
@export_range(0.15, 2.5, 0.05, "suffix:m") var metaball_smoothness_meters: float = 1.05:
	set(value):
		metaball_smoothness_meters = clampf(value, 0.15, 2.5)
		_request_rebuild()
## Automatically fuse touching or near MudZones into one borderless cluster surface.
@export var auto_merge_nearby: bool = true:
	set(value):
		auto_merge_nearby = value
		_refresh_all_mud_clusters()
@export_range(0.0, 4.0, 0.1, "suffix:m") var merge_bridge_meters: float = 1.25:
	set(value):
		merge_bridge_meters = clampf(value, 0.0, 4.0)
		_refresh_all_mud_clusters()
## Optional designer-placed circular pools (local X, local Z, radius in meters).
@export var extra_circles := PackedVector3Array():
	set(value):
		extra_circles = value
		_request_rebuild()
## Ground move speed multiplier while Foxy traverses mud (0.30 = 30% of normal speed).
@export_range(0.1, 1.0, 0.05, "suffix:x") var move_speed_multiplier: float = 0.30
## Lock Shift dash attempts while Foxy traverses this mud terrain.
@export var block_dash: bool = true
@export_range(0.0, 3.0, 0.1, "suffix:m") var floor_tolerance: float = 1.4

@export_group("Visual & Trail Simulation")
@export var terrain_style: TerrainStyle = TerrainStyle.RANDOM:
	set(value):
		terrain_style = value
		_sync_variant_uniforms()
@export var mud_tint: Color = Color(0.86, 0.94, 0.88, 1.0):
	set(value):
		mud_tint = value
		_sync_style_uniforms()
@export var wet_sheen_color := Color(0.44, 0.52, 0.47, 1.0):
	set(value):
		wet_sheen_color = value
		_sync_style_uniforms()
@export var deep_mire_color := Color(0.08, 0.1, 0.09, 1.0):
	set(value):
		deep_mire_color = value
		_sync_style_uniforms()
@export_range(0.0, 1.5, 0.02) var swirl_speed: float = 0.16:
	set(value):
		swirl_speed = maxf(value, 0.0)
		_sync_style_uniforms()
@export_range(0.0, 0.7, 0.02) var sheen_strength: float = 0.28:
	set(value):
		sheen_strength = clampf(value, 0.0, 0.7)
		_sync_style_uniforms()
@export_range(0.0, 1.0, 0.02) var opacity: float = 0.98:
	set(value):
		opacity = clampf(value, 0.0, 1.0)
		_sync_style_uniforms()
@export_range(0.5, 14.0, 0.25, "suffix:s") var trail_lifetime_seconds: float = 1.8
@export var animate_surface_events: bool = true

@export_group("Player & Debug")
## Optional direct reference to Player; auto-detects GameManager or group "player" when unset.
@export var player: Player
@export var show_debug_bounds: bool = false:
	set(value):
		show_debug_bounds = value
		_sync_debug_visibility()
@export var debug_in_game: bool = false:
	set(value):
		debug_in_game = value
		_sync_debug_visibility()
@export var preview_in_editor: bool = true:
	set(value):
		preview_in_editor = value
		_sync_visual_state()

var _decal_mesh: MeshInstance3D
var _decal_material: ShaderMaterial
var _anim_pool: MudAnimPool
var _debug_mesh: MeshInstance3D
var _player_inside: bool = false
var _applied_player: Player
var _last_player_pos: Vector3 = Vector3.ZERO
var _has_last_pos: bool = false
var _distance_since_step: float = 0.0
var _step_side: float = 1.0
var _step_counter: int = 0
var _rebuild_pending: bool = false

var _local_circles := PackedVector3Array()
var _world_circles: Array[Vector4] = []
var _is_cluster_leader: bool = true
var _render_host: MudZone
var _cluster_circle_count: int = 0
var _cluster_world_min := Vector2(-5.25, -3.2)
var _cluster_world_size := Vector2(10.5, 6.4)
var _last_cluster_signature: String = ""

var _trail_image: Image
var _trail_texture: ImageTexture
var _trail_bytes := PackedByteArray()
var _trail_dirty_min := Vector2i(TRAIL_MAP_SIZE, TRAIL_MAP_SIZE)
var _trail_dirty_max := Vector2i(-1, -1)
var _trail_fade_accum: float = 0.0
var _trail_needs_upload: bool = false
var _trail_stamp_count: int = 0


func _ready() -> void:
	visible = enabled
	set_notify_transform(true)
	add_to_group(MUD_ZONE_GROUP)
	_init_trail_buffer()
	_ensure_internal_nodes()
	_rebuild()
	_refresh_all_mud_clusters()
	if not Engine.is_editor_hint() and enabled:
		_update_player_state(0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_update_world_circles()
		_refresh_all_mud_clusters()


func _exit_tree() -> void:
	_clear_player_effects()
	if is_in_group(MUD_ZONE_GROUP):
		remove_from_group(MUD_ZONE_GROUP)
	call_deferred("_refresh_remaining_mud_clusters")


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not enabled:
		return
	var dt := maxf(delta, 0.0)
	_update_player_state(dt)
	_update_trail_buffer(dt)
	if is_instance_valid(_anim_pool):
		_anim_pool.step(dt, animate_surface_events)


func set_player(target_player: Player) -> void:
	if _applied_player != target_player:
		_clear_player_effects()
	player = target_player
	_has_last_pos = false


func is_player_inside() -> bool:
	return _player_inside


func is_cluster_leader() -> bool:
	return _is_cluster_leader


func get_cluster_circle_count() -> int:
	var host := _resolve_render_host()
	return host._cluster_circle_count if is_instance_valid(host) else _world_circles.size()


func get_render_host() -> MudZone:
	return _resolve_render_host()


func get_world_circles() -> Array[Vector4]:
	return _world_circles


func get_resolved_style_index() -> int:
	if terrain_style != TerrainStyle.RANDOM:
		return clampi(int(terrain_style), 0, TERRAIN_TEXTURES.size() - 1)
	var key := "%s|%d|%d" % [name, roundi(position.x * 10.0), roundi(position.z * 10.0)]
	return absi(key.hash()) % TERRAIN_TEXTURES.size()


func contains_world_point(world_point: Vector3) -> bool:
	var local := to_local(world_point)
	if absf(local.y) > floor_tolerance:
		return false
	if _world_circles.is_empty():
		_update_world_circles()
	var d := _evaluate_circles_sdf(Vector2(world_point.x, world_point.z), _world_circles)
	return d <= 0.06


func get_trail_stamp_count() -> int:
	var host := _resolve_render_host()
	return host._trail_stamp_count if is_instance_valid(host) else _trail_stamp_count


func get_trail_intensity_at_world_point(world_point: Vector3) -> float:
	var host := _resolve_render_host()
	if not is_instance_valid(host) or host._trail_bytes.is_empty():
		return 0.0
	var span := Vector2(
		maxf(host._cluster_world_size.x, 0.1), maxf(host._cluster_world_size.y, 0.1)
	)
	var uv := (Vector2(world_point.x, world_point.z) - host._cluster_world_min) / span
	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
		return 0.0
	var px := clampi(int(uv.x * float(TRAIL_MAP_SIZE)), 0, TRAIL_MAP_SIZE - 1)
	var py := clampi(int(uv.y * float(TRAIL_MAP_SIZE)), 0, TRAIL_MAP_SIZE - 1)
	var idx := (py * TRAIL_MAP_SIZE + px) * 4
	return float(host._trail_bytes[idx]) / 255.0


func _init_trail_buffer() -> void:
	_trail_bytes.resize(TRAIL_MAP_SIZE * TRAIL_MAP_SIZE * 4)
	_trail_bytes.fill(0)
	_trail_image = Image.create_from_data(
		TRAIL_MAP_SIZE, TRAIL_MAP_SIZE, false, Image.FORMAT_RGBA8, _trail_bytes
	)
	_trail_texture = ImageTexture.create_from_image(_trail_image)


func _ensure_internal_nodes() -> void:
	if not is_instance_valid(_decal_mesh):
		_decal_mesh = get_node_or_null("MudDecal") as MeshInstance3D
		if not is_instance_valid(_decal_mesh):
			_decal_mesh = MeshInstance3D.new()
			_decal_mesh.name = "MudDecal"
			_decal_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_decal_mesh, false, Node.INTERNAL_MODE_BACK)
	_decal_mesh.top_level = true

	if not is_instance_valid(_anim_pool):
		_anim_pool = get_node_or_null("MudAnimPool") as MudAnimPool
		if not is_instance_valid(_anim_pool):
			_anim_pool = ANIM_POOL_SCRIPT.new() as MudAnimPool
			_anim_pool.name = "MudAnimPool"
			add_child(_anim_pool, false, Node.INTERNAL_MODE_BACK)

	if not is_instance_valid(_debug_mesh):
		_debug_mesh = get_node_or_null("MudBoundsDebug") as MeshInstance3D
		if not is_instance_valid(_debug_mesh):
			_debug_mesh = MeshInstance3D.new()
			_debug_mesh.name = "MudBoundsDebug"
			_debug_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_debug_mesh, false, Node.INTERNAL_MODE_BACK)


func _request_rebuild() -> void:
	if not is_inside_tree() or not is_node_ready() or _rebuild_pending:
		return
	_rebuild_pending = true
	call_deferred("_flush_rebuild")


func _flush_rebuild() -> void:
	_rebuild_pending = false
	if is_inside_tree():
		_ensure_internal_nodes()
		_rebuild()
		_refresh_all_mud_clusters()


func _rebuild() -> void:
	if not is_instance_valid(_decal_mesh):
		return
	if _decal_material == null:
		_decal_material = ShaderMaterial.new()
		_decal_material.shader = SURFACE_SHADER
		_decal_material.render_priority = SURFACE_RENDER_PRIORITY
		_decal_material.set_shader_parameter(
			"seed_offset", fmod(absf(float(get_instance_id()) * 0.173), 30.0)
		)
	if _trail_texture != null:
		_decal_material.set_shader_parameter("trail_map", _trail_texture)

	_rebuild_local_circles()
	_update_world_circles()

	if is_instance_valid(_anim_pool):
		(
			_anim_pool
			. configure(
				size,
				use_ellipse_containment,
				ellipse_fill_ratio,
				BUBBLE_POOL_COUNT,
				SPLASH_POOL_COUNT,
				SPREAD_POOL_COUNT,
				_local_circles,
			)
		)
	_rebuild_debug_outline()
	_sync_variant_uniforms()
	_sync_style_uniforms()
	_sync_visual_state()


func _rebuild_local_circles() -> void:
	var circles := PackedVector3Array()
	var rx := maxf(size.x * 0.5, 1.0)
	var rz := maxf(size.y * 0.5, 1.0)
	var base_r := maxf(minf(rx, rz) * 0.72, 0.85)
	var phase := fmod(absf(float(get_instance_id()) * 0.37), TAU)
	var sign_flip := -1.0 if sin(phase) < 0.0 else 1.0

	match terrain_shape:
		TerrainShape.CHANNEL_BELT:
			for i in range(5):
				var t := -0.56 + float(i) * 0.28
				var cx := t * rx * 1.16
				var cz := sin(t * PI * 1.5 + phase) * rz * 0.32
				var r := base_r * lerpf(0.84, 0.66, absf(t))
				circles.append(Vector3(cx, cz, r))
		TerrainShape.BROAD_MARSH:
			# Multi-pool archipelago of overlapping circular lobes instead of any rectangular box.
			circles.append(Vector3(0.0, 0.0, maxf(minf(rx, rz) * 0.80, 0.95)))
			circles.append(Vector3(-rx * 0.48, -rz * 0.24, base_r * 0.72))
			circles.append(Vector3(-rx * 0.48, rz * 0.24, base_r * 0.72))
			circles.append(Vector3(0.0, -rz * 0.34, base_r * 0.68))
			circles.append(Vector3(0.0, rz * 0.34, base_r * 0.68))
			circles.append(Vector3(rx * 0.48, -rz * 0.24, base_r * 0.72))
			circles.append(Vector3(rx * 0.48, rz * 0.24, base_r * 0.72))
		_:
			circles.append(Vector3(0.0, 0.0, maxf(minf(rx, rz) * 0.78, 0.90)))
			circles.append(Vector3(-rx * 0.44, rz * 0.14 * sign_flip, base_r * 0.78))
			circles.append(Vector3(rx * 0.44, -rz * 0.14 * sign_flip, base_r * 0.78))
			circles.append(Vector3(rx * 0.14 * sign_flip, -rz * 0.36, base_r * 0.66))
			circles.append(Vector3(-rx * 0.14 * sign_flip, rz * 0.36, base_r * 0.66))

	for extra: Vector3 in extra_circles:
		if extra.z > 0.1:
			circles.append(extra)
	_local_circles = circles


func _update_world_circles() -> void:
	_world_circles.clear()
	if _local_circles.is_empty():
		return
	var basis_scale := global_transform.basis.get_scale()
	var scale_xz := maxf(maxf(absf(basis_scale.x), absf(basis_scale.z)), 0.1)
	var style_mix := float(get_resolved_style_index())
	for local_c: Vector3 in _local_circles:
		var world_center := to_global(Vector3(local_c.x, 0.0, local_c.y))
		_world_circles.append(
			Vector4(world_center.x, world_center.z, local_c.z * scale_xz, style_mix)
		)


func _evaluate_circles_sdf(point_xz: Vector2, circles: Array[Vector4]) -> float:
	if circles.is_empty():
		return 10.0
	var d := point_xz.distance_to(Vector2(circles[0].x, circles[0].y)) - circles[0].z
	var d_min := d
	for i in range(1, circles.size()):
		var c := circles[i]
		var di := point_xz.distance_to(Vector2(c.x, c.y)) - c.z
		d = _smooth_min(d, di, metaball_smoothness_meters)
		d_min = minf(d_min, di)
	# Same cap as mud_surface.gdshader: many overlapping circles must not bulge without limit.
	return maxf(d, d_min - metaball_smoothness_meters * 0.25)


func _smooth_min(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / maxf(k, 0.001), 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)


func _refresh_all_mud_clusters() -> void:
	if not is_inside_tree():
		return
	var zones := _collect_active_mud_zones()
	for z: MudZone in zones:
		z._sync_cluster_membership(zones)


func _refresh_remaining_mud_clusters() -> void:
	if not is_inside_tree():
		return
	var zones := _collect_active_mud_zones()
	for z: MudZone in zones:
		z._sync_cluster_membership(zones)


func _collect_active_mud_zones() -> Array[MudZone]:
	var result: Array[MudZone] = []
	if not is_inside_tree():
		return result
	for node in get_tree().get_nodes_in_group(MUD_ZONE_GROUP):
		var zone := node as MudZone
		if is_instance_valid(zone) and zone.enabled and zone.is_inside_tree():
			if zone._world_circles.is_empty():
				zone._rebuild_local_circles()
				zone._update_world_circles()
			result.append(zone)
	return result


func _sync_cluster_membership(all_zones: Array[MudZone]) -> void:
	if not enabled:
		_is_cluster_leader = false
		_render_host = null
		_sync_visual_state()
		return

	var cluster: Array[MudZone] = [self]
	if auto_merge_nearby:
		var queue: Array[MudZone] = [self]
		while not queue.is_empty():
			var curr := queue.pop_front() as MudZone
			for candidate: MudZone in all_zones:
				if cluster.has(candidate) or not candidate.auto_merge_nearby:
					continue
				if _zones_connect(curr, candidate):
					cluster.append(candidate)
					queue.append(candidate)

	var leader := self
	for member: MudZone in cluster:
		if member.get_instance_id() < leader.get_instance_id():
			leader = member

	_render_host = leader
	_is_cluster_leader = leader == self

	if _is_cluster_leader:
		_apply_leader_cluster_mesh(cluster)
	_sync_visual_state()


func _zones_connect(zone_a: MudZone, zone_b: MudZone) -> bool:
	var gap := maxf(zone_a.merge_bridge_meters, zone_b.merge_bridge_meters)
	for ca: Vector4 in zone_a._world_circles:
		var pa := Vector2(ca.x, ca.y)
		for cb: Vector4 in zone_b._world_circles:
			if pa.distance_to(Vector2(cb.x, cb.y)) <= ca.z + cb.z + gap:
				return true
	return false


func _apply_leader_cluster_mesh(cluster: Array[MudZone]) -> void:
	if not is_instance_valid(_decal_mesh) or _decal_material == null:
		return
	var merged: Array[Vector4] = []
	for member: MudZone in cluster:
		for c: Vector4 in member._world_circles:
			if merged.size() >= MAX_CLUSTER_CIRCLES:
				break
			merged.append(c)

	if merged.is_empty():
		return

	var min_pt := Vector2(merged[0].x - merged[0].z, merged[0].y - merged[0].z)
	var max_pt := Vector2(merged[0].x + merged[0].z, merged[0].y + merged[0].z)
	var sig_parts := PackedStringArray()
	for c: Vector4 in merged:
		min_pt.x = minf(min_pt.x, c.x - c.z)
		min_pt.y = minf(min_pt.y, c.y - c.z)
		max_pt.x = maxf(max_pt.x, c.x + c.z)
		max_pt.y = maxf(max_pt.y, c.y + c.z)
		sig_parts.append("%.2f,%.2f,%.2f" % [c.x, c.y, c.z])

	min_pt -= Vector2.ONE * CLUSTER_BOUNDS_PADDING_METERS
	max_pt += Vector2.ONE * CLUSTER_BOUNDS_PADDING_METERS
	var bounds_size := Vector2(maxf(max_pt.x - min_pt.x, 1.0), maxf(max_pt.y - min_pt.y, 1.0))
	var center := (min_pt + max_pt) * 0.5

	_cluster_circle_count = merged.size()
	_cluster_world_min = min_pt
	_cluster_world_size = bounds_size

	var sig := "|".join(sig_parts)
	if sig != _last_cluster_signature or _decal_mesh.mesh == null:
		_last_cluster_signature = sig
		var plane := PlaneMesh.new()
		plane.size = bounds_size
		plane.material = _decal_material
		_decal_mesh.mesh = plane

	_decal_mesh.global_position = Vector3(
		center.x, global_position.y + DECAL_GROUND_OFFSET_METERS, center.y
	)
	_decal_mesh.global_rotation = Vector3.ZERO
	_decal_mesh.scale = Vector3.ONE

	var uniform_circles: Array[Vector4] = []
	uniform_circles.resize(MAX_CLUSTER_CIRCLES)
	for i in range(MAX_CLUSTER_CIRCLES):
		uniform_circles[i] = merged[i] if i < merged.size() else Vector4.ZERO

	_decal_material.set_shader_parameter("circle_count", merged.size())
	_decal_material.set_shader_parameter("circles", uniform_circles)
	_decal_material.set_shader_parameter("cluster_world_min", _cluster_world_min)
	_decal_material.set_shader_parameter("cluster_world_size", _cluster_world_size)
	_decal_material.set_shader_parameter("metaball_smoothness", metaball_smoothness_meters)


func _rebuild_debug_outline() -> void:
	if not is_instance_valid(_debug_mesh):
		return
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.62, 0.28, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var segments := 28
	for circle: Vector3 in _local_circles:
		for i in range(segments):
			var a0 := TAU * float(i) / float(segments)
			var a1 := TAU * float(i + 1) / float(segments)
			mesh.surface_add_vertex(
				Vector3(circle.x + cos(a0) * circle.z, 0.08, circle.y + sin(a0) * circle.z)
			)
			mesh.surface_add_vertex(
				Vector3(circle.x + cos(a1) * circle.z, 0.08, circle.y + sin(a1) * circle.z)
			)
	mesh.surface_end()
	_debug_mesh.mesh = mesh


func _sync_variant_uniforms() -> void:
	if _decal_material == null:
		return
	var idx := get_resolved_style_index()
	_decal_material.set_shader_parameter("mud_texture", TERRAIN_TEXTURES[idx])


func _sync_style_uniforms() -> void:
	if _decal_material == null:
		return
	_decal_material.set_shader_parameter("metaball_smoothness", metaball_smoothness_meters)
	_decal_material.set_shader_parameter("mud_tint", mud_tint)
	_decal_material.set_shader_parameter("wet_sheen_color", wet_sheen_color)
	_decal_material.set_shader_parameter("deep_mire_color", deep_mire_color)
	_decal_material.set_shader_parameter("swirl_speed", swirl_speed)
	_decal_material.set_shader_parameter("sheen_strength", sheen_strength)
	_decal_material.set_shader_parameter("opacity", opacity)


func _sync_visual_state() -> void:
	var show := enabled and (not Engine.is_editor_hint() or preview_in_editor)
	if is_instance_valid(_decal_mesh):
		_decal_mesh.visible = show and _is_cluster_leader
	if is_instance_valid(_anim_pool):
		_anim_pool.visible = show and not Engine.is_editor_hint()
	_sync_debug_visibility()


func _sync_debug_visibility() -> void:
	if not is_instance_valid(_debug_mesh):
		return
	var show := show_debug_bounds and (Engine.is_editor_hint() or debug_in_game)
	_debug_mesh.visible = enabled and show


func _resolve_render_host() -> MudZone:
	if is_instance_valid(_render_host) and _render_host.enabled:
		return _render_host
	return self


func _update_player_state(delta: float) -> void:
	var active_player := _resolve_player()
	var was_inside := _player_inside
	var now_inside := false
	var player_pos := Vector3.ZERO
	var displacement := Vector3.ZERO

	if is_instance_valid(active_player) and not active_player.dead:
		player_pos = active_player.global_position
		now_inside = contains_world_point(player_pos)
		if _has_last_pos:
			displacement = player_pos - _last_player_pos
			displacement.y = 0.0
		_last_player_pos = player_pos
		_has_last_pos = true
	else:
		_has_last_pos = false

	_player_inside = now_inside
	var source_id := get_instance_id()

	if now_inside:
		if is_instance_valid(_applied_player) and _applied_player != active_player:
			_clear_player_effects()
		_applied_player = active_player
		active_player.set_in_mud_by(source_id, true)
		active_player.set_surface_move_modifier(source_id, move_speed_multiplier)
		active_player.set_dash_blocked_by(source_id, block_dash)
		if not was_inside:
			player_entered.emit(active_player)
			_step_counter = 0
			_on_player_mud_step(player_pos, active_player.last_facing_direction, true)
			_distance_since_step = 0.0
		else:
			_advance_mud_footsteps(player_pos, displacement, delta)
	elif was_inside or is_instance_valid(_applied_player):
		var exited_player := (
			_applied_player if is_instance_valid(_applied_player) else active_player
		)
		_clear_player_effects()
		if was_inside:
			player_exited.emit(exited_player)


func _advance_mud_footsteps(player_pos: Vector3, displacement: Vector3, _delta: float) -> void:
	var dist := displacement.length()
	if dist <= 0.002 or dist > TELEPORT_DISTANCE_METERS:
		return
	var dir := displacement / dist
	_distance_since_step += dist
	if _distance_since_step < STEP_STRIDE_METERS:
		return
	_distance_since_step = fmod(_distance_since_step, STEP_STRIDE_METERS)
	_on_player_mud_step(player_pos, dir, false)


func _on_player_mud_step(world_pos: Vector3, move_dir: Vector3, is_entry: bool) -> void:
	var flat_dir := Vector3(move_dir.x, 0.0, move_dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.BACK
	else:
		flat_dir = flat_dir.normalized()
	var step_world := world_pos
	if not is_entry:
		var side := flat_dir.cross(Vector3.UP).normalized() * STEP_WIDTH_METERS * _step_side
		_step_side = -_step_side
		step_world += side
	_step_counter += 1
	var step_local := to_local(step_world)

	var radius := ENTRY_PRINT_RADIUS_METERS if is_entry else STEP_PRINT_RADIUS_METERS
	var host := _resolve_render_host()
	host._stamp_trail_point(step_world, 0.96 if is_entry else 0.86, radius)

	if is_instance_valid(_anim_pool) and animate_surface_events:
		_anim_pool.spawn_splash_at(step_local, 0.92 if is_entry else 0.72)
		if is_entry or _step_counter % 2 == 0:
			_anim_pool.spawn_spread_at(step_local, 0.78 if is_entry else 0.54)


func _stamp_trail_point(world_pos: Vector3, strength: float, radius_meters: float) -> void:
	if _trail_bytes.is_empty():
		return
	var span_x := maxf(_cluster_world_size.x, 0.1)
	var span_z := maxf(_cluster_world_size.y, 0.1)
	var radius := maxf(radius_meters, 0.10)
	var outer_margin := radius * 1.48
	var min_wx := world_pos.x - outer_margin - _cluster_world_min.x
	var max_wx := world_pos.x + outer_margin - _cluster_world_min.x
	var min_wz := world_pos.z - outer_margin - _cluster_world_min.y
	var max_wz := world_pos.z + outer_margin - _cluster_world_min.y

	var map_f := float(TRAIL_MAP_SIZE)
	var x0 := clampi(floori((min_wx / span_x) * map_f), 0, TRAIL_MAP_SIZE - 1)
	var x1 := clampi(ceili((max_wx / span_x) * map_f), 0, TRAIL_MAP_SIZE - 1)
	var y0 := clampi(floori((min_wz / span_z) * map_f), 0, TRAIL_MAP_SIZE - 1)
	var y1 := clampi(ceili((max_wz / span_z) * map_f), 0, TRAIL_MAP_SIZE - 1)

	var center_2d := Vector2(world_pos.x, world_pos.z)
	var inv_radius := 1.0 / radius

	for py in range(y0, y1 + 1):
		var pz := _cluster_world_min.y + ((float(py) + 0.5) / map_f) * span_z
		for px in range(x0, x1 + 1):
			var px_m := _cluster_world_min.x + ((float(px) + 0.5) / map_f) * span_x
			var d_norm := Vector2(px_m, pz).distance_to(center_2d) * inv_radius
			if d_norm >= 1.45:
				continue

			var idx := (py * TRAIL_MAP_SIZE + px) * 4
			if d_norm < 1.0:
				var rut_add := int((1.0 - smoothstep(0.18, 1.0, d_norm)) * 228.0 * strength)
				_trail_bytes[idx] = mini(255, maxi(_trail_bytes[idx], rut_add))
				_trail_bytes[idx + 2] = mini(255, maxi(_trail_bytes[idx + 2], rut_add))
				_trail_bytes[idx + 1] = mini(_trail_bytes[idx + 1], maxi(0, 200 - rut_add * 2))
			elif _trail_bytes[idx] < 48:
				var rim_bell := maxf(0.0, 1.0 - absf(d_norm - 1.18) / 0.28)
				if rim_bell > 0.0:
					var clear_factor := float(255 - _trail_bytes[idx]) / 255.0
					var rim_add := int(rim_bell * 145.0 * strength * clear_factor)
					_trail_bytes[idx + 1] = mini(255, maxi(_trail_bytes[idx + 1], rim_add))

	_trail_dirty_min.x = mini(_trail_dirty_min.x, x0)
	_trail_dirty_min.y = mini(_trail_dirty_min.y, y0)
	_trail_dirty_max.x = maxi(_trail_dirty_max.x, x1)
	_trail_dirty_max.y = maxi(_trail_dirty_max.y, y1)
	_trail_needs_upload = true
	_trail_stamp_count += 1


func _update_trail_buffer(delta: float) -> void:
	if _trail_dirty_max.x >= _trail_dirty_min.x:
		_trail_fade_accum += delta
		if _trail_fade_accum >= TRAIL_FADE_TICK_SECONDS:
			var step_secs := _trail_fade_accum
			_trail_fade_accum = 0.0
			var rut_decay := maxi(1, roundi(255.0 * step_secs / maxf(trail_lifetime_seconds, 0.5)))
			var ripple_decay := maxi(2, rut_decay * 4)
			var any_left := false
			var next_min := Vector2i(TRAIL_MAP_SIZE, TRAIL_MAP_SIZE)
			var next_max := Vector2i(-1, -1)
			for py in range(_trail_dirty_min.y, _trail_dirty_max.y + 1):
				for px in range(_trail_dirty_min.x, _trail_dirty_max.x + 1):
					var idx := (py * TRAIL_MAP_SIZE + px) * 4
					var r_val := maxi(0, _trail_bytes[idx] - rut_decay)
					var g_val := maxi(0, _trail_bytes[idx + 1] - rut_decay)
					var b_val := maxi(0, _trail_bytes[idx + 2] - ripple_decay)
					_trail_bytes[idx] = r_val
					_trail_bytes[idx + 1] = g_val
					_trail_bytes[idx + 2] = b_val
					if r_val > 0 or g_val > 0 or b_val > 0:
						any_left = true
						next_min.x = mini(next_min.x, px)
						next_min.y = mini(next_min.y, py)
						next_max.x = maxi(next_max.x, px)
						next_max.y = maxi(next_max.y, py)
			if any_left:
				_trail_dirty_min = next_min
				_trail_dirty_max = next_max
			else:
				_trail_dirty_min = Vector2i(TRAIL_MAP_SIZE, TRAIL_MAP_SIZE)
				_trail_dirty_max = Vector2i(-1, -1)
			_trail_needs_upload = true

	if _trail_needs_upload and _trail_image != null and _trail_texture != null:
		_trail_needs_upload = false
		_trail_image.set_data(
			TRAIL_MAP_SIZE, TRAIL_MAP_SIZE, false, Image.FORMAT_RGBA8, _trail_bytes
		)
		_trail_texture.update(_trail_image)


func _clear_player_effects() -> void:
	var source_id := get_instance_id()
	if is_instance_valid(_applied_player):
		_applied_player.set_in_mud_by(source_id, false)
		_applied_player.clear_surface_move_modifier(source_id)
		_applied_player.set_dash_blocked_by(source_id, false)
	_applied_player = null
	_player_inside = false
	_distance_since_step = 0.0
	_step_counter = 0
	if is_instance_valid(_anim_pool):
		_anim_pool.clear_all()


func _resolve_player() -> Player:
	if is_instance_valid(player):
		return player
	if is_inside_tree():
		var manager := get_node_or_null("/root/GameManager")
		if manager != null:
			var managed := manager.get("player") as Player
			if is_instance_valid(managed):
				return managed
		return get_tree().get_first_node_in_group("player") as Player
	return null
