class_name MistyBloodVent
extends Node3D
## A vent of the blood lake (Misty rooms 18 and 44). While it flows, its stream (a red MudZone)
## slows anyone wading through and floods the base of its sustain pillar, so hits do not light it.
## Shoving a rock (MistyShoveObject) to rest on the vent plugs it for good: the stream dries and the
## pillar can be lit. Plugged vents stay plugged on later visits (`plugged_flag`).
##
## With `keeps_rock` off (room 44) there are fewer rocks than vents. A rock only holds the blood
## while it rests here and can be rolled on to another vent; plugging a vent also dries the ones it
## `feeds`. Everything stays as it is once `plugged_flag` is set elsewhere (the room's chest).
##
## Shows where its own rock belongs without words: drops of blood fly from the rock to the vent
## while Foxy stands by the rock, and the ring round the vent turns gold when her blow lines up.

signal plugged

## Shown on the pillar while blood floods it. Translation key.
const FLOODED_STATUS := "Blood floods it · Roll a rock into the vent"
const FLOODED_BY_CHAIN_STATUS := "MISTY_44_FLOODED"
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
const CHAIN_FLOW_SECONDS := 1.4
const PLAYER_GROUP := &"player"

@export var stream: MudZone
@export var pillar: MistySustainPillar
## The rock that belongs here, moved onto the vent when the room loads already plugged. With
## `keeps_rock` off it is only the rock the solved room shows here.
@export var rock: MistyShoveObject
@export var plugged_flag: StringName
@export var keeps_rock := true
## Vents this one's blood runs on to: they dry while it is plugged.
@export var feeds: Array[MistyBloodVent] = []
@export_range(0.3, 4.0, 0.05, "suffix:m") var plug_radius_meters: float = 1.4
## Art of the vent once a rock sits in it. Same frame as the open vent on `Mouth`.
@export var plugged_texture: Texture2D

var _plugged := false
var _settled := false
## The vent that `feeds` this one runs dry.
var _is_source_dry := false
## Plugged itself, or its source is dry.
var _dry := false
var _parked_rock: MistyShoveObject
var _open_texture: Texture2D
var _ring: Sprite3D
var _clock := 0.0
var _guide_left := 0.0

@onready var _game_manager := get_node("/root/GameManager")


func _ready() -> void:
	if plugged_flag.is_empty():
		push_error("MistyBloodVent needs a plugged flag.")
		return
	_open_texture = ($Mouth as Sprite3D).texture
	if _game_manager.has_story_flag(plugged_flag):
		_settle()
		return
	if not keeps_rock:
		_game_manager.story_flag_set.connect(_on_story_flag_set)
	_ring = GimmickCue.make_ring(RING_DIAMETER_METERS)
	_ring.position.y = RING_HEIGHT_METERS
	_ring.render_priority = RING_RENDER_PRIORITY
	add_child(_ring)
	if is_instance_valid(pillar):
		pillar.set_doused.call_deferred(true, true, _flooded_status())


func _process(delta: float) -> void:
	if _settled or _plugged or (keeps_rock and not is_instance_valid(rock)):
		return
	_clock += delta
	var wave := 0.5 + 0.5 * sin(_clock * TAU * RING_PULSES_PER_SECOND)
	var color := GimmickCue.STRIKE_COLOR if _is_aimed_at() else BLOOD_COLOR
	_ring.modulate = Color(color, 1.0 - RING_PULSE_ALPHA * wave)
	_guide_left -= delta
	if not keeps_rock:
		_show_chain()
		return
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
	if _settled:
		return
	if _plugged:
		if not _parked_rock.parked:
			_parked_rock = null
			_set_plugged(false)
		return
	for node: Node in get_tree().get_nodes_in_group(MistyShoveObject.GROUP):
		var candidate := node as MistyShoveObject
		if candidate == null or candidate.is_moving() or not candidate.is_risen():
			continue
		if _flat_distance(candidate) > plug_radius_meters:
			continue
		if keeps_rock:
			candidate.lock_at(global_position)
			_game_manager.set_story_flag(plugged_flag)
			_settled = true
		else:
			candidate.park_at(global_position)
			_parked_rock = candidate
		_set_plugged(true)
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


## Whether Foxy's next blow rolls a rock along a line that crosses the vent.
func _is_aimed_at() -> bool:
	if keeps_rock:
		return _is_in_line_of(rock)
	return get_tree().get_nodes_in_group(MistyShoveObject.GROUP).any(_is_in_line_of)


func _is_in_line_of(boulder: MistyShoveObject) -> bool:
	var aim := boulder.aimed_direction()
	var to_vent := (global_position - boulder.global_position).slide(Vector3.UP)
	if aim.is_zero_approx() or aim.dot(to_vent) <= 0.0:
		return false
	return to_vent.slide(aim).length() <= plug_radius_meters


## Blood visibly runs on to the vents this one feeds, so the source can be told from the rest.
func _show_chain() -> void:
	if _dry or feeds.is_empty() or _guide_left > 0.0:
		return
	_guide_left = GUIDE_EVERY_SECONDS
	for vent: MistyBloodVent in feeds:
		GimmickSignal.send(
			get_parent(),
			global_position,
			vent.global_position,
			BLOOD_COLOR,
			GUIDE_TRAVEL_SECONDS,
			CHAIN_FLOW_SECONDS,
			GUIDE_LIFT_METERS
		)


func _on_story_flag_set(flag: StringName) -> void:
	if flag == plugged_flag:
		_settle()


## The room is solved: the rock stays, the blood never comes back.
func _settle() -> void:
	_settled = true
	if _ring != null:
		_ring.visible = false
	if is_instance_valid(rock):
		rock.lock_at(global_position)
		_set_plugged(true)
	else:
		_set_source_dry(true)


func _set_plugged(is_plugged_now: bool) -> void:
	_plugged = is_plugged_now
	if _ring != null:
		_ring.visible = not _plugged
	if plugged_texture != null:
		($Mouth as Sprite3D).texture = plugged_texture if _plugged else _open_texture
	_refresh_flow()
	if _plugged and keeps_rock and is_instance_valid(pillar):
		pillar.confirm_activation()


func _set_source_dry(is_dry: bool) -> void:
	_is_source_dry = is_dry
	_refresh_flow()


func _refresh_flow() -> void:
	_dry = _plugged or _is_source_dry
	($Spurts as CPUParticles3D).emitting = not _dry
	if is_instance_valid(stream):
		stream.enabled = not _dry
	if is_instance_valid(pillar) and not keeps_rock:
		pillar.set_doused(not _dry, true, _flooded_status())
	for vent: MistyBloodVent in feeds:
		vent._set_source_dry(_dry)


func _flooded_status() -> String:
	return FLOODED_STATUS if keeps_rock else FLOODED_BY_CHAIN_STATUS


func _flat_distance(node: Node3D) -> float:
	var offset := node.global_position - global_position
	return Vector2(offset.x, offset.z).length()
