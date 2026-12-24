class_name MistyFloodPlot
extends Node3D
## One field plot of the sluice puzzle (Misty room 15). While flooded the plot is mud (a MudZone
## built from `circles`: slow, no dash) and its Sustain pillars cannot be lit; a pillar already
## burning when the water comes keeps burning down. MistySluiceGate moves the water.

signal flooded_changed(flooded: bool)

const MUD_SCENE := preload("res://world/gimmick/mud/mud_zone.tscn")
## Shown on a pillar under the water. Translation key.
const FLOODED_STATUS := "Flooded · Hit a sluice gate to move the water"

## Mud pools in this node's space: x, z and radius in metres.
@export var circles := PackedVector3Array()
@export var pillars: Array[MistySustainPillar] = []
@export var flooded := false

var water_in_motion := false
var _mud: Node3D


func _ready() -> void:
	_mud = MUD_SCENE.instantiate() as Node3D
	_mud.set("size", Vector2(2.0, 2.0))
	_mud.set("extra_circles", circles)
	add_child(_mud)
	set_flooded.call_deferred(flooded)


## Every pillar here stays lit for good, so the water no longer matters.
func is_settled() -> bool:
	return pillars.all(
		func(pillar: MistySustainPillar) -> bool:
			return not is_instance_valid(pillar) or pillar.is_settled()
	)


func set_flooded(value: bool) -> void:
	flooded = value
	_mud.set("enabled", value)
	for pillar: MistySustainPillar in pillars:
		if is_instance_valid(pillar):
			pillar.set_doused(value, false, FLOODED_STATUS)
	flooded_changed.emit(value)
