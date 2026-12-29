class_name MistyFireflyGuide
extends Node3D
## Golden fireflies that know where something is hidden (Misty rooms 32 and 39). They wait for Foxy
## at the first stop; whenever she catches up they fly to the next one. Left waiting for
## `patience_seconds` they turn back to where they started. At the last stop they gather over the
## hiding place and set `done_flag`, which brings out the chest (MistyRoomReward).

const PLAYER_GROUP := &"player"
const TRAIL_COLOR := Color(1.0, 0.84, 0.4)
const TRAIL_HEIGHT_METERS := 1.2

## Stops from this node's position on, in local metres. The last one is the hiding place.
@export var stops: PackedVector3Array = []
@export_range(1.0, 20.0, 0.1, "suffix:m/s") var fly_speed: float = 9.0
@export_range(0.5, 10.0, 0.1, "suffix:m") var catch_up_meters: float = 3.2
@export_range(1.0, 60.0, 0.5, "suffix:s") var patience_seconds: float = 5.0
@export var done_flag: StringName

var _stop := -1
var _flying := false
var _waited := 0.0
var _home := Vector3.ZERO

@onready var _swarm := $Swarm as FireflySwarm
@onready var _cue := $Swarm/Cue as GimmickCue


func _ready() -> void:
	_home = _swarm.position
	if stops.is_empty() or done_flag.is_empty():
		push_error("MistyFireflyGuide: give it stops and a done flag.")
		set_physics_process(false)
		return
	if get_node("/root/GameManager").has_story_flag(done_flag):
		_swarm.position = stops[stops.size() - 1]
		set_physics_process(false)
		_cue.finish.call_deferred()


func _physics_process(delta: float) -> void:
	if _flying:
		var goal := _home if _stop < 0 else stops[_stop]
		_swarm.position = _swarm.position.move_toward(goal, fly_speed * delta)
		if _swarm.position.is_equal_approx(goal):
			_arrive()
		return
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player == null or player.dead:
		return
	var offset := player.global_position - _swarm.global_position
	if Vector2(offset.x, offset.z).length() <= catch_up_meters:
		_fly_on()
	elif _stop >= 0:
		_waited += delta
		_cue.dial(1.0 - _waited / patience_seconds)
		if _waited >= patience_seconds:
			_turn_back()


func current_stop() -> int:
	return _stop


func _fly_on() -> void:
	_stop += 1
	_flying = true
	_cue.finish()
	_cue.count_use()
	var up := Vector3.UP * TRAIL_HEIGHT_METERS
	var seconds := _swarm.position.distance_to(stops[_stop]) / fly_speed
	GimmickSignal.send(
		self, _swarm.global_position + up, to_global(stops[_stop]) + up, TRAIL_COLOR, seconds
	)


func _turn_back() -> void:
	_stop = -1
	_flying = true
	_cue.finish()


func _arrive() -> void:
	_flying = false
	_waited = 0.0
	if _stop < stops.size() - 1:
		_cue.reset()
		return
	set_physics_process(false)
	get_node("/root/GameManager").set_story_flag(done_flag)
