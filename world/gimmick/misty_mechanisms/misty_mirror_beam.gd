class_name MistyMirrorBeam
extends Node3D
## Light falling through the temple arch (Misty room 40). The beam leaves this node along
## `direction`, reflects off any MistyMirror it meets and stops at the cloaked statue
## (`statue`, a Node3D with a `Visual` Sprite3D) or after `max_meters`. While the beam rests
## on the statue the statue glows; the first time, every pillar in `sustain_pillars` stays lit
## for good, which finishes the Sustain half of the room's sync pillar.

const HIT_RADIUS_METERS := 0.7
const MIN_STEP_METERS := 0.3
const MAX_BOUNCES := 8
const BEAM_HEIGHT_METERS := 1.1
const BEAM_WIDTH_METERS := 0.75
const PILLAR_FLASH_SECONDS := 0.8

@export var direction := Vector3(0.0, 0.0, 1.0)
@export_range(5.0, 80.0, 1.0, "suffix:m") var max_meters: float = 40.0
@export var mirrors: Array[MistyMirror] = []
@export var statue: Node3D
@export var lit_statue_texture: Texture2D
@export var beam_texture: Texture2D
@export var sustain_pillars: Array[MistySustainPillar] = []
@export var done_flag: StringName

var _segments: Array[Sprite3D] = []
var _statue_dark_texture: Texture2D
var _lit := false
var _done := false


func _ready() -> void:
	var statue_sprite := _statue_sprite()
	if statue_sprite != null:
		_statue_dark_texture = statue_sprite.texture
	for mirror: MistyMirror in mirrors:
		mirror.turned.connect(_trace)
	var manager := get_node_or_null("/root/GameManager")
	_done = not done_flag.is_empty() and manager != null and manager.call("has_story_flag", done_flag)
	if _done:
		_restore_solved.call_deferred()
	_trace.call_deferred()


func _restore_solved() -> void:
	for mirror: MistyMirror in mirrors:
		mirror.restore_solved()
	for pillar: MistySustainPillar in sustain_pillars:
		if is_instance_valid(pillar):
			pillar.confirm_activation(false)


func is_statue_lit() -> bool:
	return _lit


## Beam corners in world space, from the source to where it stops.
func path_points() -> PackedVector3Array:
	var points := PackedVector3Array([global_position])
	var point := global_position
	var heading := Vector3(direction.x, 0.0, direction.z).normalized()
	var last: Node3D = null
	_lit = false
	for _bounce in MAX_BOUNCES:
		var hit := _first_hit(point, heading, last)
		if hit.is_empty():
			points.append(point + heading * max_meters)
			return points
		var node: Node3D = hit.node
		var at := Vector3(node.global_position.x, point.y, node.global_position.z)
		points.append(at)
		if node == statue:
			_lit = true
			return points
		heading = (node as MistyMirror).reflect(heading)
		point = at
		last = node
	return points


func _first_hit(point: Vector3, heading: Vector3, skip: Node3D) -> Dictionary:
	var best := {}
	var best_distance := INF
	var candidates: Array[Node3D] = []
	candidates.append_array(mirrors)
	if statue != null:
		candidates.append(statue)
	for node: Node3D in candidates:
		if node == skip or not is_instance_valid(node):
			continue
		var offset := Vector3(node.global_position.x - point.x, 0.0, node.global_position.z - point.z)
		var along := offset.dot(heading)
		if along < MIN_STEP_METERS or along > max_meters or along >= best_distance:
			continue
		if (offset - heading * along).length() <= HIT_RADIUS_METERS:
			best = {"node": node}
			best_distance = along
	return best


func _trace() -> void:
	var points := path_points()
	_draw(points)
	var statue_sprite := _statue_sprite()
	if statue_sprite != null:
		var lit := _lit or _done
		statue_sprite.texture = lit_statue_texture if lit and lit_statue_texture != null else (
			_statue_dark_texture
		)
	if _lit and not _done:
		_done = true
		for pillar: MistySustainPillar in sustain_pillars:
			if is_instance_valid(pillar):
				var pulse := _draw_segment(statue.global_position, pillar.global_position)
				if pulse != null:
					pulse.modulate = Color(1, 0.78, 0.4)
					var fade := pulse.create_tween()
					fade.tween_property(pulse, "modulate:a", 0.0, PILLAR_FLASH_SECONDS)
					fade.tween_callback(pulse.queue_free)
				pillar.confirm_activation()
		var manager := get_node_or_null("/root/GameManager")
		if not done_flag.is_empty() and manager != null:
			manager.call("set_story_flag", done_flag)
	if _done:
		for mirror: MistyMirror in mirrors:
			mirror.settle()


func _draw(points: PackedVector3Array) -> void:
	for segment: Sprite3D in _segments:
		segment.queue_free()
	_segments.clear()
	for index in range(points.size() - 1):
		var sprite := _draw_segment(points[index], points[index + 1])
		if sprite != null:
			_segments.append(sprite)


func _draw_segment(world_start: Vector3, world_end: Vector3) -> Sprite3D:
	var start := to_local(world_start)
	var end := to_local(world_end)
	var length := Vector2(end.x - start.x, end.z - start.z).length()
	if beam_texture == null or length <= 0.01:
		return null
	var sprite := Sprite3D.new()
	sprite.texture = beam_texture
	sprite.shaded = false
	sprite.transparent = true
	sprite.pixel_size = BEAM_WIDTH_METERS / beam_texture.get_height()
	sprite.scale.x = length / (beam_texture.get_width() * sprite.pixel_size)
	sprite.position = (start + end) * 0.5 + Vector3.UP * BEAM_HEIGHT_METERS
	sprite.rotation_degrees.x = -90.0
	sprite.rotation.y = -atan2(end.z - start.z, end.x - start.x)
	add_child(sprite)
	return sprite


func _statue_sprite() -> Sprite3D:
	return statue.get_node_or_null("Visual") as Sprite3D if statue != null else null
