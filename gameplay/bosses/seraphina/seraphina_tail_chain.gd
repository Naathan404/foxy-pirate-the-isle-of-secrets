class_name SeraphinaTailChain
extends Node3D
## Renders and animates Seraphina's 10-segment S-curve snake body & tail chain on XZ.

const VEIN_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_veins.gdshader")
const ATLAS_PATH := "res://assets/sprites/bosses/seraphina_v2/tail_segments_atlas.png"

const SEGMENT_COUNT := 10
const SEGMENT_SPACING_METERS := 1.05
const SLITHER_WAVE_AMPLITUDE_METERS := 0.52
const SLITHER_WAVE_FREQUENCY := 5.2
const RIPPLE_STRIDE_METERS := 1.15
const PATH_HISTORY_LIMIT := 220
const SEGMENT_BASE_HEIGHT_METERS := 0.56
const SEGMENT_PIXEL_SIZE := 0.0138
const SEGMENT_TILT_X_RAD := -0.68
const SEGMENT_SCALE_MIN := 0.42
const SEGMENT_SCALE_MAX := 1.08
const SUBMERGE_TAIL_STAGGER := 0.55
const SHADOW_RADIUS_METERS := 1.35
const SHADOW_GROUND_Y := 0.038

var _segments: Array[Sprite3D] = []
var _shadows: Array[MeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _segment_positions := PackedVector3Array()
var _path_history: Array[Vector3] = []
var _clock_seconds: float = 0.0
var _ripple_distance_head: float = 0.0
var _ripple_distance_tail: float = 0.0
var _last_head_pos: Vector3 = Vector3.ZERO
var _last_tail_pos: Vector3 = Vector3.ZERO
var _has_ripple_anchor: bool = false
var _atlas_texture: Texture2D
var _cached_water_regions: Array[ShallowWaterRegion] = []


func _ready() -> void:
	_atlas_texture = _load_texture_safe(ATLAS_PATH)
	_build_segments()
	_cache_water_regions()


func reset_at(head_world_pos: Vector3, facing_dir: Vector3) -> void:
	var dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if dir.is_zero_approx():
		dir = Vector3.BACK
	dir = dir.normalized()
	_path_history.clear()
	_segment_positions.resize(SEGMENT_COUNT)
	var total_points := SEGMENT_COUNT * 4
	for idx in range(total_points):
		var dist := float(idx) * (SEGMENT_SPACING_METERS * 0.25)
		_path_history.append(head_world_pos - dir * dist)
	for seg_idx in range(SEGMENT_COUNT):
		var pos := head_world_pos - dir * (float(seg_idx + 1) * SEGMENT_SPACING_METERS)
		_segment_positions[seg_idx] = pos
		_place_segment(seg_idx, pos, dir, 0.0)
	_last_head_pos = head_world_pos
	_last_tail_pos = _segment_positions[SEGMENT_COUNT / 2]
	_has_ripple_anchor = true


func update_slither(
	head_world_pos: Vector3,
	velocity: Vector3,
	submerge_ratio: float,
	delta: float,
) -> void:
	_clock_seconds += maxf(0.0, delta)
	if _path_history.is_empty():
		reset_at(head_world_pos, velocity if not velocity.is_zero_approx() else Vector3.BACK)
		return
	if _path_history[0].distance_to(head_world_pos) >= 0.06:
		_path_history.insert(0, head_world_pos)
		if _path_history.size() > PATH_HISTORY_LIMIT:
			_path_history.resize(PATH_HISTORY_LIMIT)

	_segment_positions.resize(SEGMENT_COUNT)
	var cursor_index := 0
	var accumulated_dist := 0.0
	var prev_pt := head_world_pos
	for seg_idx in range(SEGMENT_COUNT):
		var target_dist := float(seg_idx + 1) * SEGMENT_SPACING_METERS
		var sampled := _sample_history_at_distance(
			target_dist, cursor_index, accumulated_dist, prev_pt
		)
		var base_pos: Vector3 = sampled["pos"]
		var tangent: Vector3 = sampled["tangent"]
		cursor_index = int(sampled["index"])
		accumulated_dist = float(sampled["dist"])
		prev_pt = sampled["prev_pt"]

		var side := Vector3(-tangent.z, 0.0, tangent.x)
		var wave_phase := _clock_seconds * SLITHER_WAVE_FREQUENCY - float(seg_idx) * 0.68
		var wave_scale := clampf(float(seg_idx + 1) / 3.0, 0.25, 1.0)
		var final_pos := (
			base_pos + side * (sin(wave_phase) * SLITHER_WAVE_AMPLITUDE_METERS * wave_scale)
		)
		_segment_positions[seg_idx] = final_pos

		var seg_submerge := clampf(
			(
				submerge_ratio * (1.0 + float(seg_idx) * 0.08)
				- float(seg_idx) * 0.03 * SUBMERGE_TAIL_STAGGER
			),
			0.0,
			1.0,
		)
		_place_segment(seg_idx, final_pos, tangent, seg_submerge)

	_emit_water_ripples(head_world_pos, _segment_positions[SEGMENT_COUNT / 2])


func update_whip_sweep(
	center_pos: Vector3,
	sweep_angle_rad: float,
	reach_meters: float,
) -> void:
	_segment_positions.resize(SEGMENT_COUNT)
	var base_dir := Vector3(sin(sweep_angle_rad), 0.0, cos(sweep_angle_rad))
	for seg_idx in range(SEGMENT_COUNT):
		var frac := float(seg_idx + 1) / float(SEGMENT_COUNT)
		var lag_angle := sweep_angle_rad - frac * 0.48
		var dir := Vector3(sin(lag_angle), 0.0, cos(lag_angle))
		var pos := center_pos + dir * (frac * reach_meters)
		_segment_positions[seg_idx] = pos
		_place_segment(seg_idx, pos, dir, 0.0)
	_emit_water_ripples(center_pos, _segment_positions[SEGMENT_COUNT - 1])
	if not base_dir.is_zero_approx():
		_last_head_pos = center_pos


func set_phase_visual(phase_index: int) -> void:
	var glow := 0.38
	var vein_col := Color(0.22, 0.85, 0.34, 1.0)
	var rim_col := Color(0.16, 0.82, 0.32, 1.0)
	var rim_str := 0.45
	var corrupt := Color(0.86, 0.92, 0.86, 1.0)
	var contrast := 1.18
	if phase_index == 1:
		glow = 1.45
		vein_col = Color(0.25, 1.0, 0.42, 1.0)
		rim_col = Color(0.28, 1.0, 0.44, 1.0)
		rim_str = 0.85
		corrupt = Color(0.82, 0.95, 0.82, 1.0)
		contrast = 1.24
	elif phase_index >= 2:
		glow = 2.15
		vein_col = Color(1.0, 0.14, 0.14, 1.0)
		rim_col = Color(1.0, 0.16, 0.12, 1.0)
		rim_str = 1.35
		corrupt = Color(0.68, 0.58, 0.62, 1.0)
		contrast = 1.32
	for mat: ShaderMaterial in _materials:
		mat.set_shader_parameter(&"phase_glow_strength", glow)
		mat.set_shader_parameter(&"vein_color", vein_col)
		mat.set_shader_parameter(&"rim_color", rim_col)
		mat.set_shader_parameter(&"rim_strength", rim_str)
		mat.set_shader_parameter(&"corrupt_tint", corrupt)
		mat.set_shader_parameter(&"shadow_contrast", contrast)


func set_hit_flash(amount: float) -> void:
	var clamped := clampf(amount, 0.0, 1.0)
	for mat: ShaderMaterial in _materials:
		mat.set_shader_parameter(&"hit_flash", clamped)


func get_segment_world_positions() -> PackedVector3Array:
	return _segment_positions.duplicate()


func _build_segments() -> void:
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = SHADOW_RADIUS_METERS
	shadow_mesh.bottom_radius = SHADOW_RADIUS_METERS
	shadow_mesh.height = 0.02
	shadow_mesh.radial_segments = 18
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.albedo_color = Color(0.01, 0.025, 0.02, 0.62)

	for seg_idx in range(SEGMENT_COUNT):
		var sprite := Sprite3D.new()
		sprite.name = "TailSeg%02d" % seg_idx
		sprite.texture = _atlas_texture
		sprite.hframes = 4
		sprite.vframes = 1
		sprite.frame = _frame_for_segment(seg_idx)
		sprite.pixel_size = SEGMENT_PIXEL_SIZE
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.rotation.x = SEGMENT_TILT_X_RAD
		var t := float(seg_idx) / float(maxi(1, SEGMENT_COUNT - 1))
		var seg_scale := lerpf(SEGMENT_SCALE_MAX, SEGMENT_SCALE_MIN, t)
		sprite.scale = Vector3.ONE * seg_scale

		var mat := ShaderMaterial.new()
		mat.shader = VEIN_SHADER
		mat.set_shader_parameter(&"albedo_texture", _atlas_texture)
		mat.set_shader_parameter(&"use_billboard", true)
		sprite.material_override = mat

		add_child(sprite)
		_segments.append(sprite)
		_materials.append(mat)

		var shadow: MeshInstance3D = null
		if seg_idx % 2 == 0:
			shadow = MeshInstance3D.new()
			shadow.mesh = shadow_mesh
			shadow.material_override = shadow_mat
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shadow.scale = Vector3(seg_scale, 1.0, seg_scale * 0.72)
			add_child(shadow)
		_shadows.append(shadow)


func _frame_for_segment(seg_idx: int) -> int:
	if seg_idx <= 1:
		return 0
	if seg_idx <= 5:
		return 1
	if seg_idx <= 8:
		return 2
	return 3


func _place_segment(
	seg_idx: int,
	world_pos: Vector3,
	tangent: Vector3,
	submerge_ratio: float,
) -> void:
	var sprite := _segments[seg_idx]
	var t := float(seg_idx) / float(maxi(1, SEGMENT_COUNT - 1))
	var seg_scale := lerpf(SEGMENT_SCALE_MAX, SEGMENT_SCALE_MIN, t)
	var lift := SEGMENT_BASE_HEIGHT_METERS * seg_scale
	sprite.global_position = Vector3(world_pos.x, world_pos.y + lift, world_pos.z)
	sprite.flip_h = tangent.x < -0.05
	_materials[seg_idx].set_shader_parameter(&"submerge_ratio", clampf(submerge_ratio, 0.0, 1.0))
	sprite.visible = submerge_ratio < 0.98
	var shadow := _shadows[seg_idx]
	if is_instance_valid(shadow):
		shadow.global_position = Vector3(world_pos.x, world_pos.y + SHADOW_GROUND_Y, world_pos.z)
		shadow.visible = submerge_ratio <= 0.75


func _sample_history_at_distance(
	target_dist: float,
	start_index: int,
	start_dist: float,
	start_prev: Vector3,
) -> Dictionary:
	var idx := start_index
	var dist := start_dist
	var prev_pt := start_prev
	while idx < _path_history.size():
		var next_pt := _path_history[idx]
		var step_len := prev_pt.distance_to(next_pt)
		if dist + step_len >= target_dist and step_len > 0.001:
			var frac := (target_dist - dist) / step_len
			var pos := prev_pt.lerp(next_pt, frac)
			var tangent := prev_pt - next_pt
			tangent.y = 0.0
			if tangent.is_zero_approx():
				tangent = Vector3.BACK
			return {
				"pos": pos,
				"tangent": tangent.normalized(),
				"index": idx,
				"dist": dist,
				"prev_pt": prev_pt,
			}
		dist += step_len
		prev_pt = next_pt
		idx += 1

	var tail_pt := _path_history[_path_history.size() - 1]
	return {
		"pos": tail_pt,
		"tangent": Vector3.BACK,
		"index": _path_history.size(),
		"dist": dist,
		"prev_pt": tail_pt,
	}


func _emit_water_ripples(head_pos: Vector3, mid_tail_pos: Vector3) -> void:
	if not is_inside_tree():
		return
	if not _has_ripple_anchor:
		_last_head_pos = head_pos
		_last_tail_pos = mid_tail_pos
		_has_ripple_anchor = true
		return
	_ripple_distance_head += head_pos.distance_to(_last_head_pos)
	_ripple_distance_tail += mid_tail_pos.distance_to(_last_tail_pos)
	_last_head_pos = head_pos
	_last_tail_pos = mid_tail_pos
	if _cached_water_regions.is_empty():
		_cache_water_regions()

	if _ripple_distance_head >= RIPPLE_STRIDE_METERS:
		_ripple_distance_head = fmod(_ripple_distance_head, RIPPLE_STRIDE_METERS)
		_spawn_ripple_in_regions(head_pos, true)
	if _ripple_distance_tail >= RIPPLE_STRIDE_METERS:
		_ripple_distance_tail = fmod(_ripple_distance_tail, RIPPLE_STRIDE_METERS)
		_spawn_ripple_in_regions(mid_tail_pos, false)


func _spawn_ripple_in_regions(world_pos: Vector3, is_elite: bool) -> void:
	for region: ShallowWaterRegion in _cached_water_regions:
		if is_instance_valid(region) and region.emit_enemy_ripple_at(world_pos, is_elite):
			return


func _cache_water_regions() -> void:
	_cached_water_regions.clear()
	var root_node := get_tree().current_scene if is_inside_tree() else null
	if root_node == null and is_inside_tree():
		root_node = get_tree().root
	if root_node == null:
		return
	for node: Node in root_node.find_children("*", "ShallowWaterRegion", true, false):
		var region := node as ShallowWaterRegion
		if region != null:
			_cached_water_regions.append(region)


func _load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path) and FileAccess.file_exists(res_path + ".import"):
		var loaded := ResourceLoader.load(res_path) as Texture2D
		if loaded != null:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	var fallback := Image.create(256, 64, false, Image.FORMAT_RGBA8)
	fallback.fill(Color(0.16, 0.42, 0.24, 1.0))
	return ImageTexture.create_from_image(fallback)
