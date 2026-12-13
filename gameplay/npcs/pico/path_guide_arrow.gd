class_name PathGuideArrow
extends Node3D
## Glowing chevrons on the ground that light up one after another toward an exit. The arrow
## points along its local -Z. Pico's guide switches it with `shown`; with `unlock_flag` set it
## instead shows itself from that story flag until `destination_scene` is first visited.

const CHEVRON_COUNT := 3
const CHEVRON_SPACING_METERS := 1.9
## Outline of one chevron on the XZ plane (x, z), pointing toward -Z.
const CHEVRON_OUTLINE := [
	Vector2(0.0, -0.75),
	Vector2(1.25, 0.35),
	Vector2(0.8, 0.8),
	Vector2(0.0, 0.1),
	Vector2(-0.8, 0.8),
	Vector2(-1.25, 0.35),
]
const HALO_SCALE := 1.4
const HALO_DROP_METERS := 0.02
const FILL_COLOR := Color(1.0, 0.86, 0.32)
const HALO_COLOR := Color(1.0, 0.5, 0.12)
const FILL_MIN_ALPHA := 0.25
const HALO_MAX_ALPHA := 0.6
const WAVE_PERIOD_SECONDS := 1.1
## Share of the wave period between one chevron peaking and the next.
const WAVE_STEP_RATIO := 0.22
const WAVE_SHARPNESS := 2.0
const SURGE_METERS := 0.35
const LIGHT_COLOR := Color(1.0, 0.7, 0.25)
const LIGHT_ENERGY := 1.6
const LIGHT_RANGE_METERS := 4.5
const LIGHT_HEIGHT_METERS := 1.0

@export var unlock_flag: StringName = &""
## The arrow retires once this room has been entered.
@export_file("*.tscn") var destination_scene: String = ""

var shown: bool = false:
	set(value):
		shown = value
		visible = value

var _clock_seconds := 0.0
var _chevrons: Array[Node3D] = []
var _fills: Array[StandardMaterial3D] = []
var _halos: Array[StandardMaterial3D] = []
var _light: OmniLight3D
var _manager: Node


func _ready() -> void:
	_manager = get_node("/root/GameManager")
	var mesh := build_chevron_mesh()
	for index: int in CHEVRON_COUNT:
		_add_chevron(mesh, index)
	_light = OmniLight3D.new()
	_light.light_color = LIGHT_COLOR
	_light.omni_range = LIGHT_RANGE_METERS
	_light.position.y = LIGHT_HEIGHT_METERS
	add_child(_light)
	visible = shown


func _process(delta: float) -> void:
	if not unlock_flag.is_empty():
		_follow_unlock()
	if not visible:
		return
	_clock_seconds += delta
	_animate()


func _follow_unlock() -> void:
	var unlocked: bool = _manager.has_story_flag(unlock_flag)
	var wanted: bool = unlocked and not _manager.map_progress.has_visited(destination_scene)
	if wanted != shown:
		shown = wanted


func _animate() -> void:
	var brightest := 0.0
	for index: int in CHEVRON_COUNT:
		var phase := _clock_seconds / WAVE_PERIOD_SECONDS - index * WAVE_STEP_RATIO
		var glow := pow(0.5 + 0.5 * cos(TAU * phase), WAVE_SHARPNESS)
		brightest = maxf(brightest, glow)
		_fills[index].albedo_color.a = lerpf(FILL_MIN_ALPHA, 1.0, glow)
		_halos[index].albedo_color.a = HALO_MAX_ALPHA * glow
		_chevrons[index].position.z = _get_rest_offset(index) - SURGE_METERS * glow
	_light.light_energy = LIGHT_ENERGY * brightest


## The first chevron sits at the back, so the wave runs toward the exit.
func _get_rest_offset(index: int) -> float:
	return ((CHEVRON_COUNT - 1) * 0.5 - index) * CHEVRON_SPACING_METERS


func _add_chevron(mesh: ArrayMesh, index: int) -> void:
	var chevron := Node3D.new()
	chevron.position.z = _get_rest_offset(index)
	add_child(chevron)
	_chevrons.append(chevron)

	var halo_material := _build_material(HALO_COLOR, BaseMaterial3D.BLEND_MODE_ADD)
	var halo := _add_mesh(chevron, mesh, halo_material)
	halo.scale = Vector3(HALO_SCALE, 1.0, HALO_SCALE)
	halo.position.y = -HALO_DROP_METERS
	_halos.append(halo_material)

	var fill_material := _build_material(FILL_COLOR, BaseMaterial3D.BLEND_MODE_MIX)
	_add_mesh(chevron, mesh, fill_material)
	_fills.append(fill_material)


func _add_mesh(parent: Node3D, mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _build_material(color: Color, blend: BaseMaterial3D.BlendMode) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = blend
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


static func build_chevron_mesh() -> ArrayMesh:
	var outline := PackedVector2Array(CHEVRON_OUTLINE)
	var vertices := PackedVector3Array()
	for index: int in Geometry2D.triangulate_polygon(outline):
		vertices.append(Vector3(outline[index].x, 0.0, outline[index].y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
