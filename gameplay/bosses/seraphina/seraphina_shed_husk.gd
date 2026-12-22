class_name SeraphinaShedHusk
extends Node3D
## An empty copy of Seraphina's whole body. It peels off from the head to the tail and falls
## apart. It is only a picture: whatever hurts lies on top of it as its own object.

const TAIL_MESH := preload("res://gameplay/bosses/seraphina/seraphina_tail_mesh.gd")
const PHASE_SKIN := preload("res://gameplay/bosses/seraphina/seraphina_phase_skin.gd")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")
const SKIN_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_shed_skin.gdshader")

# Slightly wider than the body, so the body slides out from inside its old skin.
const RADIUS_RATIO := 1.07
const CEILING_METERS := 19.5
const PEEL_SECONDS := 0.40
const PEEL_DONE := 1.1
const DISSOLVE_SECONDS := 0.85
const MAX_SACS := 4
const SPARK_COUNT := 60
# Old skin is dry: the colors of the living body, but paler.
const FADED_SHARE := 0.45
const FADED_COLOR := Color(0.80, 0.84, 0.70)

var _points := PackedVector3Array()
var _material := ShaderMaterial.new()
var _sacs := PackedVector4Array()
var _glow := Color.WHITE
var _age := 0.0
var _crumbled_at := INF


func wear(points: PackedVector3Array, radii: PackedFloat32Array, phase_index: int) -> void:
	_points = points
	var loose := radii.duplicate()
	for i: int in range(loose.size()):
		loose[i] *= RADIUS_RATIO
	var mesh := ArrayMesh.new()
	TAIL_MESH.update(mesh, points, loose, points[-1].y + CEILING_METERS, false)
	var living: Dictionary = PHASE_SKIN.skin(phase_index)
	_glow = MIST.poison_color(phase_index)
	_material.shader = SKIN_SHADER
	_material.set_shader_parameter(&"peel", 0.0)
	_material.set_shader_parameter(
		&"skin_color", (living["body_color"] as Color).lerp(FADED_COLOR, FADED_SHARE)
	)
	_material.set_shader_parameter(&"crease_color", living["scale_edge_color"])
	_material.set_shader_parameter(&"glow_color", Color(_glow, 1.0))
	_sacs.resize(MAX_SACS)
	_material.set_shader_parameter(&"sacs", _sacs)
	var skin := MeshInstance3D.new()
	skin.name = "ShedSkin"
	skin.mesh = mesh
	skin.material_override = _material
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skin)
	# The joints are world positions.
	skin.top_level = true
	skin.global_transform = Transform3D.IDENTITY


func _physics_process(delta: float) -> void:
	_age += delta
	_material.set_shader_parameter(&"peel", clampf(_age / PEEL_SECONDS, 0.0, 1.0) * PEEL_DONE)
	if _crumbled_at == INF:
		return
	var progress := (_age - _crumbled_at) / DISSOLVE_SECONDS
	_material.set_shader_parameter(&"dissolve", clampf(progress, 0.0, 1.0))
	if progress >= 1.0:
		queue_free()


func swell_sac(index: int, joint: int, charge: float, torn: bool) -> void:
	## Blows the skin up around a joint. A torn sac leaves a hole.
	_sacs[index] = Vector4(
		float(joint) / float(_points.size() - 1), clampf(charge, 0.0, 1.0), 1.0 if torn else 0.0, 0.0
	)
	_material.set_shader_parameter(&"sacs", _sacs)


func crumble() -> void:
	if _crumbled_at < INF:
		return
	_crumbled_at = _age
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 0.6
	sparks.amount = SPARK_COUNT
	sparks.lifetime = DISSOLVE_SECONDS
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	sparks.emission_points = _points
	sparks.direction = Vector3.UP
	sparks.spread = 60.0
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 2.4
	sparks.gravity = Vector3.ZERO
	sparks.color = Color(_glow, 1.0)
	sparks.mesh = MIST.spark_mesh()
	add_child(sparks)
	sparks.top_level = true
	sparks.global_transform = Transform3D.IDENTITY
	sparks.emitting = true
