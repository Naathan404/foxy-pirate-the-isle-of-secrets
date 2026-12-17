# gdlint: disable=max-file-lines
# The fog field simulation and its rendering share one lifecycle in this node.
@tool
class_name DenseFogZone
extends Node3D
## Type 2 fixed-region dense fog: obscures everything underneath behind slow-churning shader
## clouds and mist particles, eroding outward around approaching players and regrowing from edges.

signal player_entered(player_node: Node3D)
signal player_exited(player_node: Node3D)

const FOG_ZONE_GROUP := &"dense_fog_zones"
const CANOPY_SHADER := preload("res://world/gimmick/fog/dense_fog_canopy.gdshader")
const PUFF_SHADER := preload("res://world/gimmick/fog/dense_fog_puff.gdshader")
const MOTE_SHADER := preload("res://world/gimmick/fog/dense_fog_mote.gdshader")
const NOISE_TEXTURE := preload("res://world/gimmick/fog/fog_noise.tres")
const MOTE_TEXTURE := preload("res://assets/sprites/effects/fog/fog_mote.png")
const DEBUG_MESH := preload("res://world/gimmick/fog/dense_fog_debug_mesh.gd")

const MIN_SIZE_METERS := 1.0
const MIN_HEIGHT_METERS := 0.5
const MIN_REVEAL_RADIUS_METERS := 0.4
const BASE_SLICE_HEIGHT_METERS := 0.14
const CULL_PADDING_METERS := 3.0
const MAX_PUFF_CELLS := 420
const MIN_PARTICLE_COUNT := 12
const MAX_PARTICLE_COUNT := 220
const FIELD_CELL_METERS := 0.42
const MIN_FIELD_CELLS := 20
const MAX_FIELD_CELLS := 64
const REVEAL_REACH_SOFTNESS_SCALE := 0.80
const MIN_CREEP_SOURCE_DENSITY := 0.06
## Below this a cell still regrows; at or above it the cell counts as dense and stops changing.
const THIN_DENSITY := 0.999

@export_group("Zone Area")
## Width (X) and depth (Z) of the dense fog region in meters; editable directly per room.
@export var size: Vector2 = Vector2(14.0, 12.0):
	set(value):
		size = Vector2(maxf(value.x, MIN_SIZE_METERS), maxf(value.y, MIN_SIZE_METERS))
		_request_rebuild()
## Vertical thickness of the cloud bank in meters so tall actors/props beneath are hidden.
@export_range(0.5, 12.0, 0.1, "suffix:m") var fog_height: float = 3.2:
	set(value):
		fog_height = maxf(value, MIN_HEIGHT_METERS)
		_request_rebuild()
## Organic cloud spill distance past the nominal rectangle border.
@export_range(0.2, 6.0, 0.1, "suffix:m") var edge_softness: float = 2.6:
	set(value):
		edge_softness = maxf(value, 0.2)
		_request_rebuild()
## Vertical margin around [0, fog_height] when testing whether a world point is inside.
@export_range(0.0, 4.0, 0.1, "suffix:m") var floor_tolerance: float = 1.5

@export_group("Close-Range Reveal")
## Compact clearing radius around the player while Mist-Sight is active.
@export_range(0.4, 15.0, 0.1, "suffix:m") var reveal_radius_meters: float = 1.5:
	set(value):
		reveal_radius_meters = maxf(value, MIN_REVEAL_RADIUS_METERS)
		_sync_reveal_uniforms()
## Smoky transition ring outside reveal_radius_meters before fog turns opaque again.
@export_range(0.2, 8.0, 0.1, "suffix:m") var reveal_softness_meters: float = 2.3:
	set(value):
		reveal_softness_meters = maxf(value, 0.2)
		_sync_reveal_uniforms()
## Tight hazy core around Foxy inside fog without Mist-Sight (never cuts a wide clean circle).
@export_range(0.0, 5.0, 0.05, "suffix:m") var passive_reveal_radius_meters: float = 0.35
@export_range(0.2, 5.0, 0.05, "suffix:m") var passive_reveal_softness_meters: float = 1.55
## Misty veil kept right over Foxy when passively thinning fog without LuminousBloom.
@export_range(0.0, 0.85, 0.02) var passive_core_min_density: float = 0.54
## Inner body radius around Foxy where fog dissolves smoothly outward.
@export_range(0.2, 4.0, 0.05, "suffix:m") var body_clear_radius_meters: float = 0.65
## Speed at which fog clears around Foxy (~1.7 s, slightly shorter than blinding).
@export_range(0.2, 10.0, 0.05) var fog_clear_speed: float = 0.85
## Speed (m/s) at which surrounding fog banks drift gradually back into cleared pockets.
@export_range(0.1, 6.0, 0.05, "suffix:m/s") var fog_regrow_speed: float = 0.85
## Light residual mist density kept during active Mist-Sight clearing.
@export_range(0.0, 0.75, 0.02) var cleared_residual_opacity: float = 0.20:
	set(value):
		cleared_residual_opacity = clampf(value, 0.0, 0.75)
		_sync_style_uniforms()
## How close to the outer rectangle edge counts as entered for player_entered/exited signals.
@export_range(0.0, 2.0, 0.05, "suffix:m") var entry_feather_meters: float = 0.35
## Vertical torso/eye anchor above the player origin used to align the camera sightline clearing.
@export_range(0.0, 2.5, 0.05, "suffix:m") var player_eye_height_meters: float = 0.9
## Speed at which the auxiliary reveal meter tracks active clearing.
@export_range(0.2, 20.0, 0.05) var reveal_fade_speed: float = 0.65
## Kept for inspector compatibility; nearby zones erode naturally whenever Foxy is within reach.
@export var share_reveal_across_zones: bool = true
## When true, close-range fog clearing only opens while the player has Mist-Sight active.
@export var require_mist_vision: bool = true

@export_group("Appearance & Motion")
@export var fog_color: Color = Color(0.86, 0.91, 0.89, 1.0):
	set(value):
		fog_color = value
		_sync_style_uniforms()
@export var fog_shadow_color: Color = Color(0.58, 0.67, 0.66, 1.0):
	set(value):
		fog_shadow_color = value
		_sync_style_uniforms()
@export_range(0.2, 1.5, 0.05) var density: float = 1.0:
	set(value):
		density = clampf(value, 0.2, 1.5)
		_sync_style_uniforms()
## Gentle internal churn speed for calm rolling wisps while keeping the core dense and grounded.
@export_range(0.0, 1.5, 0.02) var churn_speed: float = 0.10:
	set(value):
		churn_speed = maxf(value, 0.0)
		_sync_style_uniforms()
@export_range(0.0, 1.5, 0.02, "suffix:m") var puff_sway_amplitude: float = 0.18:
	set(value):
		puff_sway_amplitude = maxf(value, 0.0)
		_sync_style_uniforms()
@export_range(1.2, 7.0, 0.1, "suffix:m") var puff_scale: float = 3.8:
	set(value):
		puff_scale = maxf(value, 1.2)
		_request_rebuild()
@export_range(2, 8, 1) var canopy_slice_count: int = 6:
	set(value):
		canopy_slice_count = clampi(value, 2, 8)
		_request_rebuild()
@export_range(0.0, 2.0, 0.05) var particle_density_per_sqm: float = 0.55:
	set(value):
		particle_density_per_sqm = maxf(value, 0.0)
		_request_rebuild()
@export_range(-128, 115, 1) var fog_render_priority: int = 12:
	set(value):
		fog_render_priority = clampi(value, -128, 115)
		_request_rebuild()
@export var random_seed: int = 1337:
	set(value):
		random_seed = value
		_request_rebuild()

@export_group("Player & Debug")
## Optional direct reference to Player; auto-detects GameManager or group "player" when unset.
@export var player: Player
@export var show_debug_bounds: bool = true:
	set(value):
		show_debug_bounds = value
		_rebuild_debug()
@export var debug_in_game: bool = false:
	set(value):
		debug_in_game = value
		_rebuild_debug()
@export var bounds_debug_color: Color = Color(0.35, 0.92, 0.86, 0.75)
@export var reveal_debug_color: Color = Color(1.0, 0.82, 0.25, 0.9)
@export var preview_in_editor: bool = true:
	set(value):
		preview_in_editor = value
		_request_rebuild()
@export var animate_editor_preview: bool = true
@export var preview_reveal_at_center: bool = false:
	set(value):
		preview_reveal_at_center = value
		_sync_reveal_uniforms()

var _canopy_root: Node3D
var _puff_root: Node3D
var _particles: GPUParticles3D
var _debug_mesh: MeshInstance3D
var _canopy_materials: Array[ShaderMaterial] = []
var _puff_materials: Array[ShaderMaterial] = []
var _mote_material: ShaderMaterial
var _fog_time: float = 0.0
var _player_inside: bool = false
var _player_clearing: bool = false
var _reveal_amount: float = 0.0
var _reveal_origin: Vector3 = Vector3.ZERO
var _initial_player_checked: bool = false
var _rebuild_pending: bool = false
var _preview_reveal_active: bool = false
var _field_cols: int = 0
var _field_rows: int = 0
var _field_span: Vector2 = Vector2(20.7, 18.7)
var _field_step: Vector2 = Vector2(0.42, 0.42)
var _field_density: PackedFloat32Array = PackedFloat32Array()
var _field_next: PackedFloat32Array = PackedFloat32Array()
var _field_bytes: PackedByteArray = PackedByteArray()
var _field_image: Image
var _field_texture: ImageTexture
var _active_bursts: Array[Dictionary] = []
## Cells below full density, as an inclusive column/row rectangle; empty when none is. Only
## these cells and those a clearing reaches can change, so a step skips the rest of the field.
var _thin_cells := Rect2i()
## Cells written since the field texture was last uploaded; `_upload_all` covers every cell.
var _dirty_cells := Rect2i()
var _upload_all := true
var _fixed_reveal_sources: Dictionary[Node3D, float] = {}


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(FOG_ZONE_GROUP)
	_ensure_internal_nodes()
	_rebuild()
	if not Engine.is_editor_hint():
		_update_player_tracking(0.0, true)


func _process(delta: float) -> void:
	var step := maxf(delta, 0.0)
	if Engine.is_editor_hint():
		if preview_in_editor and animate_editor_preview:
			_fog_time += step
			_sync_time_uniforms()
		var toggled := preview_reveal_at_center != _preview_reveal_active
		_preview_reveal_active = preview_reveal_at_center
		if preview_reveal_at_center:
			_reveal_origin = global_position + Vector3.UP * player_eye_height_meters
			_player_clearing = true
			_reveal_amount = 1.0
			_step_fog_field(
				step if animate_editor_preview else 10.0,
				true,
				Vector2.ZERO,
				toggled and not animate_editor_preview
			)
		else:
			_player_clearing = false
			_reveal_amount = 0.0
			if toggled:
				_reset_field_dense()
			elif animate_editor_preview:
				_step_fog_field(step, false, Vector2.ZERO, false)
		_sync_reveal_uniforms()
		return

	_fog_time += step
	_sync_time_uniforms()
	_update_player_tracking(step, not _initial_player_checked)
	_initial_player_checked = true
	if debug_in_game and show_debug_bounds:
		_rebuild_debug()


func set_fog_size(next_size: Vector2) -> void:
	size = next_size


func set_fixed_reveal(source: Node3D, radius: float) -> void:
	if not is_instance_valid(source):
		return
	if get_horizontal_distance_to_zone(source.global_position) >= radius:
		return
	if not _fixed_reveal_sources.has(source):
		source.tree_exiting.connect(_remove_fixed_reveal.bind(source), CONNECT_ONE_SHOT)
	_fixed_reveal_sources[source] = radius


func clear_fixed_reveal(source: Node3D) -> void:
	if not _fixed_reveal_sources.erase(source) or not is_instance_valid(source):
		return
	source.tree_exiting.disconnect(_remove_fixed_reveal.bind(source))


func _remove_fixed_reveal(source: Node3D) -> void:
	_fixed_reveal_sources.erase(source)


func is_inside_fixed_reveal(world_point: Vector3) -> bool:
	if not is_world_point_inside_entry(world_point):
		return false
	for source: Node3D in _fixed_reveal_sources:
		if is_instance_valid(source):
			var offset := world_point - source.global_position
			var radius := _fixed_reveal_sources[source]
			if Vector2(offset.x, offset.z).length_squared() < radius * radius:
				return true
	return false


func set_player(target_player: Player) -> void:
	player = target_player
	_initial_player_checked = false


func contains_world_point(world_point: Vector3) -> bool:
	var local := to_local(world_point)
	var half := size * 0.5
	if absf(local.x) > half.x or absf(local.z) > half.y:
		return false
	return local.y >= -floor_tolerance and local.y <= fog_height + floor_tolerance


func is_world_point_inside_entry(world_point: Vector3) -> bool:
	var local := to_local(world_point)
	if local.y < -floor_tolerance or local.y > fog_height + floor_tolerance:
		return false
	return get_horizontal_distance_to_zone(world_point) <= entry_feather_meters


func get_horizontal_distance_to_zone(world_point: Vector3) -> float:
	var local := to_local(world_point)
	var half := size * 0.5
	var outside := Vector2(maxf(0.0, absf(local.x) - half.x), maxf(0.0, absf(local.z) - half.y))
	return outside.length()


func is_player_inside() -> bool:
	return _player_inside


func is_player_clearing() -> bool:
	return _player_clearing


func get_reveal_amount() -> float:
	return _reveal_amount


func get_fog_time() -> float:
	return _fog_time


func get_fog_density_at_world_point(world_point: Vector3) -> float:
	if not is_inside_tree():
		return 1.0
	var local := to_local(world_point)
	return _sample_field_at_local(local.x, local.z)


func is_point_revealed(world_point: Vector3) -> bool:
	if not contains_world_point(world_point):
		return true
	return get_fog_density_at_world_point(world_point) < 0.45


func reveal_burst_at_world_point(world_point: Vector3, radius_meters: float = 4.5) -> void:
	if _field_cols <= 0 or _field_rows <= 0 or _field_density.is_empty():
		return
	var local := to_local(world_point)
	if local.y < -floor_tolerance - 1.0 or local.y > fog_height + floor_tolerance + 1.0:
		return
	var burst_radius := maxf(radius_meters, 0.4)
	(
		_active_bursts
		. append(
			{
				"center": Vector2(local.x, local.z),
				"radius": burst_radius,
				"core": minf(reveal_radius_meters, burst_radius * 0.45),
				"remaining": 1.65,
			}
		)
	)


func _ensure_internal_nodes() -> void:
	if not is_instance_valid(_canopy_root):
		_canopy_root = get_node_or_null("FogCanopyRoot") as Node3D
		if not is_instance_valid(_canopy_root):
			_canopy_root = Node3D.new()
			_canopy_root.name = "FogCanopyRoot"
			add_child(_canopy_root, false, Node.INTERNAL_MODE_BACK)

	if not is_instance_valid(_puff_root):
		_puff_root = get_node_or_null("FogPuffRoot") as Node3D
		if not is_instance_valid(_puff_root):
			_puff_root = Node3D.new()
			_puff_root.name = "FogPuffRoot"
			add_child(_puff_root, false, Node.INTERNAL_MODE_BACK)

	if not is_instance_valid(_particles):
		_particles = get_node_or_null("FogMistParticles") as GPUParticles3D
		if not is_instance_valid(_particles):
			_particles = GPUParticles3D.new()
			_particles.name = "FogMistParticles"
			_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_particles.local_coords = true
			add_child(_particles, false, Node.INTERNAL_MODE_BACK)

	if not is_instance_valid(_debug_mesh):
		_debug_mesh = get_node_or_null("FogBoundsDebug") as MeshInstance3D
		if not is_instance_valid(_debug_mesh):
			_debug_mesh = MeshInstance3D.new()
			_debug_mesh.name = "FogBoundsDebug"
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
	if not is_instance_valid(_canopy_root) or not is_instance_valid(_puff_root):
		return
	var show_visuals := not Engine.is_editor_hint() or preview_in_editor
	_canopy_root.visible = show_visuals
	_puff_root.visible = show_visuals
	if is_instance_valid(_particles):
		_particles.visible = show_visuals and particle_density_per_sqm > 0.0
	_rebuild_field()
	if show_visuals:
		_rebuild_canopy()
		_rebuild_puffs()
		_rebuild_particles()
	_sync_style_uniforms()
	_sync_time_uniforms()
	_sync_reveal_uniforms()
	_rebuild_debug()


func _rebuild_canopy() -> void:
	for child in _canopy_root.get_children():
		_canopy_root.remove_child(child)
		child.queue_free()
	_canopy_materials.clear()

	var sheet_size := _field_span
	var subdiv_x := clampi(ceili(sheet_size.x / 3.0), 2, 24)
	var subdiv_z := clampi(ceili(sheet_size.y / 3.0), 2, 24)
	var bounds := AABB(
		Vector3(-sheet_size.x * 0.5, -0.5, -sheet_size.y * 0.5),
		Vector3(sheet_size.x, fog_height + 1.0, sheet_size.y)
	)

	for slice_index in range(canopy_slice_count):
		var ratio := float(slice_index) / maxf(1.0, float(canopy_slice_count - 1))
		var slice_y := lerpf(BASE_SLICE_HEIGHT_METERS, fog_height, ratio)
		var mat := ShaderMaterial.new()
		mat.shader = CANOPY_SHADER
		mat.render_priority = fog_render_priority + slice_index
		mat.set_shader_parameter("noise_texture", NOISE_TEXTURE)
		mat.set_shader_parameter("zone_size", size)
		mat.set_shader_parameter("field_span", _field_span)
		mat.set_shader_parameter("edge_softness", edge_softness)
		mat.set_shader_parameter("slice_index_ratio", ratio)
		mat.set_shader_parameter("slice_height_meters", slice_y)

		var plane := PlaneMesh.new()
		plane.size = sheet_size
		plane.subdivide_width = subdiv_x
		plane.subdivide_depth = subdiv_z
		plane.material = mat

		var instance := MeshInstance3D.new()
		instance.name = "CanopySlice_%02d" % slice_index
		instance.mesh = plane
		instance.position = Vector3(0.0, slice_y, 0.0)
		instance.custom_aabb = bounds
		instance.extra_cull_margin = CULL_PADDING_METERS
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_canopy_root.add_child(instance)
		_canopy_materials.append(mat)


func _rebuild_puffs() -> void:
	for child in _puff_root.get_children():
		_puff_root.remove_child(child)
		child.queue_free()
	_puff_materials.clear()

	var area_span := size + Vector2.ONE * (edge_softness * 0.35)
	var spacing := clampf(puff_scale * 0.45, 0.85, 3.0)
	var cols := maxi(2, ceili(area_span.x / spacing))
	var rows := maxi(2, ceili(area_span.y / spacing))
	if cols * rows > MAX_PUFF_CELLS:
		var scale_factor := sqrt(float(cols * rows) / float(MAX_PUFF_CELLS))
		spacing *= scale_factor
		cols = maxi(2, ceili(area_span.x / spacing))
		rows = maxi(2, ceili(area_span.y / spacing))

	var entries: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var half_span := area_span * 0.5
	var half_zone := size * 0.5
	var cell_w := area_span.x / float(cols)
	var cell_d := area_span.y / float(rows)

	for row in range(rows):
		for col in range(cols):
			var px := -half_span.x + (float(col) + 0.5 + rng.randf_range(-0.36, 0.36)) * cell_w
			var pz := -half_span.y + (float(row) + 0.5 + rng.randf_range(-0.36, 0.36)) * cell_d
			var edge_norm := maxf(
				absf(px) / maxf(half_zone.x, 0.5), absf(pz) / maxf(half_zone.y, 0.5)
			)
			var is_rim := edge_norm > 0.78
			var puff_size := puff_scale * rng.randf_range(0.84, 1.26)
			var aspect_x := rng.randf_range(1.05, 1.32)
			var aspect_y := rng.randf_range(0.78, 0.96)
			var min_puff_y := maxf(0.65, puff_size * aspect_y * 0.34)
			var max_puff_y := maxf(min_puff_y + 0.15, fog_height * (0.62 if is_rim else 0.96))
			var py := rng.randf_range(min_puff_y, max_puff_y)
			var basis := Basis.IDENTITY.scaled(
				Vector3(puff_size * aspect_x, puff_size * aspect_y, 1.0)
			)
			var xform := Transform3D(basis, Vector3(px, py, pz))
			var height_ratio := clampf(py / maxf(fog_height, 0.1), 0.0, 1.0)
			var tint_mix := clampf(height_ratio * 0.55 + rng.randf_range(0.1, 0.5), 0.0, 1.0)
			var edge_alpha := lerpf(0.68, 0.08, clampf((edge_norm - 0.40) / 0.58, 0.0, 1.0))
			(
				entries
				. append(
					{
						"transform": xform,
						"custom": Color(rng.randf(), height_ratio, tint_mix, edge_alpha),
					}
				)
			)

	var aabb := AABB(
		Vector3(-area_span.x * 0.5 - puff_scale, -0.5, -area_span.y * 0.5 - puff_scale),
		Vector3(
			area_span.x + puff_scale * 2.0,
			fog_height + puff_scale + 1.0,
			area_span.y + puff_scale * 2.0
		)
	)
	if entries.is_empty():
		return

	var mat := ShaderMaterial.new()
	mat.shader = PUFF_SHADER
	mat.render_priority = fog_render_priority + canopy_slice_count
	mat.set_shader_parameter("noise_texture", NOISE_TEXTURE)

	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = entries.size()
	for idx in range(entries.size()):
		var entry: Dictionary = entries[idx]
		multimesh.set_instance_transform(idx, entry["transform"])
		multimesh.set_instance_custom_data(idx, entry["custom"])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CloudBillows"
	mmi.multimesh = multimesh
	mmi.custom_aabb = aabb
	mmi.extra_cull_margin = CULL_PADDING_METERS
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_puff_root.add_child(mmi)
	_puff_materials.append(mat)


func _rebuild_particles() -> void:
	if not is_instance_valid(_particles):
		return
	if particle_density_per_sqm <= 0.0:
		_particles.emitting = false
		return

	var area := size.x * size.y
	var desired_particles := roundi(area * particle_density_per_sqm)
	_particles.amount = clampi(desired_particles, MIN_PARTICLE_COUNT, MAX_PARTICLE_COUNT)
	_particles.lifetime = 5.5
	_particles.preprocess = 3.0
	_particles.position = Vector3(0.0, fog_height * 0.48, 0.0)
	_particles.visibility_aabb = AABB(
		Vector3(-size.x * 0.5 - 2.0, -fog_height * 0.6, -size.y * 0.5 - 2.0),
		Vector3(size.x + 4.0, fog_height + 3.0, size.y + 4.0)
	)

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(size.x * 0.5, maxf(0.2, fog_height * 0.42), size.y * 0.5)
	process.direction = Vector3(1.0, 0.15, 0.25)
	process.spread = 180.0
	process.initial_velocity_min = 0.06
	process.initial_velocity_max = 0.22
	process.gravity = Vector3(0.0, 0.02, 0.0)
	process.scale_min = 0.7
	process.scale_max = 1.45

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	grad.colors = PackedColorArray(
		[
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.36),
			Color(1.0, 1.0, 1.0, 0.28),
			Color(1.0, 1.0, 1.0, 0.0),
		]
	)
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	process.color_ramp = ramp
	_particles.process_material = process

	_mote_material = ShaderMaterial.new()
	_mote_material.shader = MOTE_SHADER
	_mote_material.render_priority = fog_render_priority + canopy_slice_count + 1
	_mote_material.set_shader_parameter("mote_texture", MOTE_TEXTURE)
	_mote_material.set_shader_parameter("use_fog_field", 1.0)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.45)
	quad.material = _mote_material
	_particles.draw_pass_1 = quad
	_particles.emitting = true


func _update_player_tracking(delta: float, snap_immediately: bool) -> void:
	var active_player := _resolve_player()
	var was_inside := _player_inside
	var has_player := is_instance_valid(active_player)
	var clear_center_local := Vector2.ZERO
	var clear_active := false
	var field_clear_active := false
	var active_core_radius := reveal_radius_meters
	var active_clear_reach := _get_clear_reach()
	var active_core_floor := 0.0

	if has_player:
		var player_pos := active_player.global_position
		var local := to_local(player_pos)
		var vert_ok := local.y >= -floor_tolerance and local.y <= fog_height + floor_tolerance
		var dist_to_box := get_horizontal_distance_to_zone(player_pos)
		_player_inside = is_world_point_inside_entry(player_pos)
		var has_vision := (
			not require_mist_vision
			or (is_instance_valid(active_player) and active_player.has_mist_vision())
		)
		var max_clear_dist := _get_clear_reach() + edge_softness * 0.95
		clear_active = has_vision and vert_ok and dist_to_box <= max_clear_dist
		clear_center_local = Vector2(local.x, local.z)
		_reveal_origin = player_pos + Vector3.UP * player_eye_height_meters

		if clear_active:
			field_clear_active = true
		elif vert_ok and passive_reveal_radius_meters > 0.05:
			var passive_reach := (
				passive_reveal_radius_meters
				+ passive_reveal_softness_meters * REVEAL_REACH_SOFTNESS_SCALE
			)
			if dist_to_box <= passive_reach + edge_softness * 0.5:
				field_clear_active = true
				active_core_radius = passive_reveal_radius_meters
				active_clear_reach = passive_reach
				active_core_floor = passive_core_min_density
	else:
		_player_inside = false

	_player_clearing = clear_active
	if _player_inside != was_inside:
		if _player_inside and has_player:
			player_entered.emit(active_player)
		elif not _player_inside:
			player_exited.emit(active_player)

	var target := 1.0 if clear_active else 0.0
	if snap_immediately or reveal_fade_speed <= 0.0:
		_reveal_amount = target
	else:
		_reveal_amount = move_toward(_reveal_amount, target, delta * reveal_fade_speed)

	_step_fog_field(
		delta,
		field_clear_active,
		clear_center_local,
		snap_immediately,
		active_core_radius,
		active_clear_reach,
		active_core_floor,
	)
	_sync_reveal_uniforms()


func _rebuild_field() -> void:
	_field_span = size + Vector2.ONE * (edge_softness * 2.8)
	_field_cols = clampi(
		roundi(_field_span.x / FIELD_CELL_METERS), MIN_FIELD_CELLS, MAX_FIELD_CELLS
	)
	_field_rows = clampi(
		roundi(_field_span.y / FIELD_CELL_METERS), MIN_FIELD_CELLS, MAX_FIELD_CELLS
	)
	_field_step = Vector2(
		_field_span.x / maxf(1.0, float(_field_cols)), _field_span.y / maxf(1.0, float(_field_rows))
	)
	var cell_count := _field_cols * _field_rows
	_field_density.resize(cell_count)
	_field_next.resize(cell_count)
	_field_bytes.resize(cell_count)
	_field_density.fill(1.0)
	_field_next.fill(1.0)
	_field_bytes.fill(255)
	_field_image = Image.create_from_data(
		_field_cols, _field_rows, false, Image.FORMAT_R8, _field_bytes
	)
	_field_texture = ImageTexture.create_from_image(_field_image)
	_thin_cells = Rect2i()
	_dirty_cells = Rect2i()


func _reset_field_dense() -> void:
	if _field_density.is_empty():
		return
	_field_density.fill(1.0)
	_field_next.fill(1.0)
	_thin_cells = Rect2i()
	_upload_all = true
	_upload_field_texture()


func _step_fog_field(
	delta: float,
	clear_active: bool,
	center_local: Vector2,
	snap_immediately: bool,
	core_radius: float = -1.0,
	clear_reach_override: float = -1.0,
	core_floor: float = 0.0,
) -> void:
	if _field_cols <= 0 or _field_rows <= 0:
		return
	var active_radius := reveal_radius_meters if core_radius < 0.0 else core_radius
	var active_reach := _get_clear_reach() if clear_reach_override < 0.0 else clear_reach_override
	if snap_immediately:
		_step_field_substep(
			0.0, clear_active, center_local, true, active_radius, active_reach, core_floor
		)
		_upload_field_texture()
		return

	var remaining := clampf(delta, 0.0, 2.0)
	if remaining <= 0.0:
		return

	var min_step := minf(_field_step.x, _field_step.y)
	var max_substep := clampf(min_step / maxf(fog_regrow_speed * 2.2, 0.5), 0.015, 0.05)
	var substeps := mini(40, ceili(remaining / max_substep))
	var dt := remaining / float(substeps)
	var changed := false
	for _step_idx in range(substeps):
		if _step_field_substep(
			dt, clear_active, center_local, false, active_radius, active_reach, core_floor
		):
			changed = true
	if not _active_bursts.is_empty() and not snap_immediately:
		_step_active_bursts(remaining)
		_upload_field_texture()
	elif changed:
		_upload_field_texture()


func _step_field_substep(
	dt: float,
	clear_active: bool,
	center_local: Vector2,
	snap_immediately: bool,
	core_radius: float,
	clear_reach: float,
	core_floor: float,
) -> bool:
	var body_r := minf(body_clear_radius_meters, core_radius)
	var diag_step := sqrt(_field_step.x * _field_step.x + _field_step.y * _field_step.y)
	var inv_step := Vector2(1.0 / maxf(_field_step.x, 0.05), 1.0 / maxf(_field_step.y, 0.05))
	var inv_diag := 1.0 / maxf(diag_step, 0.05)
	var changed := false
	var max_after := 0.0
	var fixed_reveals: Array[Vector3] = []
	for source: Node3D in _fixed_reveal_sources:
		if is_instance_valid(source):
			var local := to_local(source.global_position)
			fixed_reveals.append(Vector3(local.x, local.z, _fixed_reveal_sources[source]))

	var region := _thin_cells
	if clear_active:
		region = _merge_cells(region, _cells_within(center_local, clear_reach))
	for reveal: Vector3 in fixed_reveals:
		region = _merge_cells(region, _cells_within(Vector2(reveal.x, reveal.y), reveal.z))
	# Everything else is at full density and out of reach: nothing there can change.
	if not region.has_area():
		return false
	var whole_field := region.size == Vector2i(_field_cols, _field_rows)
	var thin_min := Vector2i(_field_cols, _field_rows)
	var thin_max := Vector2i(-1, -1)

	for row in range(region.position.y, region.end.y):
		var cz := ((float(row) + 0.5) / float(_field_rows) - 0.5) * _field_span.y
		var row_offset := row * _field_cols
		for col in range(region.position.x, region.end.x):
			var idx := row_offset + col
			var d := _field_density[idx]
			var cx := ((float(col) + 0.5) / float(_field_cols) - 0.5) * _field_span.x
			var dist := (
				Vector2(cx - center_local.x, cz - center_local.y).length() if clear_active else INF
			)

			var min_nbr := d
			var max_nbr := d
			var grad := 0.0
			if not snap_immediately:
				var stats := _sample_neighbor_stats(col, row, d, inv_step, inv_diag)
				min_nbr = stats.x
				max_nbr = stats.y
				grad = stats.z

			var regrow_weight := 1.0
			if clear_active and dist < clear_reach:
				var span := maxf(clear_reach - core_radius, 0.1)
				regrow_weight = clampf((dist - core_radius) / span, 0.0, 1.0) * 0.65

			if (
				not snap_immediately
				and d < 0.999
				and regrow_weight > 0.001
				and max_nbr > d + 0.001
				and max_nbr > MIN_CREEP_SOURCE_DENSITY
			):
				var source_gate := smoothstep(MIN_CREEP_SOURCE_DENSITY, 0.45, max_nbr)
				d = minf(max_nbr, d + fog_regrow_speed * regrow_weight * source_gate * grad * dt)

			if clear_active and dist < clear_reach:
				var target_d := _compute_radial_target(dist, core_radius, clear_reach, core_floor)
				if d > target_d:
					if snap_immediately:
						d = target_d
					else:
						var t_dist := clampf(dist / maxf(clear_reach, 0.1), 0.0, 1.0)
						var radial_factor := lerpf(1.45, 0.45, pow(t_dist, 0.85))
						var wave_gate := 1.0
						if dist > body_r:
							wave_gate = lerpf(0.32, 1.0, clampf(1.0 - min_nbr, 0.0, 1.0))
						d = maxf(target_d, d - fog_clear_speed * radial_factor * wave_gate * dt)
				elif not snap_immediately and core_floor > 0.0 and d < target_d:
					d = minf(target_d, d + fog_regrow_speed * 0.45 * dt)

			var next_d := clampf(d, 0.0, 1.0)
			for reveal: Vector3 in fixed_reveals:
				var fixed_dist := Vector2(cx - reveal.x, cz - reveal.y).length()
				if fixed_dist < reveal.z:
					next_d = minf(
						next_d, _compute_radial_target(fixed_dist, reveal.z * 0.75, reveal.z)
					)
			_field_next[idx] = next_d
			if absf(next_d - _field_density[idx]) > 0.0005:
				changed = true
			if next_d > max_after:
				max_after = next_d
			if next_d < THIN_DENSITY:
				thin_min = thin_min.min(Vector2i(col, row))
				thin_max = thin_max.max(Vector2i(col, row))

	# Cells outside the region are dense, so only a step over the whole field can find it empty.
	if (
		whole_field
		and not clear_active
		and not snap_immediately
		and max_after < MIN_CREEP_SOURCE_DENSITY
	):
		if _reseed_perimeter_if_empty(dt):
			changed = true
			# The reseeded rim is still thin, so the whole field stays under watch.
			thin_min = Vector2i.ZERO
			thin_max = Vector2i(_field_cols - 1, _field_rows - 1)

	for row in range(region.position.y, region.end.y):
		var row_offset := row * _field_cols
		for col in range(region.position.x, region.end.x):
			_field_density[row_offset + col] = _field_next[row_offset + col]
	_thin_cells = Rect2i(thin_min, thin_max - thin_min + Vector2i.ONE)
	if thin_max.x < 0:
		_thin_cells = Rect2i()
	_dirty_cells = _merge_cells(_dirty_cells, region)
	return changed


## Field cells whose centres may lie within `radius` of `center_local`, clipped to the field.
func _cells_within(center_local: Vector2, radius: float) -> Rect2i:
	var from := Vector2i(
		floori((center_local.x - radius) / _field_step.x + _field_cols * 0.5 - 0.5),
		floori((center_local.y - radius) / _field_step.y + _field_rows * 0.5 - 0.5)
	)
	var to := Vector2i(
		ceili((center_local.x + radius) / _field_step.x + _field_cols * 0.5 - 0.5),
		ceili((center_local.y + radius) / _field_step.y + _field_rows * 0.5 - 0.5)
	)
	from = from.clamp(Vector2i.ZERO, Vector2i(_field_cols, _field_rows))
	to = to.clamp(Vector2i(-1, -1), Vector2i(_field_cols - 1, _field_rows - 1))
	if to.x < from.x or to.y < from.y:
		return Rect2i()
	return Rect2i(from, to - from + Vector2i.ONE)


static func _merge_cells(a: Rect2i, b: Rect2i) -> Rect2i:
	if not a.has_area():
		return b
	if not b.has_area():
		return a
	return a.merge(b)


func _step_active_bursts(dt: float) -> void:
	for b_idx in range(_active_bursts.size() - 1, -1, -1):
		var burst := _active_bursts[b_idx]
		var center: Vector2 = burst["center"]
		var radius: float = burst["radius"]
		var core: float = burst["core"]
		var rem := float(burst["remaining"]) - dt
		burst["remaining"] = rem
		var rate := maxf(fog_clear_speed * 0.95, 0.45) * dt
		var cells := _cells_within(center, radius)
		_thin_cells = _merge_cells(_thin_cells, cells)
		_dirty_cells = _merge_cells(_dirty_cells, cells)
		for row in range(cells.position.y, cells.end.y):
			var cz := ((float(row) + 0.5) / float(_field_rows) - 0.5) * _field_span.y
			var row_off := row * _field_cols
			for col in range(cells.position.x, cells.end.x):
				var cx := ((float(col) + 0.5) / float(_field_cols) - 0.5) * _field_span.x
				var dist := Vector2(cx - center.x, cz - center.y).length()
				if dist < radius:
					var idx := row_off + col
					var target_d := _compute_radial_target(dist, core, radius)
					var next_d := maxf(target_d, _field_density[idx] - rate)
					_field_density[idx] = minf(_field_density[idx], next_d)
		if rem <= 0.0:
			_active_bursts.remove_at(b_idx)


func _sample_neighbor_stats(
	col: int,
	row: int,
	d: float,
	inv_step: Vector2,
	inv_diag: float,
) -> Vector3:
	var idx := row * _field_cols + col
	var has_l := col > 0
	var has_r := col + 1 < _field_cols
	var has_u := row > 0
	var has_d := row + 1 < _field_rows
	var left := _field_density[idx - 1] if has_l else d
	var right := _field_density[idx + 1] if has_r else d
	var up := _field_density[idx - _field_cols] if has_u else d
	var down := _field_density[idx + _field_cols] if has_d else d
	var ul := _field_density[idx - _field_cols - 1] if (has_l and has_u) else d
	var ur := _field_density[idx - _field_cols + 1] if (has_r and has_u) else d
	var dl := _field_density[idx + _field_cols - 1] if (has_l and has_d) else d
	var dr := _field_density[idx + _field_cols + 1] if (has_r and has_d) else d

	var min_nbr := minf(minf(minf(left, right), minf(up, down)), minf(minf(ul, ur), minf(dl, dr)))
	var max_nbr := maxf(maxf(maxf(left, right), maxf(up, down)), maxf(maxf(ul, ur), maxf(dl, dr)))
	var gx := maxf(0.0, maxf(left, right) - d) * inv_step.x
	var gz := maxf(0.0, maxf(up, down) - d) * inv_step.y
	var gd1 := maxf(0.0, maxf(ul, dr) - d) * inv_diag
	var gd2 := maxf(0.0, maxf(ur, dl) - d) * inv_diag
	var grad := maxf(sqrt(gx * gx + gz * gz), sqrt(gd1 * gd1 + gd2 * gd2))
	return Vector3(min_nbr, max_nbr, grad)


func _compute_radial_target(
	dist: float, core_radius: float, outer_radius: float, core_floor: float = 0.0
) -> float:
	if dist <= 0.0:
		return clampf(core_floor, 0.0, 1.0)
	var outer_end := maxf(outer_radius, core_radius + 0.25)
	var rim_density := clampf(core_floor + (1.0 - core_floor) * 0.24, core_floor, 0.82)
	if dist <= core_radius:
		var t_inner := clampf(dist / maxf(core_radius, 0.1), 0.0, 1.0)
		return lerpf(core_floor, rim_density, pow(t_inner, 1.1))
	var t_outer := clampf((dist - core_radius) / maxf(outer_end - core_radius, 0.1), 0.0, 1.0)
	return lerpf(rim_density, 1.0, smoothstep(0.0, 1.0, t_outer))


func _reseed_perimeter_if_empty(dt: float) -> bool:
	var seeded := false
	var step_val := fog_regrow_speed * 0.65 * dt
	if step_val <= 0.0005:
		return false
	for col in range(_field_cols):
		var top_idx := col
		var bot_idx := (_field_rows - 1) * _field_cols + col
		_field_next[top_idx] = clampf(_field_next[top_idx] + step_val, 0.0, 1.0)
		_field_next[bot_idx] = clampf(_field_next[bot_idx] + step_val, 0.0, 1.0)
		seeded = true
	for row in range(1, _field_rows - 1):
		var left_idx := row * _field_cols
		var right_idx := row * _field_cols + (_field_cols - 1)
		_field_next[left_idx] = clampf(_field_next[left_idx] + step_val, 0.0, 1.0)
		_field_next[right_idx] = clampf(_field_next[right_idx] + step_val, 0.0, 1.0)
	return seeded


func _upload_field_texture() -> void:
	if _field_image == null or _field_texture == null:
		return
	var cells := Rect2i(0, 0, _field_cols, _field_rows) if _upload_all else _dirty_cells
	for row in range(cells.position.y, cells.end.y):
		var row_offset := row * _field_cols
		for col in range(cells.position.x, cells.end.x):
			var idx := row_offset + col
			_field_bytes[idx] = clampi(roundi(_field_density[idx] * 255.0), 0, 255)
	_dirty_cells = Rect2i()
	_upload_all = false
	_field_image.set_data(_field_cols, _field_rows, false, Image.FORMAT_R8, _field_bytes)
	_field_texture.update(_field_image)


func _sample_field_at_local(local_x: float, local_z: float) -> float:
	if _field_cols <= 0 or _field_rows <= 0 or _field_density.is_empty():
		return 1.0
	var fx := (local_x / maxf(_field_span.x, 1.0) + 0.5) * float(_field_cols) - 0.5
	var fz := (local_z / maxf(_field_span.y, 1.0) + 0.5) * float(_field_rows) - 0.5
	fx = clampf(fx, 0.0, float(_field_cols - 1))
	fz = clampf(fz, 0.0, float(_field_rows - 1))
	var x0 := floori(fx)
	var z0 := floori(fz)
	var x1 := mini(x0 + 1, _field_cols - 1)
	var z1 := mini(z0 + 1, _field_rows - 1)
	var tx := fx - float(x0)
	var tz := fz - float(z0)
	var v00 := _field_density[z0 * _field_cols + x0]
	var v10 := _field_density[z0 * _field_cols + x1]
	var v01 := _field_density[z1 * _field_cols + x0]
	var v11 := _field_density[z1 * _field_cols + x1]
	return lerpf(lerpf(v00, v10, tx), lerpf(v01, v11, tx), tz)


func _get_clear_reach() -> float:
	return reveal_radius_meters + reveal_softness_meters * REVEAL_REACH_SOFTNESS_SCALE


func _compute_sightline_step_local_xz() -> Vector2:
	if not is_inside_tree():
		return Vector2(0.0, 1.0)
	var viewport := get_viewport()
	var cam := viewport.get_camera_3d() if viewport != null else null
	if not is_instance_valid(cam):
		return Vector2(0.0, 1.0)
	var dir_to_camera_world := cam.global_basis.z
	var dir_local := global_transform.basis.inverse() * dir_to_camera_world
	if dir_local.y <= 0.05:
		return Vector2(0.0, 1.0)
	return Vector2(dir_local.x / dir_local.y, dir_local.z / dir_local.y)


func _resolve_player() -> Player:
	if is_instance_valid(player):
		return player
	var manager := get_node_or_null("/root/GameManager")
	if manager != null:
		var managed := manager.get("player") as Player
		if is_instance_valid(managed):
			return managed
	if is_inside_tree():
		return get_tree().get_first_node_in_group("player") as Player
	return null


func _sync_style_uniforms() -> void:
	for mat in _canopy_materials + _puff_materials:
		mat.set_shader_parameter("fog_color", fog_color)
		mat.set_shader_parameter("fog_shadow_color", fog_shadow_color)
		mat.set_shader_parameter("density", density)
		mat.set_shader_parameter("churn_speed", churn_speed)
		mat.set_shader_parameter("cleared_residual_opacity", cleared_residual_opacity)
	for mat in _canopy_materials:
		mat.set_shader_parameter("canopy_slice_count", float(canopy_slice_count))
	for mat in _puff_materials:
		mat.set_shader_parameter("puff_sway_amplitude", puff_sway_amplitude)
	if _mote_material != null:
		var mote_col := Color(fog_color.r, fog_color.g, fog_color.b, 0.85)
		_mote_material.set_shader_parameter("mote_color", mote_col)


func _sync_time_uniforms() -> void:
	for mat in _canopy_materials + _puff_materials:
		mat.set_shader_parameter("fog_time", _fog_time)


func _sync_reveal_uniforms() -> void:
	var inv_xform := global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	var step_xz := _compute_sightline_step_local_xz()
	for mat in _canopy_materials + _puff_materials:
		mat.set_shader_parameter("fog_field_texture", _field_texture)
		mat.set_shader_parameter("field_span", _field_span)
		mat.set_shader_parameter("player_eye_height", player_eye_height_meters)
		mat.set_shader_parameter("sightline_step_local_xz", step_xz)
		mat.set_shader_parameter("reveal_softness", reveal_softness_meters)
	for mat in _puff_materials:
		mat.set_shader_parameter("zone_inv_transform", inv_xform)
	if _mote_material != null:
		_mote_material.set_shader_parameter("fog_field_texture", _field_texture)
		_mote_material.set_shader_parameter("zone_inv_transform", inv_xform)
		_mote_material.set_shader_parameter("field_span", _field_span)
		_mote_material.set_shader_parameter("use_fog_field", 1.0)
		_mote_material.set_shader_parameter("player_eye_height", player_eye_height_meters)
		_mote_material.set_shader_parameter("sightline_step_local_xz", step_xz)


func _rebuild_debug() -> void:
	if not is_instance_valid(_debug_mesh):
		return
	_debug_mesh.visible = show_debug_bounds and (Engine.is_editor_hint() or debug_in_game)
	if not _debug_mesh.visible:
		return
	var show_ring := _reveal_amount > 0.05 and (debug_in_game or preview_reveal_at_center)
	var center := to_local(_reveal_origin) if is_inside_tree() else Vector3.ZERO
	_debug_mesh.mesh = DEBUG_MESH.build(
		size,
		fog_height,
		bounds_debug_color,
		reveal_debug_color,
		show_ring,
		center,
		reveal_radius_meters
	)
