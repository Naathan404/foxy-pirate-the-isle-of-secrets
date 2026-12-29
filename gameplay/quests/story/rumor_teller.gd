extends RefCounted
## Rumors an NPC can pass on: the Tide Pearls, then the Bow and Shotgun blueprints, and in Misty
## Swamp the shards of the Star Lantern.
## A rumor is worth telling once Foxy has seen the Tide
## Gate and has not found that lead on her own; hearing it sets a story flag the quest reads.

## What a stall sells rumors about.
enum Topic { PEARLS, STAR_SHARDS }

const PEARL_QUEST := &"main_pearls"
const SHARD_QUEST := &"misty_star"
## Reading the shrine or the star opens a hunt, and with it the leads Foxy already walked past.
const HUNT_QUESTS: Array[StringName] = [PEARL_QUEST, SHARD_QUEST]
const QUEST_PREFIX := "rumor_"
const HEARD_PREFIX := "rumor_heard_"
## Told in this order: the Tide Pearls, then the blueprints.
const PEARL_NAMES: Array[String] = ["courage", "deep", "wit", "wreckwash", "forge"]
const BLUEPRINT_NAMES: Array[String] = ["bow", "shotgun"]
const NAMES: Array[String] = PEARL_NAMES + BLUEPRINT_NAMES
## Shard rumors keep their own prefixes, so Pico's pearl talk never mistakes one for a pearl.
const SHARD_QUEST_PREFIX := "misty_rumor_"
const SHARD_HEARD_PREFIX := "misty_rumor_heard_"
const SHARD_NAMES: Array[String] = ["mushroom", "stilts", "fields", "tidegrave"]
const HIDDEN := 0
const ACTIVE := 1


## The next rumor to tell, or "" when there is none. `session` is GameManager.
static func next_untold(session: Node, pearls_only := false) -> String:
	var rumors := untold(session, pearls_only)
	return rumors[0] if not rumors.is_empty() else ""


## Rumors still worth telling, in telling order; none until the pearl hunt has begun.
static func untold(session: Node, pearls_only := false) -> Array[String]:
	return _hidden_rumors(session, PEARL_QUEST, QUEST_PREFIX, PEARL_NAMES if pearls_only else NAMES)


## Rumors a stall may charge for. Pearls wait until the free first rumor has been told;
## blueprint rumors are never sold.
static func for_sale(session: Node, topic: Topic) -> Array[String]:
	if topic == Topic.STAR_SHARDS:
		return _hidden_rumors(session, SHARD_QUEST, SHARD_QUEST_PREFIX, SHARD_NAMES)
	if any_heard(session):
		return untold(session, true)
	return []


## The speaker's timeline for a rumor, in `directory`.
static func timeline(directory: String, rumor: String) -> String:
	return directory.path_join("rumor_%s.dtl" % rumor)


## Whether the rumor quest `quest_id` was passed on by an NPC.
static func was_heard(session: Node, quest_id: StringName) -> bool:
	var id := String(quest_id)
	var rumor := id.trim_prefix(SHARD_QUEST_PREFIX).trim_prefix(QUEST_PREFIX)
	return session.has_story_flag(_heard_flag(rumor))


static func mark_heard(session: Node, rumor: String) -> void:
	session.set_story_flag(_heard_flag(rumor))
	session.story_quests.refresh()


## Whether an NPC has passed on any rumor yet.
static func any_heard(session: Node) -> bool:
	for rumor: String in NAMES:
		if session.has_story_flag(StringName(HEARD_PREFIX + rumor)):
			return true
	return false


static func _heard_flag(rumor: String) -> StringName:
	return StringName((SHARD_HEARD_PREFIX if rumor in SHARD_NAMES else HEARD_PREFIX) + rumor)


static func _hidden_rumors(
	session: Node, hunt: StringName, prefix: String, names: Array[String]
) -> Array[String]:
	var rumors: Array[String] = []
	var quests: Node = session.story_quests
	quests.refresh()
	if quests.get_status_of(hunt) != ACTIVE:
		return rumors
	for rumor: String in names:
		if quests.get_status_of(StringName(prefix + rumor)) == HIDDEN:
			rumors.append(rumor)
	return rumors
