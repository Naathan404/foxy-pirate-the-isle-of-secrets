extends RefCounted
## The holes Seraphina digs. Deals no damage.

const HOLE_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_burrow_hole.gdshader")
const MIST := preload("res://gameplay/bosses/seraphina/seraphina_mist_vfx.gd")

const HOLE_SIZE_METERS := 5.0
const HOLE_LIFT_METERS := 0.05
const HOLE_RENDER_PRIORITY := 111
const HOLE_OPEN_SECONDS := 0.10
const HOLE_CLOSE_SECONDS := 0.7
const HOLE_MIN_SECONDS := 0.8
# A body part this close to the hole is still passing through it.
const HOLE_BUSY_METERS := 2.6
const HOLE_DUST_METERS := 2.2

var _holes: Array[MeshInstance3D] = []
var _ages: Array[float] = []


func open_hole(boss: Node3D, at: Vector3) -> void:
	var parent := boss.get_parent()
	if parent == null:
		return
	var material := ShaderMaterial.new()
	material.shader = HOLE_SHADER
	material.render_priority = HOLE_RENDER_PRIORITY
	material.set_shader_parameter(&"open", 0.0)
	material.set_shader_parameter(&"seed", randf() * 10.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * HOLE_SIZE_METERS
	var hole := MeshInstance3D.new()
	hole.name = "SeraphinaBurrowHole"
	hole.mesh = plane
	hole.material_override = material
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hole)
	hole.global_position = Vector3(at.x, boss.get("_ground_y") + HOLE_LIFT_METERS, at.z)
	hole.create_tween().tween_property(
		material, "shader_parameter/open", 1.0, HOLE_OPEN_SECONDS
	)
	_holes.append(hole)
	_ages.append(0.0)
	MIST.mist_burst(parent, hole.global_position, HOLE_DUST_METERS)


func tick(boss: Variant, delta: float) -> void:
	if _holes.is_empty():
		return
	var body: Array[Vector3] = boss._visual_bridge.body_attack_cmd(&"body")
	for i: int in range(_holes.size() - 1, -1, -1):
		var hole := _holes[i]
		if not is_instance_valid(hole):
			_forget(i)
			continue
		_ages[i] += delta
		if _ages[i] < HOLE_MIN_SECONDS or _is_busy(hole.global_position, body):
			continue
		_forget(i)
		_close(hole)


func close_all() -> void:
	for hole: MeshInstance3D in _holes:
		if is_instance_valid(hole):
			_close(hole)
	_holes.clear()
	_ages.clear()


func _close(hole: MeshInstance3D) -> void:
	var tween := hole.create_tween()
	tween.tween_property(
		hole.material_override, "shader_parameter/open", 0.0, HOLE_CLOSE_SECONDS
	)
	tween.tween_callback(hole.queue_free)


func _forget(index: int) -> void:
	_holes.remove_at(index)
	_ages.remove_at(index)


static func _is_busy(hole: Vector3, body: Array[Vector3]) -> bool:
	## Only a part that is on its way through the ground here keeps the hole open.
	for i: int in range(1, body.size()):
		if (body[i].y < hole.y) == (body[i - 1].y < hole.y):
			continue
		var x := body[i].x - hole.x
		var z := body[i].z - hole.z
		if x * x + z * z <= HOLE_BUSY_METERS * HOLE_BUSY_METERS:
			return true
	return false
