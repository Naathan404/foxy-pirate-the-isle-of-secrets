class_name BlubberbeardThunderRing
extends Node3D
## One band of the Thunder Rings: its ground warning, the bolts that fall on it and their glow.
## The owning controller drives the timing and deals the damage; after `strike()` the node
## fades out and frees itself.

const RING_SHADER := preload("res://gameplay/bosses/blubberbeard/thunder_ring.gdshader")
const BOLT_SHADER := preload("res://world/gimmick/storm/storm_bolt.gdshader")
## The quad is wider than the band so the rim is not clipped.
const QUAD_MARGIN := 1.08
const LIFT_METERS := 0.07
## Sparse enough that the outer band stays cheap on weak GPUs: every bolt is a tall additive quad.
const BOLT_SPACING_METERS := 5.5
const BOLT_WIDTH_METERS := 3.0
const BOLT_HEIGHT_METERS := 18.0
const FADE_SECONDS := 0.45
## One light per band: every extra dynamic light is another full pass in the Compatibility renderer.
const LIGHT_HEIGHT_METERS := 3.0
const LIGHT_ENERGY := 7.0
const LIGHT_REACH_MARGIN_METERS := 3.0
const RING_COLOR := Color(0.72, 0.38, 1.0)
const CORE_COLOR := Color(0.95, 0.9, 1.0)

var inner_radius_meters: float = 0.0
var outer_radius_meters: float = 5.0

var _material: ShaderMaterial
var _bolt_materials: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _since_strike := -1.0


func _ready() -> void:
	var half := outer_radius_meters * QUAD_MARGIN
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * half * 2.0
	_material = ShaderMaterial.new()
	_material.shader = RING_SHADER
	_material.set_shader_parameter("ring_color", RING_COLOR)
	_material.set_shader_parameter("core_color", CORE_COLOR)
	_material.set_shader_parameter("inner_ratio", inner_radius_meters / half)
	_material.set_shader_parameter("outer_ratio", outer_radius_meters / half)
	_material.set_shader_parameter("seed", randf() * 100.0)
	var ground := MeshInstance3D.new()
	ground.name = "Warning"
	ground.mesh = plane
	ground.material_override = _material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.position.y = LIFT_METERS
	add_child(ground)


func _process(delta: float) -> void:
	if _since_strike < 0.0:
		return
	_since_strike += delta
	var fade := clampf(1.0 - _since_strike / FADE_SECONDS, 0.0, 1.0)
	_material.set_shader_parameter("fade", fade)
	for material: ShaderMaterial in _bolt_materials:
		material.set_shader_parameter("fade", fade)
	if is_instance_valid(_light):
		_light.light_energy = LIGHT_ENERGY * fade * fade
	if fade <= 0.0:
		queue_free()


## `amount` goes from 0 to 1 while the band is about to strike.
func show_warning(amount: float) -> void:
	_material.set_shader_parameter("armed", 1.0)
	_material.set_shader_parameter("progress", clampf(amount, 0.0, 1.0))


func strike() -> void:
	if _since_strike >= 0.0:
		return
	_since_strike = 0.0
	_material.set_shader_parameter("struck", 1.0)
	var middle := (inner_radius_meters + outer_radius_meters) * 0.5
	var count := maxi(4, int(TAU * middle / BOLT_SPACING_METERS))
	var offset := randf() * TAU
	for index: int in count:
		var angle := offset + TAU * float(index) / float(count)
		_add_bolt(Vector3(cos(angle), 0.0, sin(angle)) * middle)
	_light = OmniLight3D.new()
	_light.light_color = RING_COLOR
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = outer_radius_meters + LIGHT_REACH_MARGIN_METERS
	_light.shadow_enabled = false
	_light.position = Vector3.UP * LIGHT_HEIGHT_METERS
	add_child(_light)


func contains(world_point: Vector3) -> bool:
	var distance := Vector2(world_point.x, world_point.z).distance_to(
		Vector2(global_position.x, global_position.z)
	)
	return distance >= inner_radius_meters and distance <= outer_radius_meters


func _add_bolt(at: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(BOLT_WIDTH_METERS, BOLT_HEIGHT_METERS)
	quad.center_offset = Vector3(0.0, BOLT_HEIGHT_METERS * 0.5, 0.0)
	var material := ShaderMaterial.new()
	material.shader = BOLT_SHADER
	material.set_shader_parameter("core_color", CORE_COLOR)
	material.set_shader_parameter("glow_color", RING_COLOR)
	material.set_shader_parameter("seed", randf() * 100.0)
	var bolt := MeshInstance3D.new()
	bolt.mesh = quad
	bolt.material_override = material
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.position = at
	add_child(bolt)
	_bolt_materials.append(material)
