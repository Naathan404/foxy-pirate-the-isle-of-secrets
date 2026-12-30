class_name PicoTalkSpot
extends Marker3D
## Where Pico stands for a talk about something in the room, or while he waits for Foxy.

const GROUP := &"pico_talk_spot"

## What the talk is about. Pico looks at it when he lands and Foxy walks up to it.
@export var subject: Node3D
## Where Foxy stops, from the subject.
@export var foxy_offset := Vector3(1.9, 0.0, 0.9)


func _enter_tree() -> void:
	add_to_group(GROUP)


## The spot of `room`, or null.
static func find_in(room: Node) -> PicoTalkSpot:
	for node in room.get_tree().get_nodes_in_group(GROUP):
		if room.is_ancestor_of(node):
			return node as PicoTalkSpot
	return null


func get_foxy_point() -> Vector3:
	return subject.global_position + foxy_offset
