@tool
class_name MainMenuBackdrop
extends Control
## Plays this title's authored 3.8 bone timelines and weighted PNG meshes in CanvasItem.
## The menu needs no legacy Spine runtime; the original artwork and rig stay untouched.

const RIG := preload("res://ui/main_menu/main_menu_rig.tres")
const REFERENCE_SIZE := Vector2(2560.0, 1440.0)
const HALF := 0.5
const INTRO_CLIP := "intro"
const IDLE_CLIP := "idle"
const BEZIER_STEPS := 10
const BIRD_AUTHORED_TRAVEL_PIXELS := 260.0
const BIRD_ENTRY_TRAVEL_PIXELS := 2800.0
const LAYER_DEPTHS := {
	"layer_far": 0.15,
	"layer_midback": 0.40,
	"layer_mid": 0.65,
	"layer_front": 1.0,
}

@export_range(1.0, 1.2, 0.01) var overscan := 1.06
@export_range(0.0, 80.0, 1.0, "suffix:px") var parallax_pixels := 38.0
@export_range(1.0, 16.0, 0.5) var parallax_smoothing := 5.0
@export_range(0.0, 1.0, 0.05, "suffix:s") var idle_blend_seconds := 0.45
@export var play_intro := true

var _rig: Dictionary
var _bones: Array = []
var _bone_indices: Dictionary[String, int] = {}
var _transforms: Array[Transform2D] = []
var _layers: Array[Dictionary] = []
var _stage: Node2D
var _clock := 0.0
var _intro_seconds := 0.0
var _idle_seconds := 0.0
var _parallax := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_rig = RIG.get_meta("rig")
	_bones = _rig["bones"]
	_transforms.resize(_bones.size())
	for index in _bones.size():
		_bone_indices[_bones[index]["name"]] = index
	_stage = Node2D.new()
	_stage.name = "PaintedLayers"
	add_child(_stage)
	_build_layers()
	_intro_seconds = _clip_duration(INTRO_CLIP)
	_idle_seconds = _clip_duration(IDLE_CLIP)
	resized.connect(_fit_stage)
	_fit_stage()
	_update_pose()


func _process(delta: float) -> void:
	if _stage == null:
		return
	if not Engine.is_editor_hint():
		_clock += delta
		var target := get_local_mouse_position() / size.max(Vector2.ONE) * 2.0 - Vector2.ONE
		target = target.clamp(-Vector2.ONE, Vector2.ONE)
		_parallax = _parallax.lerp(target, 1.0 - exp(-parallax_smoothing * delta))
	_update_pose()


func _fit_stage() -> void:
	var fit := maxf(size.x / REFERENCE_SIZE.x, size.y / REFERENCE_SIZE.y) * overscan
	_stage.position = size * HALF
	# The exported rig uses Y up; texture regions compensate for this reflection.
	_stage.scale = Vector2(fit, -fit)


func _build_layers() -> void:
	var attachments: Dictionary = _rig["skins"][0]["attachments"]
	var textures: Dictionary = RIG.get_meta("textures")
	for slot: Dictionary in _rig["slots"]:
		var slot_name: String = slot["name"]
		var attachment: Dictionary = attachments[slot_name][slot["attachment"]]
		var texture: Texture2D = textures[slot_name]
		if attachment.get("type", "region") == "mesh":
			_add_mesh(slot_name, attachment, texture)
		else:
			var sprite := Sprite2D.new()
			sprite.name = slot_name
			sprite.texture = texture
			_stage.add_child(sprite)
			(
				_layers
				. append(
					{
						"node": sprite,
						"bone": _bone_indices[slot["bone"]],
						"attachment": _attachment_transform(attachment),
					}
				)
			)


func _add_mesh(layer_name: String, attachment: Dictionary, texture: Texture2D) -> void:
	var polygon := Polygon2D.new()
	polygon.name = layer_name
	polygon.texture = texture
	var uvs: Array = attachment["uvs"]
	var uv_points := PackedVector2Array()
	for index in range(0, uvs.size(), 2):
		uv_points.append(Vector2(uvs[index], uvs[index + 1]) * texture.get_size())
	polygon.uv = uv_points
	var triangles: Array = attachment["triangles"]
	var polygons: Array[PackedInt32Array] = []
	for index in range(0, triangles.size(), 3):
		polygons.append(PackedInt32Array(triangles.slice(index, index + 3)))
	polygon.polygons = polygons
	_stage.add_child(polygon)
	# Decode once. Every vertex contains a count followed by bone/x/y/weight groups.
	var encoded: Array = attachment["vertices"]
	var weights: Array[Array] = []
	var cursor := 0
	while cursor < encoded.size():
		var count := int(encoded[cursor])
		cursor += 1
		var influences: Array = []
		for influence in count:
			(
				influences
				. append(
					[
						int(encoded[cursor]),
						Vector2(encoded[cursor + 1], encoded[cursor + 2]),
						float(encoded[cursor + 3]),
					]
				)
			)
			cursor += 4
		weights.append(influences)
	_layers.append({"node": polygon, "weights": weights})


func _attachment_transform(attachment: Dictionary) -> Transform2D:
	var local := Transform2D(
		deg_to_rad(float(attachment.get("rotation", 0.0))),
		Vector2(attachment.get("scaleX", 1.0), attachment.get("scaleY", 1.0)),
		0.0,
		Vector2(attachment.get("x", 0.0), attachment.get("y", 0.0))
	)
	return local * Transform2D(Vector2.RIGHT, Vector2.UP, Vector2.ZERO)


func _update_pose() -> void:
	var intro := play_intro and not Engine.is_editor_hint() and _clock < _intro_seconds
	var idle_time := fposmod(maxf(_clock - _intro_seconds, 0.0), maxf(_idle_seconds, 0.001))
	var blend := 1.0
	if play_intro and not Engine.is_editor_hint() and idle_blend_seconds > 0.0:
		blend = smoothstep(0.0, idle_blend_seconds, _clock - _intro_seconds)
	var clip := INTRO_CLIP if intro else IDLE_CLIP
	var time := _clock if intro else idle_time
	for index in _bones.size():
		var bone: Dictionary = _bones[index]
		var bone_name: String = bone["name"]
		var pose := _sample_bone(clip, bone_name, time)
		if not intro and blend < 1.0:
			pose = _sample_bone(INTRO_CLIP, bone_name, _intro_seconds).lerp(pose, blend)
		var point := Vector2(bone.get("x", 0.0), bone.get("y", 0.0)) + Vector2(pose.x, pose.y)
		if LAYER_DEPTHS.has(bone_name):
			point += Vector2(-_parallax.x, _parallax.y) * parallax_pixels * LAYER_DEPTHS[bone_name]
		var bone_scale := Vector2(bone.get("scaleX", 1.0), bone.get("scaleY", 1.0))
		bone_scale *= _sample_channel(clip, bone_name, time, blend, intro, "scale", Vector2.ONE)
		var shear := Vector2(bone.get("shearX", 0.0), bone.get("shearY", 0.0))
		shear += _sample_channel(clip, bone_name, time, blend, intro, "shear", Vector2.ZERO)
		var angle := float(bone.get("rotation", 0.0)) + pose.z
		var local := Transform2D(
			Vector2.from_angle(deg_to_rad(angle + shear.x)) * bone_scale.x,
			Vector2.from_angle(deg_to_rad(angle + 90.0 + shear.y)) * bone_scale.y,
			point
		)
		var parent_name: String = bone.get("parent", "")
		_transforms[index] = (
			local if parent_name.is_empty() else _transforms[_bone_indices[parent_name]] * local
		)
	for layer: Dictionary in _layers:
		var node: Node2D = layer["node"]
		if layer.has("weights"):
			var vertices := PackedVector2Array()
			for influences: Array in layer["weights"]:
				var vertex := Vector2.ZERO
				for influence: Array in influences:
					vertex += (_transforms[influence[0]] * influence[1]) * influence[2]
				vertices.append(vertex)
			(node as Polygon2D).polygon = vertices
		else:
			node.transform = _transforms[layer["bone"]] * layer["attachment"]


func _sample_bone(clip: String, bone_name: String, time: float) -> Vector3:
	var timelines: Dictionary = _rig["animations"][clip]["bones"].get(bone_name, {})
	var position_xy := _sample(timelines.get("translate", []), time, Vector2.ZERO)
	if clip == INTRO_CLIP and bone_name.begins_with("bird_"):
		# Start beyond the left edge rather than sliding a short distance in the sky.
		position_xy.x *= BIRD_ENTRY_TRAVEL_PIXELS / BIRD_AUTHORED_TRAVEL_PIXELS
	var angle := _sample(timelines.get("rotate", []), time, Vector2.ZERO, true).x
	return Vector3(position_xy.x, position_xy.y, angle)


func _sample_channel(
	clip: String,
	bone_name: String,
	time: float,
	blend: float,
	intro: bool,
	channel: String,
	fallback: Vector2
) -> Vector2:
	var timelines: Dictionary = _rig["animations"][clip]["bones"].get(bone_name, {})
	var result := _sample(timelines.get(channel, []), time, fallback)
	if not intro and blend < 1.0:
		var initial: Dictionary = _rig["animations"][INTRO_CLIP]["bones"].get(bone_name, {})
		result = _sample(initial.get(channel, []), _intro_seconds, fallback).lerp(result, blend)
	return result


func _sample(frames: Array, time: float, fallback: Vector2, angle := false) -> Vector2:
	if frames.is_empty() or time < float(frames[0].get("time", 0.0)):
		return fallback
	var current: Dictionary = frames[0]
	for index in range(1, frames.size()):
		var next: Dictionary = frames[index]
		var end_time := float(next.get("time", 0.0))
		if time < end_time:
			var start_time := float(current.get("time", 0.0))
			var amount := (time - start_time) / maxf(end_time - start_time, 0.001)
			amount = _curve(current, amount)
			var from := _frame_value(current, fallback, angle)
			var to := _frame_value(next, fallback, angle)
			return from.lerp(to, amount)
		current = next
	return _frame_value(current, fallback, angle)


func _frame_value(frame: Dictionary, fallback: Vector2, angle: bool) -> Vector2:
	if angle:
		return Vector2(frame.get("angle", 0.0), 0.0)
	return Vector2(frame.get("x", fallback.x), frame.get("y", fallback.y))


func _curve(frame: Dictionary, amount: float) -> float:
	if not frame.has("curve"):
		return amount
	if frame["curve"] is String:
		return 0.0 if frame["curve"] == "stepped" else amount
	var x1 := float(frame["curve"])
	var y1 := float(frame.get("c2", 0.0))
	var x2 := float(frame.get("c3", 1.0))
	var y2 := float(frame.get("c4", 1.0))
	var low := 0.0
	var high := 1.0
	for iteration in BEZIER_STEPS:
		var midpoint := (low + high) * HALF
		if _bezier(midpoint, x1, x2) < amount:
			low = midpoint
		else:
			high = midpoint
	return _bezier((low + high) * HALF, y1, y2)


func _bezier(time: float, first: float, second: float) -> float:
	var inverse := 1.0 - time
	return (
		3.0 * inverse * inverse * time * first
		+ 3.0 * inverse * time * time * second
		+ time * time * time
	)


func _clip_duration(clip: String) -> float:
	var duration := 0.0
	for timelines: Dictionary in _rig["animations"][clip]["bones"].values():
		for frames: Array in timelines.values():
			for frame: Dictionary in frames:
				duration = maxf(duration, float(frame.get("time", 0.0)))
	return duration
