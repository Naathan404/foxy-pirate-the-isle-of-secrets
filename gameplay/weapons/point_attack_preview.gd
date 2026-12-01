extends Node3D
## Cast range and impact envelope for a ground-targeted attack; owns its fade after release.

const RING_SHADER: Shader = preload("res://gameplay/weapons/point_attack_preview.gdshader")
const FADE_IN_SECONDS := 0.12
const FADE_OUT_SECONDS := 0.28
const GROUND_LIFT_METERS := 0.04
const GROUND_PROBE_UP_METERS := 0.5
const GROUND_PROBE_DOWN_METERS := 8.0
const DRAWN_RADIUS_RATIO := 0.94
const RANGE_COLOR := Color("bcb0d4")
const IMPACT_COLOR := Color("bd8cf5")
const RANGE_ACCENT_COLOR := Color("dec79d")
const IMPACT_ACCENT_COLOR := Color("ffc787")

var _range_ring: MeshInstance3D
var _impact_ring: MeshInstance3D
var _fade: Tween
var _opacity := 0.0
var _finishing := false
var _elapsed_seconds := 0.0


func _process(delta: float) -> void:
	_elapsed_seconds += maxf(0.0, delta)
	for ring in [_range_ring, _impact_ring]:
		if is_instance_valid(ring):
			ring.material_override.set_shader_parameter("time_seconds", _elapsed_seconds)


func setup(range_meters: float, impact_radius: float, spread_radius: float) -> void:
	if range_meters > 0.0:
		_range_ring = _make_ring(range_meters, RANGE_COLOR, true, 1.0)
	var envelope := impact_radius + spread_radius
	_impact_ring = _make_ring(envelope, IMPACT_COLOR, false, impact_radius / envelope)
	_fade = create_tween()
	_fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade.tween_method(_set_opacity, 0.0, 1.0, FADE_IN_SECONDS)


func update_target(actor_position: Vector3, target_position: Vector3) -> void:
	if _finishing:
		return
	if is_instance_valid(_range_ring):
		_range_ring.global_position = _ground_position(actor_position)
	_impact_ring.global_position = _ground_position(target_position)


func finish() -> void:
	if _finishing:
		return
	_finishing = true
	if is_instance_valid(_fade):
		_fade.kill()
	_fade = create_tween()
	_fade.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade.tween_method(_set_opacity, _opacity, 0.0, FADE_OUT_SECONDS)
	_fade.tween_callback(queue_free)


func _make_ring(
	radius: float, color: Color, range_only: bool, inner_ratio: float
) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0 / DRAWN_RADIUS_RATIO
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = RING_SHADER
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter(
		"accent_tint", RANGE_ACCENT_COLOR if range_only else IMPACT_ACCENT_COLOR
	)
	material.set_shader_parameter("range_only", range_only)
	material.set_shader_parameter("inner_ratio", inner_ratio)
	ring.material_override = material
	add_child(ring)
	return ring


func _set_opacity(value: float) -> void:
	_opacity = value
	for ring in [_range_ring, _impact_ring]:
		if is_instance_valid(ring):
			ring.material_override.set_shader_parameter("opacity", value)


func _ground_position(point: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * GROUND_PROBE_UP_METERS,
		point + Vector3.DOWN * GROUND_PROBE_DOWN_METERS,
		CombatLayers.WORLD
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var ground: Vector3 = hit.get("position", point)
	return ground + Vector3.UP * GROUND_LIFT_METERS
