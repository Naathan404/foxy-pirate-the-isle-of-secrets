class_name MistBank
extends MultiMeshInstance3D
## A bank of thick mist lying across a road, drawn as one MultiMesh of soft puffs. It rolls
## back and thins out when the road opens. Local +Z faces whoever walks up to it.

const RETREAT_METERS := 8.0
## Depth the bank fills behind its front edge, and the height it can reach.
const BANK_DEPTH_METERS := 10.0
const BANK_HEIGHT_METERS := 4.0
## Rows from front to back: depth behind the front, puffs, width, height, centre height.
const ROWS: Array[Array] = [
	[2.7, 6, 4.8, 2.3, 0.9],
	[4.6, 5, 6.2, 3.4, 1.3],
	[6.8, 5, 7.2, 4.4, 1.7],
	[9.2, 4, 8.4, 5.0, 2.0],
]
## Keeps the puffs drawn while the shader drifts and pushes them away from their instances.
const BOUNDS_MARGIN_METERS := Vector3(8.0, 8.0, 24.0)

@export_range(2.0, 16.0, 0.5, "suffix:m") var half_width_meters := 8.0
## Match the air of the room the bank lies in.
@export var shadow_color := Color(0.27, 0.31, 0.4)
@export var light_color := Color(0.68, 0.74, 0.8)


## Fills the bank with its front edge at local Z `front_meters`. A fixed seed keeps it the
## same shape on every visit.
func build(front_meters: float, shape_seed: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = shape_seed
	var puffs: Array[Dictionary] = []
	for row_index in ROWS.size():
		var row: Array = ROWS[row_index]
		var count: int = row[1]
		var spacing := half_width_meters * 2.0 / count
		for index in count:
			var spot := Vector3(
				-half_width_meters + spacing * (index + 0.5) + random.randf_range(-0.6, 0.6),
				row[4],
				front_meters - float(row[0]) + random.randf_range(-0.4, 0.4)
			)
			var size := Vector3(row[2], row[3], 1.0) * random.randf_range(0.9, 1.15)
			var delay := float(row_index) / (ROWS.size() - 1)
			(
				puffs
				. append(
					{
						"transform": Transform3D(Basis.from_scale(size), spot),
						"data": Color(random.randf() * 10.0, delay, 0.0, 0.0),
						"depth": to_global(spot).z,
					}
				)
			)
	# The camera always looks towards -Z, so blend the farthest puffs first.
	puffs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.mesh = QuadMesh.new()
	cloud.instance_count = puffs.size()
	for index in puffs.size():
		cloud.set_instance_transform(index, puffs[index].transform)
		cloud.set_instance_custom_data(index, puffs[index].data)
	multimesh = cloud
	var bank := AABB(
		Vector3(-half_width_meters, 0.0, front_meters - BANK_DEPTH_METERS), Vector3.ZERO
	)
	bank = bank.expand(Vector3(half_width_meters, BANK_HEIGHT_METERS, front_meters))
	custom_aabb = AABB(
		bank.position - BOUNDS_MARGIN_METERS, bank.size + BOUNDS_MARGIN_METERS * 2.0
	)
	var mist := material_override as ShaderMaterial
	mist.set_shader_parameter(&"shadow_color", shadow_color)
	mist.set_shader_parameter(&"light_color", light_color)
	mist.set_shader_parameter(&"retreat", -global_basis.z.normalized() * RETREAT_METERS)


## Rolls the bank back over `seconds`; await the returned tween's `finished`.
func clear_over(seconds: float) -> Tween:
	var clearing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	clearing.tween_method(_set_clear_progress, 0.0, 1.0, seconds)
	return clearing


func _set_clear_progress(progress: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter(&"clear_progress", progress)
