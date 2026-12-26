class_name SeraphinaTailDebug
extends MeshInstance3D
## X-ray view of the shared body centerline.

const JOINT_SIZE_METERS := 0.07
const STRETCHED_RATIO := 1.25
const COMPRESSED_RATIO := 0.65
const SHARP_BEND_DOT := 0.707
const OVERLAP_NEIGHBOR_EXCLUSION := 24
const OVERLAP_SAMPLE_STEP := 6
const MAX_OVERLAP_LINES := 32
const EPSILON_SQUARED := 0.000001

const STRIKE_CIRCLE_SIDES := 16
const STRIKE_CIRCLE_LIFT := Vector3(0.0, 0.08, 0.0)

const STRIKE_COLOR := Color(1.0, 0.15, 0.1)
const NORMAL_COLOR := Color(0.25, 1.0, 0.35)
const STRETCHED_COLOR := Color(1.0, 0.75, 0.1)
const BEND_COLOR := Color(1.0, 0.2, 0.15)
const COMPRESSED_COLOR := Color(1.0, 0.4, 0.1)
const OVERLAP_COLOR := Color(1.0, 0.2, 1.0)

var _lines := ImmediateMesh.new()
var _material := StandardMaterial3D.new()


func _ready() -> void:
	visible = false
	mesh = _lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.no_depth_test = true


func update_joints(
	points: PackedVector3Array, radii: PackedFloat32Array, spacing: float,
	strike_zones: PackedVector4Array = PackedVector4Array()
) -> void:
	if not visible or points.size() != radii.size():
		return
	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_LINES, _material)
	for i: int in range(points.size()):
		var color := NORMAL_COLOR
		if i > 0:
			var distance := points[i].distance_to(points[i - 1])
			if distance > spacing * STRETCHED_RATIO:
				color = STRETCHED_COLOR
			elif i > 4 and distance < spacing * COMPRESSED_RATIO:
				color = COMPRESSED_COLOR
		if i > 0 and i < points.size() - 1:
			var incoming := points[i] - points[i - 1]
			var outgoing := points[i + 1] - points[i]
			if (
				incoming.length_squared() > EPSILON_SQUARED
				and outgoing.length_squared() > EPSILON_SQUARED
			):
				if incoming.normalized().dot(outgoing.normalized()) < SHARP_BEND_DOT:
					color = BEND_COLOR
		if i > 0:
			_draw_line(points[i - 1], points[i], color)
		_draw_joint(points[i], color)
	_draw_overlaps(points, radii)
	for zone: Vector4 in strike_zones:
		_draw_strike_circle(zone)
	_lines.surface_end()


func _draw_strike_circle(zone: Vector4) -> void:
	var center := Vector3(zone.x, zone.y, zone.z) + STRIKE_CIRCLE_LIFT
	var previous := center + Vector3.RIGHT * zone.w
	for side: int in range(1, STRIKE_CIRCLE_SIDES + 1):
		var angle := TAU * float(side) / float(STRIKE_CIRCLE_SIDES)
		var next := center + Vector3(cos(angle), 0.0, sin(angle)) * zone.w
		_draw_line(previous, next, STRIKE_COLOR)
		previous = next


func _draw_overlaps(points: PackedVector3Array, radii: PackedFloat32Array) -> void:
	var count := 0
	for i: int in range(0, points.size(), OVERLAP_SAMPLE_STEP):
		for j: int in range(i + OVERLAP_NEIGHBOR_EXCLUSION, points.size(), OVERLAP_SAMPLE_STEP):
			if points[i].distance_to(points[j]) >= radii[i] + radii[j]:
				continue
			_draw_line(points[i], points[j], OVERLAP_COLOR)
			count += 1
			if count >= MAX_OVERLAP_LINES:
				return


func _draw_joint(point: Vector3, color: Color) -> void:
	_draw_line(
		point - Vector3.RIGHT * JOINT_SIZE_METERS, point + Vector3.RIGHT * JOINT_SIZE_METERS, color
	)
	_draw_line(point - Vector3.UP * JOINT_SIZE_METERS, point + Vector3.UP * JOINT_SIZE_METERS, color)
	_draw_line(
		point - Vector3.FORWARD * JOINT_SIZE_METERS,
		point + Vector3.FORWARD * JOINT_SIZE_METERS,
		color,
	)


func _draw_line(start: Vector3, end: Vector3, color: Color) -> void:
	_lines.surface_set_color(color)
	_lines.surface_add_vertex(start)
	_lines.surface_set_color(color)
	_lines.surface_add_vertex(end)
