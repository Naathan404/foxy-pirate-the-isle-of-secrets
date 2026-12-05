@tool
class_name AmbientFogCloud
extends Node3D
## Type 1 atmospheric fog: combines a heavy blinding screen haze veil with large,
## high-altitude clouds that drift calmly well above Foxy and tall map objects.

const CLOUD_SHADER := preload("res://world/gimmick/fog/ambient_fog_cloud.gdshader")
const HAZE_SHADER := preload("res://world/gimmick/fog/ambient_fog_haze.gdshader")
const NOISE_TEXTURE := preload("res://world/gimmick/fog/fog_noise.tres")
const MOTE_TEXTURE := preload("res://assets/sprites/effects/fog/fog_mote.png")
const MOTE_SHADER := preload("res://world/gimmick/fog/dense_fog_mote.gdshader")
const CULL_MARGIN_METERS := 2.0
const MOTE_VERTICAL_OFFSET_METERS := -0.15
const MOTE_BOX_HALF_HEIGHT_METERS := 0.25

@export var enabled: bool = true:
	set(value):
		enabled = value
		visible = value
		_sync_veil_visibility()

@export_group("Thickness & Density")
## Master thickness multiplier for both the high clouds and the screen haze veil.
@export_range(0.0, 2.5, 0.05) var fog_density: float = 1.0:
	set(value):
		fog_density = clampf(value, 0.0, 2.5)
		_sync_style_uniforms()
		_sync_particle_opacity()
@export_range(0.05, 0.95, 0.01) var base_cloud_opacity: float = 0.68:
	set(value):
		base_cloud_opacity = clampf(value, 0.05, 0.95)
		_sync_style_uniforms()

@export_group("Screen Haze Layer")
## Adds the full-screen blinding mist veil underneath vignettes/HUD to obscure the room.
@export var enable_screen_veil: bool = true:
	set(value):
		enable_screen_veil = value
		_sync_veil_visibility()
## CanvasLayer order (-1 keeps fog above the 3D scene while staying behind vignettes and HUD).
@export_range(-10, 5, 1) var screen_veil_layer: int = -1:
	set(value):
		screen_veil_layer = value
		if is_instance_valid(_screen_layer):
			_screen_layer.layer = value
@export_range(0.0, 1.0, 0.01) var screen_base_opacity: float = 0.46:
	set(value):
		screen_base_opacity = clampf(value, 0.0, 1.0)
		_sync_style_uniforms()
@export_range(0.0, 1.2, 0.01) var screen_edge_opacity: float = 0.88:
	set(value):
		screen_edge_opacity = clampf(value, 0.0, 1.2)
		_sync_style_uniforms()
@export_range(0.0, 1.0, 0.01) var screen_cloud_opacity: float = 0.48:
	set(value):
		screen_cloud_opacity = clampf(value, 0.0, 1.0)
		_sync_style_uniforms()
@export_range(0.0, 1.0, 0.02) var screen_center_clarity: float = 0.22:
	set(value):
		screen_center_clarity = clampf(value, 0.0, 1.0)
		_sync_style_uniforms()
## Normalized screen center window thinned slightly around Foxy while keeping hazy clouds.
@export_range(0.05, 0.55, 0.02) var screen_center_window_radius: float = 0.11:
	set(value):
		screen_center_window_radius = clampf(value, 0.05, 0.55)
		_sync_style_uniforms()
## Only trigger full blinding haze when Foxy enters a DenseFogZone; keeps outside clear.
@export var blind_only_inside_fog_zone: bool = true:
	set(value):
		blind_only_inside_fog_zone = value
		if is_inside_tree() and not Engine.is_editor_hint():
			_update_veil_vision_multiplier(0.0, true)
## Gentle screen mist multiplier kept while standing outside DenseFogZone areas.
@export_range(0.0, 1.0, 0.02) var outside_screen_veil_scale: float = 0.22:
	set(value):
		outside_screen_veil_scale = clampf(value, 0.0, 1.0)
		if is_inside_tree() and not Engine.is_editor_hint():
			_update_veil_vision_multiplier(0.0, true)
## Screen veil opacity multiplier while Mist-Sight is active (set 1.0 to ignore buff).
@export_range(0.0, 1.0, 0.05) var mist_vision_veil_scale: float = 0.18:
	set(value):
		mist_vision_veil_scale = clampf(value, 0.0, 1.0)
		_sync_style_uniforms()
## High-altitude cloud opacity multiplier while LuminousBloom Mist-Sight is active.
@export_range(0.05, 1.0, 0.05) var mist_vision_cloud_scale: float = 0.22:
	set(value):
		mist_vision_cloud_scale = clampf(value, 0.05, 1.0)
		_sync_style_uniforms()
## Calm inward rate when entering dense fog (limits periphery slowly without jarring snap).
@export_range(0.05, 4.0, 0.05) var blind_creep_in_speed: float = 0.45
## Gradual fade-out rate when exiting fog (matches blinding pace, just slightly shorter).
@export_range(0.1, 8.0, 0.05) var blind_clear_out_speed: float = 0.56
## Smooth fade speed when Mist-Sight softens or restores fog layers.
@export_range(0.2, 10.0, 0.05) var mist_vision_transition_speed: float = 0.62
## Optional direct reference to Player; auto-detects GameManager or group "player" when unset.
@export var player: Player
@export_range(0.0, 1.0, 0.02) var camera_parallax_strength: float = 0.18
## Keep disabled by default so the 3D Editor stays clear; always active during gameplay.
@export var preview_screen_veil_in_editor: bool = false:
	set(value):
		preview_screen_veil_in_editor = value
		_sync_veil_visibility()

@export_group("Cloud Layout & Flight")
## Number of separate high clouds drifting across the roam area (use 1 for a single cloud).
@export_range(1, 12, 1) var cloud_count: int = 4:
	set(value):
		cloud_count = clampi(value, 1, 12)
		_request_rebuild()
## Base footprint (width X, depth Z in meters) of each cloud.
@export var cloud_size := Vector2(10.5, 7.2):
	set(value):
		cloud_size = Vector2(maxf(value.x, 1.5), maxf(value.y, 1.5))
		_sync_cloud_sizes()
## Uniform multiplier to scale all high clouds larger or smaller.
@export_range(0.25, 4.0, 0.05) var cloud_scale: float = 1.0:
	set(value):
		cloud_scale = clampf(value, 0.25, 4.0)
		_sync_cloud_sizes()
## World area (width X, depth Z in meters) over which the clouds drift; (0, 0) hovers in place.
@export var roam_area_size := Vector2(18.0, 10.0):
	set(value):
		roam_area_size = Vector2(maxf(value.x, 0.0), maxf(value.y, 0.0))
		_request_rebuild()
## Altitude above ground (>= 10 m clears Foxy ~1.5 m and unscaled trees ~9.75 m cleanly).
@export_range(0.5, 24.0, 0.1, "suffix:m") var hover_height_meters: float = 10.5:
	set(value):
		hover_height_meters = maxf(value, 0.5)
		_request_rebuild()
## Gentle horizontal drift speed in world meters per second.
@export var drift_velocity_mps := Vector2(0.38, 0.08)
@export_range(0.0, 2.0, 0.05, "suffix:m") var bob_amplitude_meters: float = 0.18
@export_range(0.02, 2.0, 0.02) var bob_speed_hz: float = 0.08
## Margin at the roam area border where drifting clouds fade smoothly out and wrap back in.
@export_range(0.5, 8.0, 0.25, "suffix:m") var roam_edge_fade_meters: float = 3.5

@export_group("Appearance & Particles")
@export var fog_color: Color = Color(0.90, 0.95, 0.93, 1.0):
	set(value):
		fog_color = value
		_sync_style_uniforms()
@export var fog_shadow_color: Color = Color(0.52, 0.62, 0.63, 1.0):
	set(value):
		fog_shadow_color = value
		_sync_style_uniforms()
@export_range(0.0, 1.0, 0.02) var morph_speed: float = 0.08:
	set(value):
		morph_speed = maxf(value, 0.0)
		_sync_style_uniforms()
@export_range(-128, 120, 1) var cloud_render_priority: int = 11:
	set(value):
		cloud_render_priority = clampi(value, -128, 120)
		_request_rebuild()
@export_range(0, 60, 1) var particles_per_cloud: int = 20:
	set(value):
		particles_per_cloud = clampi(value, 0, 60)
		_request_rebuild()
@export var particle_color: Color = Color(0.90, 0.95, 0.93, 0.28):
	set(value):
		particle_color = value
		_sync_particle_opacity()
@export var random_seed: int = 2048:
	set(value):
		random_seed = value
		_request_rebuild()
@export var preview_in_editor: bool = true:
	set(value):
		preview_in_editor = value
		_request_rebuild()
@export var animate_editor_preview: bool = true

var _elapsed_seconds: float = 0.0
var _veil_vision_multiplier: float = 1.0
var _blind_progress: float = 0.0
var _cloud_vision_multiplier: float = 1.0
var _cloud_root: Node3D
var _screen_layer: CanvasLayer
var _haze_rect: ColorRect
var _haze_material: ShaderMaterial
var _clouds: Array[Dictionary] = []
var _rebuild_pending: bool = false


func _ready() -> void:
	visible = enabled
	_ensure_internal_nodes()
	if not Engine.is_editor_hint():
		_update_veil_vision_multiplier(0.0, true)
	_rebuild()
	_sync_veil_visibility()


func _process(delta: float) -> void:
	if not enabled:
		return
	if Engine.is_editor_hint() and (not preview_in_editor or not animate_editor_preview):
		return
	var step := maxf(delta, 0.0)
	_elapsed_seconds += step
	if not Engine.is_editor_hint():
		_update_veil_vision_multiplier(step, false)
	_update_clouds()


func set_enabled(active: bool) -> void:
	enabled = active


func set_fog_density(next_density: float) -> void:
	fog_density = next_density


func get_fog_density() -> float:
	return fog_density


func set_cloud_size(next_size: Vector2) -> void:
	cloud_size = next_size


func get_cloud_size() -> Vector2:
	return cloud_size


func set_cloud_scale(next_scale: float) -> void:
	cloud_scale = next_scale


func get_cloud_scale() -> float:
	return cloud_scale


func set_screen_veil_enabled(active: bool) -> void:
	enable_screen_veil = active


func get_screen_veil_layer() -> CanvasLayer:
	return _screen_layer


func get_cloud_count() -> int:
	return _clouds.size()


func set_player(target_player: Player) -> void:
	player = target_player


func get_veil_vision_multiplier() -> float:
	return _veil_vision_multiplier


func get_blind_progress() -> float:
	return _blind_progress


func get_cloud_vision_multiplier() -> float:
	return _cloud_vision_multiplier


func get_elapsed_seconds() -> float:
	return _elapsed_seconds


func get_cloud_local_position(index: int) -> Vector3:
	if index < 0 or index >= _clouds.size():
		return Vector3.ZERO
	var node := _clouds[index]["node"] as Node3D
	return node.position if is_instance_valid(node) else Vector3.ZERO


func get_cloud_min_altitude() -> float:
	if _clouds.is_empty():
		return hover_height_meters
	var lowest := INF
	for entry: Dictionary in _clouds:
		var node := entry["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var mote_floor := (
			node.position.y + MOTE_VERTICAL_OFFSET_METERS - MOTE_BOX_HALF_HEIGHT_METERS
		)
		lowest = minf(lowest, minf(node.position.y, mote_floor))
	return lowest if lowest < INF else hover_height_meters


func _ensure_internal_nodes() -> void:
	if not is_instance_valid(_cloud_root):
		_cloud_root = get_node_or_null("WorldClouds") as Node3D
		if not is_instance_valid(_cloud_root):
			_cloud_root = Node3D.new()
			_cloud_root.name = "WorldClouds"
			add_child(_cloud_root, false, Node.INTERNAL_MODE_BACK)

	if not is_instance_valid(_screen_layer):
		_screen_layer = get_node_or_null("ScreenFogVeil") as CanvasLayer
		if not is_instance_valid(_screen_layer):
			_screen_layer = CanvasLayer.new()
			_screen_layer.name = "ScreenFogVeil"
			add_child(_screen_layer, false, Node.INTERNAL_MODE_BACK)
		_screen_layer.layer = screen_veil_layer

	if not is_instance_valid(_haze_rect):
		_haze_rect = _screen_layer.get_node_or_null("HazeVeil") as ColorRect
		if not is_instance_valid(_haze_rect):
			_haze_rect = ColorRect.new()
			_haze_rect.name = "HazeVeil"
			_screen_layer.add_child(_haze_rect)
		_haze_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_haze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_haze_material = _haze_rect.material as ShaderMaterial
	if _haze_material == null:
		_haze_material = ShaderMaterial.new()
		_haze_material.shader = HAZE_SHADER
		_haze_rect.material = _haze_material
	_haze_material.set_shader_parameter("noise_texture", NOISE_TEXTURE)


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
	if not is_instance_valid(_cloud_root):
		return
	for child in _cloud_root.get_children():
		_cloud_root.remove_child(child)
		child.queue_free()
	_clouds.clear()

	var show_visuals := not Engine.is_editor_hint() or preview_in_editor
	_cloud_root.visible = show_visuals
	_sync_veil_visibility()
	if not show_visuals:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed

	for index in range(cloud_count):
		var anchor := Node3D.new()
		anchor.name = "Cloud_%02d" % index

		var size_scale := rng.randf_range(0.86, 1.18)
		var aspect_scale := Vector2(size_scale, rng.randf_range(0.86, 1.14))
		var local_size := cloud_size * cloud_scale * aspect_scale
		var seed_offset := rng.randf_range(0.0, 25.0)
		var height_offset := rng.randf_range(-0.15, 0.45)

		var mat := ShaderMaterial.new()
		mat.shader = CLOUD_SHADER
		mat.render_priority = cloud_render_priority + (index % 2)
		mat.set_shader_parameter("noise_texture", NOISE_TEXTURE)
		mat.set_shader_parameter("seed_offset", seed_offset)

		var plane := PlaneMesh.new()
		plane.size = local_size
		plane.subdivide_width = 8
		plane.subdivide_depth = 6
		plane.material = mat

		var mesh_node := MeshInstance3D.new()
		mesh_node.name = "CloudMesh"
		mesh_node.mesh = plane
		mesh_node.extra_cull_margin = CULL_MARGIN_METERS
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anchor.add_child(mesh_node)

		var particles: GPUParticles3D = null
		var mote_mat: ShaderMaterial = null
		var process_mat: ParticleProcessMaterial = null
		if particles_per_cloud > 0:
			var built := _build_cloud_particles(local_size)
			particles = built["particles"] as GPUParticles3D
			mote_mat = built["material"] as ShaderMaterial
			process_mat = built["process_material"] as ParticleProcessMaterial
			anchor.add_child(particles)

		_cloud_root.add_child(anchor)
		(
			_clouds
			. append(
				{
					"node": anchor,
					"mesh": plane,
					"mesh_node": mesh_node,
					"material": mat,
					"mote_material": mote_mat,
					"particles": particles,
					"process_material": process_mat,
					"start_uv": Vector2(rng.randf(), rng.randf()),
					"phase": rng.randf_range(0.0, TAU),
					"speed_scale": rng.randf_range(0.82, 1.18),
					"height_offset": height_offset,
					"aspect_scale": aspect_scale,
					"local_size": local_size,
				}
			)
		)

	_sync_style_uniforms()
	_sync_particle_opacity()
	_update_clouds()


func _build_cloud_particles(local_size: Vector2) -> Dictionary:
	var particles := GPUParticles3D.new()
	particles.name = "CloudMotes"
	particles.amount = particles_per_cloud
	particles.lifetime = 4.5
	particles.preprocess = 3.0
	particles.local_coords = true
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, MOTE_VERTICAL_OFFSET_METERS, 0.0)
	particles.visibility_aabb = AABB(
		Vector3(-local_size.x * 0.5 - 1.5, -1.5, -local_size.y * 0.5 - 1.5),
		Vector3(local_size.x + 3.0, 2.8, local_size.y + 3.0)
	)

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(
		local_size.x * 0.35, MOTE_BOX_HALF_HEIGHT_METERS, local_size.y * 0.35
	)
	process.direction = Vector3(drift_velocity_mps.x, 0.0, drift_velocity_mps.y)
	process.spread = 35.0
	process.initial_velocity_min = 0.05
	process.initial_velocity_max = 0.18
	process.gravity = Vector3.ZERO
	process.scale_min = 0.65
	process.scale_max = 1.2

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	grad.colors = PackedColorArray(
		[
			Color(1.0, 1.0, 1.0, 0.0),
			Color(1.0, 1.0, 1.0, 0.50),
			Color(1.0, 1.0, 1.0, 0.40),
			Color(1.0, 1.0, 1.0, 0.0),
		]
	)
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	process.color_ramp = ramp
	particles.process_material = process

	var mote_mat := ShaderMaterial.new()
	mote_mat.shader = MOTE_SHADER
	mote_mat.render_priority = cloud_render_priority + 2
	mote_mat.set_shader_parameter("mote_texture", MOTE_TEXTURE)
	mote_mat.set_shader_parameter("use_fog_field", 0.0)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.36, 0.36)
	quad.material = mote_mat
	particles.draw_pass_1 = quad
	particles.emitting = true
	return {"particles": particles, "material": mote_mat, "process_material": process}


func _sync_cloud_sizes() -> void:
	for entry: Dictionary in _clouds:
		var aspect_scale: Vector2 = entry["aspect_scale"]
		var next_size := cloud_size * cloud_scale * aspect_scale
		entry["local_size"] = next_size
		var plane := entry["mesh"] as PlaneMesh
		if plane != null:
			plane.size = next_size
		var mesh_node := entry["mesh_node"] as MeshInstance3D
		if is_instance_valid(mesh_node):
			mesh_node.extra_cull_margin = CULL_MARGIN_METERS
		var particles := entry["particles"] as GPUParticles3D
		if is_instance_valid(particles):
			particles.visibility_aabb = AABB(
				Vector3(-next_size.x * 0.5 - 1.5, -1.5, -next_size.y * 0.5 - 1.5),
				Vector3(next_size.x + 3.0, 2.8, next_size.y + 3.0)
			)
		var process_mat := entry["process_material"] as ParticleProcessMaterial
		if process_mat != null:
			process_mat.emission_box_extents = Vector3(
				next_size.x * 0.35, MOTE_BOX_HALF_HEIGHT_METERS, next_size.y * 0.35
			)


func _update_clouds() -> void:
	var angular := bob_speed_hz * TAU
	for entry: Dictionary in _clouds:
		var node := entry["node"] as Node3D
		var mat := entry["material"] as ShaderMaterial
		if not is_instance_valid(node) or mat == null:
			continue

		var phase: float = entry["phase"]
		var speed_scale: float = entry["speed_scale"]
		var local_size: Vector2 = entry["local_size"]
		var pos_xz := Vector2.ZERO
		var edge_fade := 1.0

		if roam_area_size.x > 0.05 or roam_area_size.y > 0.05:
			var span := roam_area_size + local_size
			var start_uv: Vector2 = entry["start_uv"]
			var raw := start_uv * span + drift_velocity_mps * _elapsed_seconds * speed_scale
			var wrapped_x := (
				fposmod(raw.x, span.x) - span.x * 0.5 if roam_area_size.x > 0.05 else 0.0
			)
			var wrapped_z := (
				fposmod(raw.y, span.y) - span.y * 0.5 if roam_area_size.y > 0.05 else 0.0
			)
			pos_xz = Vector2(wrapped_x, wrapped_z)
			if roam_area_size.x > 0.05:
				var dist_x := span.x * 0.5 - absf(wrapped_x)
				edge_fade = minf(edge_fade, smoothstep(0.0, roam_edge_fade_meters, dist_x))
			if roam_area_size.y > 0.05:
				var dist_z := span.y * 0.5 - absf(wrapped_z)
				edge_fade = minf(edge_fade, smoothstep(0.0, roam_edge_fade_meters, dist_z))
		else:
			pos_xz = Vector2(
				sin(_elapsed_seconds * angular * 0.5 + phase) * 0.8,
				cos(_elapsed_seconds * angular * 0.4 + phase) * 0.6
			)

		var bob_y := sin(_elapsed_seconds * angular + phase) * bob_amplitude_meters
		node.position = Vector3(
			pos_xz.x, hover_height_meters + float(entry["height_offset"]) + bob_y, pos_xz.y
		)
		mat.set_shader_parameter("fog_time", _elapsed_seconds)
		mat.set_shader_parameter("edge_fade", edge_fade)
		var mote_mat := entry["mote_material"] as ShaderMaterial
		if mote_mat != null:
			var mote_alpha := clampf(
				(
					particle_color.a
					* lerpf(0.35, 1.2, clampf(fog_density, 0.0, 2.0))
					* edge_fade
					* _cloud_vision_multiplier
				),
				0.0,
				0.85,
			)
			mote_mat.set_shader_parameter(
				"mote_color",
				Color(particle_color.r, particle_color.g, particle_color.b, mote_alpha)
			)

	_update_screen_veil()


func _update_screen_veil() -> void:
	if _haze_material == null:
		return
	var flow := (
		Vector2(drift_velocity_mps.x, drift_velocity_mps.y) * (_elapsed_seconds * 0.012)
		+ Vector2(0.008, 0.004) * _elapsed_seconds * morph_speed
	)
	_haze_material.set_shader_parameter("drift_offset", flow)
	_haze_material.set_shader_parameter("fog_time", _elapsed_seconds)
	_haze_material.set_shader_parameter("veil_vision_scale", _veil_vision_multiplier)
	_haze_material.set_shader_parameter("blind_progress", _blind_progress)

	var parallax := Vector2.ZERO
	if is_inside_tree():
		var viewport := get_viewport()
		if viewport != null:
			var view_size := viewport.get_visible_rect().size
			if view_size.y > 1.0:
				_haze_material.set_shader_parameter("screen_aspect", view_size.x / view_size.y)
		if camera_parallax_strength > 0.0 and viewport != null:
			var cam := viewport.get_camera_3d()
			if is_instance_valid(cam):
				parallax = (
					Vector2(cam.global_position.x, cam.global_position.z)
					* 0.006
					* camera_parallax_strength
				)
	_haze_material.set_shader_parameter("parallax_offset", parallax)


func _update_veil_vision_multiplier(delta: float, snap_immediately: bool) -> void:
	var active_player := _resolve_player()
	var inside_fog := (
		not blind_only_inside_fog_zone or _is_player_inside_any_fog_zone(active_player)
	)
	var has_mist := is_instance_valid(active_player) and (
		active_player.has_mist_vision() or _is_player_inside_fixed_reveal(active_player)
	)

	var veil_target := 1.0
	if not inside_fog:
		veil_target = outside_screen_veil_scale
	elif has_mist:
		veil_target = mist_vision_veil_scale

	var blind_target := 1.0 if (inside_fog and not has_mist) else 0.0
	var cloud_target := mist_vision_cloud_scale if has_mist else 1.0
	var prev_cloud := _cloud_vision_multiplier

	if snap_immediately:
		_veil_vision_multiplier = veil_target
		_blind_progress = blind_target
		_cloud_vision_multiplier = cloud_target
	else:
		# Smoothly creep in when entering fog, ease out gently on exit, and open cleanly on Mist-Sight.
		var clear_rate := mist_vision_transition_speed if has_mist else blind_clear_out_speed
		var veil_rate := (
			blind_creep_in_speed if veil_target > _veil_vision_multiplier else clear_rate
		)
		var blind_rate := blind_creep_in_speed if blind_target > _blind_progress else clear_rate
		_veil_vision_multiplier = move_toward(
			_veil_vision_multiplier, veil_target, delta * veil_rate
		)
		_blind_progress = move_toward(_blind_progress, blind_target, delta * blind_rate)
		_cloud_vision_multiplier = move_toward(
			_cloud_vision_multiplier, cloud_target, delta * mist_vision_transition_speed
		)

	if _haze_material != null:
		_haze_material.set_shader_parameter("veil_vision_scale", _veil_vision_multiplier)
		_haze_material.set_shader_parameter("blind_progress", _blind_progress)
	if not is_equal_approx(prev_cloud, _cloud_vision_multiplier) or snap_immediately:
		_sync_cloud_vision_uniforms()
		_sync_particle_opacity()


func _is_player_inside_any_fog_zone(active_player: Player) -> bool:
	if not is_inside_tree() or not is_instance_valid(active_player):
		return false
	var player_pos := active_player.global_position
	for node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if not is_instance_valid(zone) or not zone.visible:
			continue
		if zone.is_world_point_inside_entry(player_pos):
			return true
	return false


func _is_player_inside_fixed_reveal(active_player: Player) -> bool:
	for node: Node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if is_instance_valid(zone) and zone.visible and zone.is_inside_fixed_reveal(
			active_player.global_position
		):
			return true
	return false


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


func _sync_veil_visibility() -> void:
	if not is_instance_valid(_screen_layer):
		return
	var editor_allowed := not Engine.is_editor_hint() or preview_screen_veil_in_editor
	_screen_layer.visible = enabled and enable_screen_veil and editor_allowed


func _sync_style_uniforms() -> void:
	_sync_cloud_vision_uniforms()
	for entry: Dictionary in _clouds:
		var mat := entry["material"] as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter("fog_color", fog_color)
		mat.set_shader_parameter("fog_shadow_color", fog_shadow_color)
		mat.set_shader_parameter("morph_speed", morph_speed)

	if _haze_material != null:
		_haze_material.set_shader_parameter("fog_color", fog_color)
		_haze_material.set_shader_parameter("fog_shadow_color", fog_shadow_color)
		_haze_material.set_shader_parameter("fog_density", fog_density)
		_haze_material.set_shader_parameter("base_haze_opacity", screen_base_opacity)
		_haze_material.set_shader_parameter("edge_haze_opacity", screen_edge_opacity)
		_haze_material.set_shader_parameter("cloud_layer_opacity", screen_cloud_opacity)
		_haze_material.set_shader_parameter("center_clarity", screen_center_clarity)
		_haze_material.set_shader_parameter("center_clear_radius", screen_center_window_radius)
		_haze_material.set_shader_parameter("veil_vision_scale", _veil_vision_multiplier)
		_haze_material.set_shader_parameter("blind_progress", _blind_progress)


func _sync_cloud_vision_uniforms() -> void:
	var cloud_density := fog_density * lerpf(0.45, 1.0, _cloud_vision_multiplier)
	var cloud_opacity := base_cloud_opacity * _cloud_vision_multiplier
	for entry: Dictionary in _clouds:
		var mat := entry["material"] as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter("fog_density", cloud_density)
		mat.set_shader_parameter("base_cloud_opacity", cloud_opacity)


func _sync_particle_opacity() -> void:
	var mote_alpha := clampf(
		(
			particle_color.a
			* lerpf(0.35, 1.2, clampf(fog_density, 0.0, 2.0))
			* _cloud_vision_multiplier
		),
		0.0,
		0.85,
	)
	for entry: Dictionary in _clouds:
		var mote_mat := entry["mote_material"] as ShaderMaterial
		if mote_mat != null:
			mote_mat.set_shader_parameter(
				"mote_color",
				Color(particle_color.r, particle_color.g, particle_color.b, mote_alpha)
			)
