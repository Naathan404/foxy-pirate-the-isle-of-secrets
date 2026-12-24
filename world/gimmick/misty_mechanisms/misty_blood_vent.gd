class_name MistyBloodVent
extends Node3D
## A vent of the blood lake (Misty room 18). While it flows, its stream (a red MudZone) slows
## anyone wading through and floods the base of its sustain pillar, so hits do not light it.
## Shoving a rock (MistyShoveObject) to rest on the vent plugs it for good: the stream dries
## and the pillar can be lit. Plugged vents stay plugged on later visits (`plugged_flag`).

signal plugged

## Shown on the pillar while blood floods it. Translation key.
const FLOODED_STATUS := "Blood floods it · Roll a rock into the vent"

@export var stream: MudZone
@export var pillar: MistySustainPillar
## The rock that belongs here, moved onto the vent when the room loads already plugged.
@export var rock: MistyShoveObject
@export var plugged_flag: StringName
@export_range(0.3, 4.0, 0.05, "suffix:m") var plug_radius_meters: float = 1.4
## Art of the vent once a rock sits in it. Same frame as the open vent on `Mouth`.
@export var plugged_texture: Texture2D

var _plugged := false

@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	if plugged_flag.is_empty():
		push_error("MistyBloodVent needs a plugged flag.")
		return
	if _game_manager.has_story_flag(plugged_flag):
		if is_instance_valid(rock):
			rock.lock_at(global_position)
		_apply_plugged()
		return
	if is_instance_valid(pillar):
		pillar.set_doused.call_deferred(true, true, FLOODED_STATUS)


func _physics_process(_delta: float) -> void:
	if _plugged:
		return
	for node: Node in get_tree().get_nodes_in_group(MistyShoveObject.GROUP):
		var candidate := node as MistyShoveObject
		if candidate == null or candidate.is_moving() or not candidate.is_risen():
			continue
		var offset := candidate.global_position - global_position
		if Vector2(offset.x, offset.z).length() <= plug_radius_meters:
			candidate.lock_at(global_position)
			_game_manager.set_story_flag(plugged_flag)
			_apply_plugged()
			plugged.emit()
			return


func is_plugged() -> bool:
	return _plugged


func _apply_plugged() -> void:
	_plugged = true
	var mouth := get_node_or_null("Mouth") as Sprite3D
	if mouth != null and plugged_texture != null:
		mouth.texture = plugged_texture
	if is_instance_valid(stream):
		stream.enabled = false
	if is_instance_valid(pillar):
		pillar.set_doused.call_deferred(false)
