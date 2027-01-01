class_name MistyBoneFall
extends RefCounted
## Lets a skeleton fall to pieces: every limb comes loose, drops, bounces and comes to rest on its
## own. Moves the bones of the Spine artwork itself, in its own units with y pointing down.

## Loose pieces by bone name without the view prefix; every other bone goes with the one it hangs
## from. Each has [height of its middle above the ground at rest, turn at rest in degrees].
const PIECES: Dictionary[String, Vector2] = {
	"torso": Vector2(95.0, 75.0),
	"legA": Vector2(45.0, 95.0),
	"legB": Vector2(45.0, 85.0),
	"armF_up": Vector2(40.0, 70.0),
	"armF_low": Vector2(45.0, 60.0),
	"armG_up": Vector2(40.0, 80.0),
	"armG_low": Vector2(40.0, 50.0),
	"gun": Vector2(110.0, 20.0),
	"head": Vector2(170.0, 38.0),
	"hat": Vector2(120.0, 14.0),
}
const PREFIX_LENGTH := 2
## The middle of a piece from its bone, in the axes of the artwork (y points up).
const MIDDLES: Dictionary[String, Vector2] = {
	"torso": Vector2(0.0, 120.0),
	"legA": Vector2(0.0, -110.0),
	"legB": Vector2(0.0, -110.0),
	"armF_up": Vector2(40.0, -60.0),
	"armF_low": Vector2(60.0, -80.0),
	"armG_up": Vector2(-50.0, -70.0),
	"armG_low": Vector2(80.0, -30.0),
	"gun": Vector2(80.0, 20.0),
	"head": Vector2(0.0, 140.0),
	"hat": Vector2(0.0, 110.0),
}
const GRAVITY := 8200.0
const PUSH_RANGE := Vector2(250.0, 950.0)
const SCATTER := 850.0
const HOP_RANGE := Vector2(400.0, 1600.0)
const BOUNCE := 0.36
const GRIP := 0.55
const LEAST_BOUNCE := 220.0
const SETTLE_RESPONSE := 14.0
## Pieces do not all lie on one line.
const DEPTH_RANGE := 60.0
const MAX_STEP_SECONDS := 1.0 / 60.0


class Piece:
	var at := Vector2.ZERO
	var start := Vector2.ZERO
	var speed := Vector2.ZERO
	var angle := 0.0
	var spin := 0.0
	var rest_angle := 0.0
	var floor_y := 0.0
	var landed := false


## How a bone stood when everything came loose: its place and its two axes.
class BonePose:
	var pose: Object
	var piece: Piece
	var at := Vector2.ZERO
	var axis_x := Vector2.ZERO
	var axis_y := Vector2.ZERO


var _pieces: Dictionary[String, Piece] = {}
var _bones: Array[BonePose] = []


## `push` is the way the last blow drives the pieces, from -1 (left) to 1 in the artwork's space.
func _init(skeleton: Object, prefix: String, push: float) -> void:
	for bone: Object in skeleton.get_bones():
		var piece_name := _find_piece(bone, prefix)
		if piece_name.is_empty():
			continue
		var record := BonePose.new()
		record.pose = bone.get_applied_pose()
		record.at = Vector2(record.pose.get_world_x(), record.pose.get_world_y())
		record.axis_x = Vector2(record.pose.get_a(), record.pose.get_c())
		record.axis_y = Vector2(record.pose.get_b(), record.pose.get_d())
		# Parents come first, so the bone a piece is named after opens it.
		if not _pieces.has(piece_name):
			_pieces[piece_name] = _loosen(piece_name, record.at, push)
		record.piece = _pieces[piece_name]
		_bones.append(record)


func advance(delta: float) -> void:
	while delta > 0.0:
		var step := minf(delta, MAX_STEP_SECONDS)
		delta -= step
		for piece: Piece in _pieces.values():
			_move(piece, step)


## Runs after the clip has posed the bones and before the artwork is drawn.
func apply() -> void:
	for bone in _bones:
		var piece := bone.piece
		var at := piece.at + (bone.at - piece.start).rotated(piece.angle)
		var axis_x := bone.axis_x.rotated(piece.angle)
		var axis_y := bone.axis_y.rotated(piece.angle)
		bone.pose.set_world_x(at.x)
		bone.pose.set_world_y(at.y)
		bone.pose.set_a(axis_x.x)
		bone.pose.set_c(axis_x.y)
		bone.pose.set_b(axis_y.x)
		bone.pose.set_d(axis_y.y)


func _find_piece(bone: Object, prefix: String) -> String:
	while bone != null:
		var bone_name: String = bone.get_data().get_bone_name()
		if not bone_name.begins_with(prefix):
			return ""
		var short_name := bone_name.substr(PREFIX_LENGTH)
		if PIECES.has(short_name):
			return short_name
		bone = bone.get_parent()
	return ""


func _loosen(piece_name: String, bone_at: Vector2, push: float) -> Piece:
	var piece := Piece.new()
	var middle := MIDDLES[piece_name]
	piece.start = bone_at + Vector2(middle.x, -middle.y)
	piece.at = piece.start
	piece.floor_y = -PIECES[piece_name].x - randf() * DEPTH_RANGE
	piece.speed.x = push * randf_range(PUSH_RANGE.x, PUSH_RANGE.y)
	piece.speed.x += randf_range(-SCATTER, SCATTER)
	# What sits higher up is thrown higher: the blow lands there.
	piece.speed.y = -randf_range(HOP_RANGE.x, HOP_RANGE.y)
	var side := signf(piece.speed.x)
	piece.rest_angle = deg_to_rad(PIECES[piece_name].y * randf_range(0.8, 1.2)) * side
	# Turns just far enough to touch down lying the way it stays.
	var drop := maxf(0.0, piece.floor_y - piece.at.y)
	var air_seconds := (
		(-piece.speed.y + sqrt(piece.speed.y * piece.speed.y + 2.0 * GRAVITY * drop)) / GRAVITY
	)
	piece.spin = piece.rest_angle / maxf(0.1, air_seconds)
	return piece


func _move(piece: Piece, delta: float) -> void:
	piece.speed.y += GRAVITY * delta
	piece.at += piece.speed * delta
	if piece.landed:
		piece.angle = lerp_angle(piece.angle, piece.rest_angle, 1.0 - exp(-SETTLE_RESPONSE * delta))
	piece.angle += piece.spin * delta
	if piece.at.y < piece.floor_y:
		return
	piece.at.y = piece.floor_y
	piece.landed = true
	var is_resting := piece.speed.y < LEAST_BOUNCE
	piece.speed.y = 0.0 if is_resting else -piece.speed.y * BOUNCE
	piece.speed.x *= GRIP
	piece.spin *= 0.0 if is_resting else -BOUNCE
