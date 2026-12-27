class_name GuestLanterns
extends RefCounted
## Story flags of the lanterns one family of the old town hung for a guest who was to come back,
## an optional errand of Misty Swamp. Any order will do; the last one, by the cradle in room 02,
## only takes light once all the others burn.

const LIT_FLAGS: Array[StringName] = [
	&"misty_guest_lantern_meal",
	&"misty_guest_lantern_story",
	&"misty_guest_lantern_farewell",
	&"misty_guest_lantern_boat",
	&"misty_guest_lantern_hanging",
]
## Foxy and Pico have talked about the first one, which opens the quest.
const HEARD_FLAG := &"misty_guest_lantern_pico_heard"
const HOME_FLAG := &"misty_guest_lantern_home"


static func count_lit(session: Node) -> int:
	var is_set := func(flag: StringName) -> bool: return session.has_story_flag(flag)
	return LIT_FLAGS.filter(is_set).size()


static func are_all_lit(session: Node) -> bool:
	return count_lit(session) == LIT_FLAGS.size()
