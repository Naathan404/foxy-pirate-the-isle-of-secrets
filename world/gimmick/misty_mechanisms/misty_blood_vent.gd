class_name MistyBloodVent
extends Node3D
## A vent of the blood lake (Misty room 18). While it flows, its stream (a red MudZone) slows
## anyone wading through and floods the base of its sustain pillar, so hits do not light it.
## Shoving a rock (MistyShoveObject) to rest on the vent plugs it for good: the stream dries
## and the pillar can be lit. Plugged vents stay plugged on later visits (`plugged_flag`).
##
## Shows where its rock belongs without words: drops of blood fly from the rock to the vent while
## Foxy stands by the rock, and the ring round the vent turns gold when her blow lines up.

signal plugged

## Shown on the pillar while blood floods it. Translation key.
const FLOODED_STATUS := "Blood floods it · Roll a rock into the vent"
const BLOOD_COLOR := Color(1.0, 0.42, 0.3)
const RING_DIAMETER_METERS := 3.0
const RING_HEIGHT_METERS := 0.07
## Above the red mud of the stream, which would paint over anything on the ground.
const RING_RENDER_PRIORITY := 2
const RING_PULSE_ALPHA := 0.45
const RING_PULSES_PER_SECOND := 0.7
const GUIDE_RANGE_METERS := 5.0
const GUIDE_EVERY_SECONDS := 3.2
const GUIDE_TRAVEL_SECONDS := 1.1
const GUIDE_LIFT_METERS := 0.7
const PLAYER_GROUP := &"player"

@export var stream: MudZone
@export var pillar: MistySustainPillar
## The rock that belongs here, moved onto the vent when the room loads already plugged.
@export var rock: MistyShoveObject
@export var plugged_flag: StringName
@export_range(0.3, 4.0, 0.05, "suffix:m") var plug_radius_meters: float = 1.4
## Art of the vent once a rock sits in it. Same frame as the open vent on `Mouth`.
@export var plugged_texture: Texture2D

var _plugged := false
var _ring: Sprite3D
var _clock := 0.0
var _guide_left := 0.0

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
	_ring = GimmickCue.make_ring(RING_DIAMETER_METERS)
	_ring.position.y = RING_HEIGHT_METERS
	_ring.render_priority = RING_RENDER_PRIORITY
	add_child(_ring)
	if is_instance_valid(pillar):
		pillar.set_doused.call_deferred(true, true, FLOODED_STATUS)


func _process(delta: float) -> void:
	if _plugged or not is_instance_valid(rock):
		return
	_clock += delta
	var wave := 0.5 + 0.5 * sin(_clock * TAU * RING_PULSES_PER_SECOND)
	var color := GimmickCue.STRIKE_COLOR if _is_aimed_at() else BLOOD_COLOR
	_ring.modulate = Color(color, 1.0 - RING_PULSE_ALPHA * wave)
	_guide_left -= delta
	if _guide_left > 0.0 or rock.is_moving() or not _is_foxy_by_rock():
		return
	_guide_left = GUIDE_EVERY_SECONDS
	var lift := Vector3.UP * GUIDE_LIFT_METERS
	GimmickSignal.send(
		get_parent(),
		rock.global_position + lift,
		global_position,
		BLOOD_COLOR,
		GUIDE_TRAVEL_SECONDS
	)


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


func _is_foxy_by_rock() -> bool:
	var foxy := get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if foxy == null:
		return false
	var offset := foxy.global_position - rock.global_position
	return Vector2(offset.x, offset.z).length() <= GUIDE_RANGE_METERS


## Whether Foxy's next blow rolls the rock along a line that crosses the vent.
func _is_aimed_at() -> bool:
	var aim := rock.aimed_direction()
	var to_vent := (global_position - rock.global_position).slide(Vector3.UP)
	if aim.is_zero_approx() or aim.dot(to_vent) <= 0.0:
		return false
	return to_vent.slide(aim).length() <= plug_radius_meters


func _apply_plugged() -> void:
	_plugged = true
	if _ring != null:
		_ring.hide()
	var spurts := get_node_or_null("Spurts") as CPUParticles3D
	if spurts != null:
		spurts.emitting = false
	var mouth := get_node_or_null("Mouth") as Sprite3D
	if mouth != null and plugged_texture != null:
		mouth.texture = plugged_texture
	if is_instance_valid(stream):
		stream.enabled = false
	if is_instance_valid(pillar):
		pillar.confirm_activation()
