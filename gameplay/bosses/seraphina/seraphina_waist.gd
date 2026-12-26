@tool
extends RefCounted
## The short stretch of body between the first joint and the tunic. It bends the lying neck up
## into the upright torso. It is only drawn: joints, hits and movement do not know about it.

const RINGS := 7
const FORWARD_METERS := 0.50
const RISE_METERS := 0.80
# How much of the direction of the neck the torso takes over.
const LEAN := 0.65
# A neck that points straight down goes into the ground first, so there is nothing to bend up.
const DIVE_SLOPE := -0.95
const UPRIGHT_SLOPE := -0.50
const HANDLE_METERS := 0.45


static func rings(body: PackedVector3Array) -> PackedVector3Array:
	## From the hem down to just before the first joint.
	var from := body[0]
	var neck := (body[0] - body[1]).normalized()
	var up := torso_up(neck)
	var share := smoothstep(DIVE_SLOPE, UPRIGHT_SLOPE, neck.y)
	var top := from + (neck * FORWARD_METERS + up * RISE_METERS) * share
	var curve := Curve3D.new()
	curve.add_point(top, Vector3.ZERO, -up * HANDLE_METERS * share)
	curve.add_point(from, neck * HANDLE_METERS * share)
	var points := PackedVector3Array()
	for i: int in range(RINGS):
		points.append(curve.sample(0, float(i) / float(RINGS)))
	return points


static func torso_up(neck: Vector3) -> Vector3:
	return (Vector3.UP + neck * LEAN).normalized()
