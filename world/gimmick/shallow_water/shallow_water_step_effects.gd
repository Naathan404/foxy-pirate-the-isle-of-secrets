extends Node3D
## Reuses a bounded pool of silent surface ripples.

const RIPPLE_SHADER := preload("res://world/gimmick/shallow_water/shallow_water_ripple.gdshader")
const POOL_SIZE := 10
const SURFACE_LIFT_METERS := 0.035

@export_range(0.2, 1.5, 0.025, "suffix:m") var ripple_radius_meters: float = 0.975
@export_range(0.2, 1.5, 0.05, "suffix:s") var ripple_lifetime_seconds: float = 0.65

var _slots: Array[Dictionary] = []
var _next_slot: int = 0
var _surface_configured: bool = false


func _ready() -> void:
	var ripple_mesh := PlaneMesh.new()
	ripple_mesh.size = Vector2.ONE * ripple_radius_meters * 2.0
	for index in range(POOL_SIZE):
		_create_slot(index, ripple_mesh)


func _process(delta: float) -> void:
	for slot: Dictionary in _slots:
		if not slot["active"]:
			continue
		var age: float = slot["age"] + delta
		slot["age"] = age
		var effect_root: Node3D = slot["root"]
		if age >= ripple_lifetime_seconds:
			effect_root.visible = false
			slot["active"] = false
			continue
		var material: ShaderMaterial = slot["ripple_material"]
		material.set_shader_parameter("progress", age / ripple_lifetime_seconds)


func configure_surface(
	cells: PackedVector2Array,
	cell_size_meters: float,
	water_transform: Transform3D,
) -> void:
	_surface_configured = false
	if cells.is_empty():
		return
	var minimum := Vector2i(cells[0])
	var maximum := minimum
	for cell: Vector2 in cells:
		minimum = minimum.min(Vector2i(cell))
		maximum = maximum.max(Vector2i(cell))
	var dimensions := maximum - minimum + Vector2i.ONE
	var mask := Image.create(dimensions.x, dimensions.y, false, Image.FORMAT_R8)
	mask.fill(Color.BLACK)
	for cell: Vector2 in cells:
		var pixel := Vector2i(cell) - minimum
		mask.set_pixel(pixel.x, pixel.y, Color.WHITE)
	var texture := ImageTexture.create_from_image(mask)
	_surface_configured = true
	for slot: Dictionary in _slots:
		var material: ShaderMaterial = slot["ripple_material"]
		material.set_shader_parameter("water_mask", texture)
		material.set_shader_parameter("mask_origin_meters", Vector2(minimum) * cell_size_meters)
		material.set_shader_parameter("mask_size_meters", Vector2(dimensions) * cell_size_meters)
		material.set_shader_parameter("water_from_world", water_transform.affine_inverse())


func spawn_step(world_position: Vector3) -> void:
	if _slots.is_empty() or not _surface_configured:
		return
	var slot: Dictionary = _slots[_next_slot]
	_next_slot = (_next_slot + 1) % _slots.size()
	slot["active"] = true
	slot["age"] = 0.0
	var effect_root: Node3D = slot["root"]
	effect_root.global_transform = Transform3D(
		Basis.IDENTITY, world_position + Vector3.UP * SURFACE_LIFT_METERS
	)
	effect_root.visible = true
	var material: ShaderMaterial = slot["ripple_material"]
	material.set_shader_parameter("progress", 0.0)


func get_active_step_count() -> int:
	var count := 0
	for slot: Dictionary in _slots:
		if slot["active"]:
			count += 1
	return count


func _create_slot(index: int, ripple_mesh: PlaneMesh) -> void:
	var effect_root := Node3D.new()
	effect_root.name = "WaterStep%02d" % index
	add_child(effect_root)
	effect_root.visible = false
	var ripple := MeshInstance3D.new()
	ripple.mesh = ripple_mesh
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ripple_material := ShaderMaterial.new()
	ripple_material.shader = RIPPLE_SHADER
	ripple.material_override = ripple_material
	effect_root.add_child(ripple)
	_slots.append({
		"root": effect_root,
		"ripple_material": ripple_material,
		"active": false,
		"age": 0.0,
	})

