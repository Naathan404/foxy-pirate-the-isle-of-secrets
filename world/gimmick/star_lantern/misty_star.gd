class_name MistyStar
extends RefCounted
## The Homeward Star, the goal of Misty Swamp: four shards of a festival lantern, each won in
## one district of the outskirts, set back into the lantern at the gate of the old town. The
## fifth point never fell out. Story flags are the only record of the hunt; the inventory item
## is just what Foxy carries.

## Order of the lantern's points, clockwise from the top.
enum Shard { TIDEGRAVE, FIELDS, MUSHROOM, STILTS }

const FOUND_FLAGS: Array[StringName] = [
	&"misty_star_shard_tidegrave",
	&"misty_star_shard_fields",
	&"misty_star_shard_mushroom",
	&"misty_star_shard_stilts",
]
const SET_FLAGS: Array[StringName] = [
	&"misty_star_set_tidegrave",
	&"misty_star_set_fields",
	&"misty_star_set_mushroom",
	&"misty_star_set_stilts",
]
const COLORS: Array[Color] = [
	Color(0.5, 0.72, 1.0),
	Color(1.0, 0.76, 0.32),
	Color(0.74, 0.48, 1.0),
	Color(0.32, 0.92, 0.8),
]
## Foxy has read the carved chart, so the hunt is in her log.
const CHART_FLAG := &"misty_star_chart_read"
## The star burns and the gate of the old town is open.
const LIT_FLAG := &"misty_star_lantern_lit"


static func is_set(session: Node, shard: int) -> bool:
	return session.has_story_flag(LIT_FLAG) or session.has_story_flag(SET_FLAGS[shard])


static func count_found(session: Node) -> int:
	var is_found := func(flag: StringName) -> bool: return session.has_story_flag(flag)
	return FOUND_FLAGS.filter(is_found).size()


static func has_all(session: Node) -> bool:
	return count_found(session) == FOUND_FLAGS.size()


## Shards Foxy has found but not yet set into the lantern.
static func carried(session: Node) -> Array[int]:
	var shards: Array[int] = []
	for shard in FOUND_FLAGS.size():
		if session.has_story_flag(FOUND_FLAGS[shard]) and not is_set(session, shard):
			shards.append(shard)
	return shards
