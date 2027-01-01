class_name MistyFlame
extends Node3D
## The soul fire of the Misty Skeleton: its own soul in the lantern, which carries it through the
## mist, and the souls it draws out of whoever it catches. It never hurts.
## This node is such a soul on its way back to the lantern.

const SHADER := preload("res://gameplay/enemies/misty_skeleton/misty_flame.gdshader")
const GLOW_SHADER := preload("res://gameplay/enemies/misty_skeleton/misty_glow.gdshader")
const RENDER_PRIORITY := 4
const GLOW_RENDER_PRIORITY := 1
const SOUL_SIZE := Vector2(1.5, 1.5)
const SOUL_SECONDS := 0.45
const SOUL_ARC_METERS := 1.1
const SOUL_COUNT := 3
const SOUL_DELAY_SECONDS := 0.07
## A mirage that is called back into the real one is a whole ghost, not a spark.
const RECALL_SIZE := 2.4
const RECALL_SECONDS := 0.65

static var _materials: Dictionary[int, ShaderMaterial] = {}
static var _glow_mesh: PlaneMesh

var _from := Vector3.ZERO
var _art: MistySkeletonVisual
var _age := 0.0
var _seconds := SOUL_SECONDS
var _size := 1.0
var _face := 0.0
var _paleness := 0.0
var _flame: MeshInstance3D


## Flames of a higher `priority` are drawn over all others.
static func make(size: Vector2, priority: int = RENDER_PRIORITY) -> MeshInstance3D:
	if not _materials.has(priority):
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.render_priority = priority
		_materials[priority] = material
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _materials[priority]
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_instance_shader_parameter(&"seed", randf() * TAU)
	return flame


## The light a flame throws on the ground: one metre wide, scale it to size.
static func make_ground_glow() -> MeshInstance3D:
	if _glow_mesh == null:
		var material := ShaderMaterial.new()
		material.shader = GLOW_SHADER
		material.render_priority = GLOW_RENDER_PRIORITY
		_glow_mesh = PlaneMesh.new()
		_glow_mesh.size = Vector2.ONE
		_glow_mesh.material = material
	var glow := MeshInstance3D.new()
	glow.mesh = _glow_mesh
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow


## Souls pulled out of a caught target and into the lantern.
static func draw_souls(parent: Node, from: Vector3, art: MistySkeletonVisual) -> void:
	for index in SOUL_COUNT:
		var soul := MistyFlame.new()
		soul._from = from
		soul._art = art
		soul._age = -SOUL_DELAY_SECONDS * index
		parent.add_child(soul)
		soul.global_position = from


## A mirage turned back into a flame, on its way into the lantern it came from.
static func recall(parent: Node, from: Vector3, art: MistySkeletonVisual, paleness: float) -> void:
	var ghost := MistyFlame.new()
	ghost._from = from
	ghost._art = art
	ghost._seconds = RECALL_SECONDS
	ghost._size = RECALL_SIZE
	ghost._face = 1.0
	ghost._paleness = paleness
	parent.add_child(ghost)
	ghost.global_position = from


func _ready() -> void:
	_flame = make(SOUL_SIZE)
	_flame.visible = false
	_flame.set_instance_shader_parameter(&"face", _face)
	_flame.set_instance_shader_parameter(&"paleness", _paleness)
	add_child(_flame)


func _process(delta: float) -> void:
	_age += delta
	if _age < 0.0:
		return
	if _age >= _seconds or not is_instance_valid(_art):
		queue_free()
		return
	var share := _age / _seconds
	_flame.visible = true
	_flame.set_instance_shader_parameter(&"strength", 1.2)
	global_position = (
		_from.lerp(_art.get_lantern_position(), share * share)
		+ Vector3.UP * SOUL_ARC_METERS * sin(share * PI)
	)
	_flame.scale = Vector3.ONE * _size * lerpf(1.1, 0.55, share)
