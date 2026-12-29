class_name PicoMistyErrands
extends Node
## Pico's word on the two optional errands of Misty Swamp. For the lost crew Foxy can come across
## the skiff first or one of the sailors first, and he circles on her chart what she has not found.
## When a sailor came first, he has one more word once she stands at the skiff.
## For the lanterns of the old town they only wonder who the first one was hung for. He
## flies down as soon as no monster is left in the room she is in. Leaving earlier only puts
## it off to the next quiet room.

const CHECK_SECONDS := 0.5

@export_group("Lost Crew")
@export var crew_boat_first: PackedStringArray
@export var crew_sailor_first: PackedStringArray
@export var crew_boat_later: PackedStringArray
@export_group("Guest Lanterns")
@export var first_lantern: PackedStringArray

var _check_left := CHECK_SECONDS

@onready var _encounter := get_parent()
@onready var _session: Node = get_node("/root/GameManager")


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	if _session.state != _session.State.PLAYING or _encounter.is_busy():
		return
	if _is_crew_talk_due():
		var saw_boat: bool = _session.has_story_flag(LostCrew.PLACE_FLAG)
		if saw_boat:
			_session.set_story_flag(LostCrew.BOAT_HEARD_FLAG)
		_tell(LostCrew.HEARD_FLAG, crew_boat_first if saw_boat else crew_sailor_first)
	elif _is_boat_talk_due():
		_tell(LostCrew.BOAT_HEARD_FLAG, crew_boat_later)
	elif _is_lantern_talk_due():
		_tell(GuestLanterns.HEARD_FLAG, first_lantern)


func _is_crew_talk_due() -> bool:
	if _session.has_story_flag(LostCrew.HEARD_FLAG):
		return false
	if _session.has_story_flag(LostCrew.LAUNCHED_FLAG):
		return false
	return _session.has_story_flag(LostCrew.PLACE_FLAG) or LostCrew.count_found(_session) > 0


func _is_boat_talk_due() -> bool:
	if get_tree().get_first_node_in_group(LostCrew.BOAT_GROUP) == null:
		return false
	if _session.has_story_flag(LostCrew.BOAT_HEARD_FLAG):
		return false
	if LostCrew.has_all(_session) or _session.has_story_flag(LostCrew.LAUNCHED_FLAG):
		return false
	return _session.has_story_flag(LostCrew.PLACE_FLAG)


func _is_lantern_talk_due() -> bool:
	if _session.has_story_flag(GuestLanterns.HEARD_FLAG):
		return false
	return GuestLanterns.count_lit(_session) > 0


func _tell(flag: StringName, lines: PackedStringArray) -> void:
	if MistyMonsters.is_room_quiet(get_tree()):
		_encounter.request_talk(get_tree().current_scene, flag, lines)
