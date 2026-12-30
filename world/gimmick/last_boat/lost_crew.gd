class_name LostCrew
extends RefCounted
## Story flags of the three drowned sailors on the outskirts of Misty Swamp, an optional errand.
## Finding each of them sends them back to their skiff in room 11, which they then haul out
## together (LastBoat).

enum Member { HAT, BANDANA, TRICORNE }

## Foxy has come across the skiff.
const PLACE_FLAG := &"misty_crew_boat_seen"
## Pico has told her about the errand (PicoMistyErrands), which opens the quest.
const HEARD_FLAG := &"misty_crew_pico_heard"
## Pico has seen her stand at the skiff, right away or after a sailor.
const BOAT_HEARD_FLAG := &"misty_crew_boat_pico_heard"
const BOAT_GROUP := &"lost_crew_skiff"
const FOUND_FLAGS: Array[StringName] = [
	&"misty_crew_found_hat",
	&"misty_crew_found_bandana",
	&"misty_crew_found_tricorne",
]
const LAUNCHED_FLAG := &"misty_crew_launched"


static func is_found(session: Node, member: Member) -> bool:
	return session.has_story_flag(FOUND_FLAGS[member])


## Whether she knows where the lost sailors belong.
static func is_place_known(session: Node) -> bool:
	return session.has_story_flag(PLACE_FLAG) or session.has_story_flag(HEARD_FLAG)


static func count_found(session: Node) -> int:
	return FOUND_FLAGS.filter(session.has_story_flag).size()


static func has_all(session: Node) -> bool:
	return count_found(session) == FOUND_FLAGS.size()
