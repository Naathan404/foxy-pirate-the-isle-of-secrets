extends RefCounted
## Rumors an NPC can pass on: the Tide Pearls, then the Bow and Shotgun blueprints.
## A rumor is worth telling once Foxy has seen the Tide
## Gate and has not found that lead on her own; hearing it sets a story flag the quest reads.

const PEARL_QUEST := &"main_pearls"
const QUEST_PREFIX := "rumor_"
const HEARD_PREFIX := "rumor_heard_"
## Told in this order: the Tide Pearls, then the blueprints.
const PEARL_NAMES: Array[String] = ["courage", "deep", "wit", "wreckwash", "forge"]
const BLUEPRINT_NAMES: Array[String] = ["bow", "shotgun"]
const NAMES: Array[String] = PEARL_NAMES + BLUEPRINT_NAMES
const HIDDEN := 0
const ACTIVE := 1


## The next rumor to tell, or "" when there is none. `session` is GameManager.
static func next_untold(session: Node, pearls_only := false) -> String:
	var rumors := untold(session, pearls_only)
	return rumors[0] if not rumors.is_empty() else ""


## Rumors still worth telling, in telling order; none until the pearl hunt has begun.
static func untold(session: Node, pearls_only := false) -> Array[String]:
	var rumors: Array[String] = []
	var quests: Node = session.story_quests
	quests.refresh()
	if quests.get_status_of(PEARL_QUEST) != ACTIVE:
		return rumors
	for rumor: String in PEARL_NAMES if pearls_only else NAMES:
		if quests.get_status_of(StringName(QUEST_PREFIX + rumor)) == HIDDEN:
			rumors.append(rumor)
	return rumors


## The speaker's timeline for a rumor, in `directory`.
static func timeline(directory: String, rumor: String) -> String:
	return directory.path_join("rumor_%s.dtl" % rumor)


## Whether the rumor quest `quest_id` was passed on by an NPC.
static func was_heard(session: Node, quest_id: StringName) -> bool:
	var rumor := String(quest_id).trim_prefix(QUEST_PREFIX)
	return session.has_story_flag(StringName(HEARD_PREFIX + rumor))


static func mark_heard(session: Node, rumor: String) -> void:
	session.set_story_flag(StringName(HEARD_PREFIX + rumor))
	session.story_quests.refresh()


## Whether an NPC has passed on any rumor yet.
static func any_heard(session: Node) -> bool:
	for rumor: String in NAMES:
		if session.has_story_flag(StringName(HEARD_PREFIX + rumor)):
			return true
	return false
