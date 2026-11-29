@tool
class_name MudZone
extends Node3D
## Swamp mud terrain biome zone: replaces ground dust with persistent footstep furrows, animated
## rising bubbles, muddy water splash bursts, wet mud spreads, -50% speed, and Shift dash lock.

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
const DECAL_GROUND_OFFSET_METERS: float = 0.032
const ENTRY_PRINT_RADIUS_METERS: float = 0.32
const MIN_SIZE_METERS: float = 2.0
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
			_clear_player_effects()
		_sync_visual_state()
## Width (X) and depth (Z) of the swamp mud terrain region in meters.
@export var size := Vector2(10.5, 6.4):
	set(value):
		size = Vector2(maxf(value.x, MIN_SIZE_METERS), maxf(value.y, MIN_SIZE_METERS))
		_request_rebuild()
@export var terrain_shape: TerrainShape = TerrainShape.ORGANIC_BOG:
	set(value):
		terrain_shape = value
		_sync_style_uniforms()
## Match the painted meandering terrain rather than rectangular corners.
@export var use_ellipse_containment: bool = true
@export_range(0.5, 1.0, 0.02) var ellipse_fill_ratio: float = 0.76
## Ground move speed multiplier while Foxy traverses this mud terrain (0.5 = -50% speed).
@export_range(0.1, 1.0, 0.05, "suffix:x") var move_speed_multiplier: float = 0.5
## Lock Shift dash attempts while Foxy traverses this mud terrain.
@export var block_dash: bool = true
@export_range(0.0, 3.0, 0.1, "suffix:m") var floor_tolerance: float = 1.4

@export_group("Visual & Trail Simulation")
@export var terrain_style: TerrainStyle = TerrainStyle.RANDOM:
	set(value):
		terrain_style = value
		_sync_variant_uniforms()
@export var mud_tint: Color = Color.WHITE:
	set(value):
		mud_tint = value
		_sync_style_uniforms()
@export var wet_sheen_color := Color(0.64, 0.56, 0.39, 1.0):
	set(value):
		wet_sheen_color = value
		_sync_style_uniforms()
@export var deep_mire_color := Color(0.14, 0.10, 0.07, 1.0):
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
	if not Engine.is_editor_hint():
		add_to_group(MUD_ZONE_GROUP)
	_init_trail_buffer()
	_ensure_internal_nodes()
	_rebuild()
	_sync_visual_state()
	if not Engine.is_editor_hint() and enabled:
		_update_player_state(0.0)


func _exit_tree() -> void:
	_clear_player_effects()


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


func get_resolved_style_index() -> int:
	if terrain_style != TerrainStyle.RANDOM:
		return clampi(int(terrain_style), 0, TERRAIN_TEXTURES.size() - 1)
	var key := "%s|%d|%d" % [name, roundi(position.x * 10.0), roundi(position.z * 10.0)]
	return absi(key.hash()) % TERRAIN_TEXTURES.size()


func contains_world_point(world_point: Vector3) -> bool:
	var local := to_local(world_point)
	if absf(local.y) > floor_tolerance:
		return false
	var half_x := maxf(size.x * 0.5, 0.1)
	var half_z := maxf(size.y * 0.5, 0.1)
	var nx := local.x / half_x
	var nz := local.z / half_z
	if terrain_shape == TerrainShape.BROAD_MARSH:
		return absf(nx) <= 0.90 and absf(nz) <= 0.90
	if use_ellipse_containment:
		return nx * nx + nz * nz <= ellipse_fill_ratio
	return absf(nx) <= 1.0 and absf(nz) <= 1.0


func get_trail_stamp_count() -> int:
	return _trail_stamp_count


func get_trail_intensity_at_world_point(world_point: Vector3) -> float:
	if _trail_bytes.is_empty():
		return 0.0
	var local := to_local(world_point)
	var u := clampf(local.x / maxf(size.x, 0.1) + 0.5, 0.0, 0.999)
	var v := clampf(local.z / maxf(size.y, 0.1) + 0.5, 0.0, 0.999)
	var px := int(u * float(TRAIL_MAP_SIZE))
	var py := int(v * float(TRAIL_MAP_SIZE))
	var idx := (py * TRAIL_MAP_SIZE + px) * 4
	return float(_trail_bytes[idx]) / 255.0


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


func _rebuild() -> void:
	if not is_instance_valid(_decal_mesh):
		return
	if _decal_material == null:
		_decal_material = ShaderMaterial.new()
		_decal_material.shader = SURFACE_SHADER
		_decal_material.set_shader_parameter(
			"seed_offset", fmod(absf(float(get_instance_id()) * 0.173), 30.0)
		)
	if _trail_texture != null:
		_decal_material.set_shader_parameter("trail_map", _trail_texture)

	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = _decal_material
	_decal_mesh.mesh = plane
	var layer_offset := float(absi(get_instance_id()) % 8) * 0.0012
	_decal_mesh.position = Vector3(0.0, DECAL_GROUND_OFFSET_METERS + layer_offset, 0.0)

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
			)
		)
	_rebuild_debug_outline()
	_sync_variant_uniforms()
	_sync_style_uniforms()
	_sync_visual_state()


func _rebuild_debug_outline() -> void:
	if not is_instance_valid(_debug_mesh):
		return
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.62, 0.28, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var segments := 36
	var half_x := size.x * 0.5 * (sqrt(ellipse_fill_ratio) if use_ellipse_containment else 1.0)
	var half_z := size.y * 0.5 * (sqrt(ellipse_fill_ratio) if use_ellipse_containment else 1.0)
	for i in range(segments):
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		mesh.surface_add_vertex(Vector3(cos(a0) * half_x, 0.08, sin(a0) * half_z))
		mesh.surface_add_vertex(Vector3(cos(a1) * half_x, 0.08, sin(a1) * half_z))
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
	_decal_material.set_shader_parameter("zone_size", size)
	_decal_material.set_shader_parameter("shape_mode", float(terrain_shape))
	_decal_material.set_shader_parameter("mud_tint", mud_tint)
	_decal_material.set_shader_parameter("wet_sheen_color", wet_sheen_color)
	_decal_material.set_shader_parameter("deep_mire_color", deep_mire_color)
	_decal_material.set_shader_parameter("swirl_speed", swirl_speed)
	_decal_material.set_shader_parameter("sheen_strength", sheen_strength)
	_decal_material.set_shader_parameter("opacity", opacity)


func _sync_visual_state() -> void:
	var show := enabled and (not Engine.is_editor_hint() or preview_in_editor)
	if is_instance_valid(_decal_mesh):
		_decal_mesh.visible = show
	if is_instance_valid(_anim_pool):
		_anim_pool.visible = show and not Engine.is_editor_hint()
	_sync_debug_visibility()


func _sync_debug_visibility() -> void:
	if not is_instance_valid(_debug_mesh):
		return
	var show := show_debug_bounds and (Engine.is_editor_hint() or debug_in_game)
	_debug_mesh.visible = enabled and show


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
	_stamp_trail_point(step_local, 0.96 if is_entry else 0.86, radius)

	if is_instance_valid(_anim_pool) and animate_surface_events:
		_anim_pool.spawn_splash_at(step_local, 0.92 if is_entry else 0.72)
		if is_entry or _step_counter % 2 == 0:
			_anim_pool.spawn_spread_at(step_local, 0.78 if is_entry else 0.54)


func _stamp_trail_point(local_pos: Vector3, strength: float, radius_meters: float) -> void:
	if _trail_bytes.is_empty():
		return
	var radius := maxf(radius_meters, 0.10)
	var outer_margin := radius * 1.48
	var min_lx := local_pos.x - outer_margin
	var max_lx := local_pos.x + outer_margin
	var min_lz := local_pos.z - outer_margin
	var max_lz := local_pos.z + outer_margin

	var map_f := float(TRAIL_MAP_SIZE)
	var x0 := clampi(floori((min_lx / maxf(size.x, 0.1) + 0.5) * map_f), 0, TRAIL_MAP_SIZE - 1)
	var x1 := clampi(ceili((max_lx / maxf(size.x, 0.1) + 0.5) * map_f), 0, TRAIL_MAP_SIZE - 1)
	var y0 := clampi(floori((min_lz / maxf(size.y, 0.1) + 0.5) * map_f), 0, TRAIL_MAP_SIZE - 1)
	var y1 := clampi(ceili((max_lz / maxf(size.y, 0.1) + 0.5) * map_f), 0, TRAIL_MAP_SIZE - 1)

	var center_2d := Vector2(local_pos.x, local_pos.z)
	var inv_radius := 1.0 / radius

	for py in range(y0, y1 + 1):
		var pz := ((float(py) + 0.5) / map_f - 0.5) * size.y
		for px in range(x0, x1 + 1):
			var px_m := ((float(px) + 0.5) / map_f - 0.5) * size.x
			var d_norm := Vector2(px_m, pz).distance_to(center_2d) * inv_radius
			if d_norm >= 1.45:
				continue

			var idx := (py * TRAIL_MAP_SIZE + px) * 4
			if d_norm < 1.0:
				var rut_add := int((1.0 - smoothstep(0.18, 1.0, d_norm)) * 228.0 * strength)
				_trail_bytes[idx] = mini(255, maxi(_trail_bytes[idx], rut_add))
				_trail_bytes[idx + 2] = mini(255, maxi(_trail_bytes[idx + 2], rut_add))
				# Dampen displaced rim inside circular pockets so nearby steps blend cleanly.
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
