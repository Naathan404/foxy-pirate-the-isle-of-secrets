extends Node
## Watches the run and records which quests have been revealed and finished. Owned by
## GameManager; the record is saved with the run (`world.story_quests`) and kept apart from
## the story flags, which only hold what happened in the game.
##
## It also keeps how Foxy came by each rumor, so the log can say why it is there.
##
## The first check of a run (New Game, or a save from before quests existed) records what is
## already true without announcing it.

signal quest_revealed(quest: StoryQuest)
signal quest_completed(quest: StoryQuest)
## The tally of an unfinished quest went up (another pearl).
signal quest_progressed(quest: StoryQuest)
signal quest_step_completed(quest: StoryQuest, step: QuestStep)
## Anything a quest list shows may have changed.
signal quests_changed
## The record was wiped for a New Game or a load; anything queued about it is stale.
signal quests_reset

enum Status { HIDDEN, ACTIVE, COMPLETED }

const CATALOG: StoryQuestCatalog = preload("res://data/quests/story/story_quests.tres")
## Raids, chests, bosses and blueprints change state without a signal of their own.
const CHECK_SECONDS := 0.5
const QUEST_HUD := preload("res://gameplay/quests/story/quest_hud.gd")
const BOARD_HUD := preload("res://gameplay/quests/board_quest_hud.gd")
const RUMOR_TELLER := preload("res://gameplay/quests/story/rumor_teller.gd")
## How a rumor was come by. The keys are saved with the run.
const SOURCE_SIGHTED := "sighted"
## Foxy had been there before the Tide Gate gave the place a meaning.
const SOURCE_REMEMBERED := "remembered"
const SOURCE_HEARD := "heard"
const SOURCE_FOUND := "found"
## "%s" is the quest's `place`.
const SOURCE_NOTES: Dictionary[String, String] = {
	SOURCE_SIGHTED: "Foxy picked up this trail at %s.",
	SOURCE_REMEMBERED: "Foxy remembers passing %s.",
	SOURCE_HEARD: "Silas told Foxy about it.",
	SOURCE_FOUND: "Foxy got hold of it before hearing of it.",
}

var _elapsed_seconds := 0.0
var _statuses: Dictionary[StringName, Status] = {}
## False until the first check of a run, which records without announcing.
var _synced := false
## The quest the player pinned to the HUD; empty follows the main line.
var _tracked: StringName = &""
## Revealed quests the player has not looked at in the Voyage Log yet.
var _unread: Dictionary[StringName, bool] = {}
## How each rumor was revealed; none for one recorded silently or by an older save.
var _sources: Dictionary[StringName, String] = {}
## Last seen tally of each counting quest, to notice it going up. Not saved.
var _counts: Dictionary[StringName, int] = {}
var _step_states: Dictionary[QuestStep, bool] = {}
## Quests revealed while kept off the objective card; their card opens once it may show them.
## Not saved: after a load the card simply follows them.
var _hud_waiting: Dictionary[StringName, bool] = {}

@onready var _session: Node = get_parent()


func _ready() -> void:
	var hud := QUEST_HUD.new()
	hud.name = "Hud"
	add_child(hud)
	var board_hud := BOARD_HUD.new()
	board_hud.name = "BoardHud"
	add_child(board_hud)


func _process(delta: float) -> void:
	_elapsed_seconds += delta
	if _elapsed_seconds < CHECK_SECONDS:
		return
	_elapsed_seconds = 0.0
	# Mid-transition and in menus the saved Player may not be restored yet.
	if _session.state == _session.State.PLAYING and is_instance_valid(_session.player):
		refresh()


## Records every quest that has become visible or finished since the last check.
func refresh() -> void:
	var announce := _synced
	var merchant := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	var changed := false
	# Rumors that open together with their hunt come from places Foxy already passed.
	var hunt_just_began := false
	# One quest finishing can reveal or finish another, so repeat until nothing moves.
	var moved := true
	while moved:
		moved = false
		for quest: StoryQuest in CATALOG.quests:
			var status := get_status(quest)
			if status == Status.HIDDEN and quest.appears.is_met(_session, merchant):
				_statuses[quest.id] = Status.ACTIVE
				status = Status.ACTIVE
				moved = true
				hunt_just_began = hunt_just_began or quest.id in RUMOR_TELLER.HUNT_QUESTS
				if announce:
					_record_source(quest, hunt_just_began, merchant)
					_unread[quest.id] = true
					if is_on_hud(quest):
						quest_revealed.emit(quest)
					else:
						_hud_waiting[quest.id] = true
			if status == Status.ACTIVE and quest.completes.is_met(_session, merchant):
				_statuses[quest.id] = Status.COMPLETED
				moved = true
				if announce and is_on_hud(quest):
					quest_completed.emit(quest)
		changed = changed or moved
	_announce_waiting_quests()
	changed = _check_tallies(announce) or changed
	changed = _check_steps(announce) or changed
	_synced = true
	if changed:
		quests_changed.emit()


## Whether the objective card may announce and follow `quest`.
func is_on_hud(quest: StoryQuest) -> bool:
	var merchant := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	return quest.shown_on_hud == null or quest.shown_on_hud.is_met(_session, merchant)


func _announce_waiting_quests() -> void:
	for id: StringName in _hud_waiting.keys():
		var quest := CATALOG.find(id)
		if quest == null or get_status(quest) != Status.ACTIVE:
			_hud_waiting.erase(id)
		elif is_on_hud(quest):
			_hud_waiting.erase(id)
			quest_revealed.emit(quest)


func get_status(quest: StoryQuest) -> Status:
	return get_status_of(quest.id)


func get_status_of(id: StringName) -> Status:
	return _statuses.get(id, Status.HIDDEN)


## The quest the HUD follows: the pinned one while it is active, else the main objective.
## Null when there is nothing to follow.
func get_tracked() -> StoryQuest:
	var pinned := CATALOG.find(_tracked)
	if pinned != null and get_status(pinned) == Status.ACTIVE and is_on_hud(pinned):
		return pinned
	for category: StoryQuest.Category in [StoryQuest.Category.MAIN, StoryQuest.Category.SIDE]:
		for quest: StoryQuest in get_quests(category, Status.ACTIVE):
			if is_on_hud(quest):
				return quest
	return null


## Pins an active quest to the HUD; pinning the pinned one lets go of it.
func toggle_tracked(quest: StoryQuest) -> void:
	_tracked = &"" if _tracked == quest.id else quest.id
	quests_changed.emit()


func is_pinned(quest: StoryQuest) -> bool:
	return _tracked == quest.id


func is_unread(quest: StoryQuest) -> bool:
	return _unread.has(quest.id)


func mark_read(quest: StoryQuest) -> void:
	if _unread.erase(quest.id):
		quests_changed.emit()


## Why this rumor is in the log, as a sentence; empty when that was never recorded.
func get_source_note(quest: StoryQuest) -> String:
	var note: String = SOURCE_NOTES.get(_sources.get(quest.id, ""), "")
	return tr(note) % tr(quest.place) if note.contains("%s") else tr(note)


## Forgets the run, for New Game and before a load.
func reset() -> void:
	quests_reset.emit()
	_statuses.clear()
	_tracked = &""
	_unread.clear()
	_sources.clear()
	_counts.clear()
	_step_states.clear()
	_hud_waiting.clear()
	_synced = false
	quests_changed.emit()


func get_save_data() -> Dictionary:
	var revealed: Array[String] = []
	var completed: Array[String] = []
	for id: StringName in _statuses:
		if _statuses[id] == Status.COMPLETED:
			completed.append(String(id))
		else:
			revealed.append(String(id))
	revealed.sort()
	completed.sort()
	var unread: Array[String] = []
	for id: StringName in _unread:
		unread.append(String(id))
	unread.sort()
	var sources := {}
	for id: StringName in _sources:
		sources[String(id)] = _sources[id]
	return {
		"revealed": revealed,
		"completed": completed,
		"tracked": String(_tracked),
		"unread": unread,
		"sources": sources,
	}


## Expects data already checked by GameSaveSnapshot. A save from before quests existed has
## none, and its first check stays silent.
func restore(saved: Dictionary) -> void:
	reset()
	if saved.is_empty():
		return
	for id: Variant in saved.revealed:
		_statuses[StringName(String(id))] = Status.ACTIVE
	for id: Variant in saved.completed:
		_statuses[StringName(String(id))] = Status.COMPLETED
	# Saves from the first quest build have neither of these.
	_tracked = StringName(String(saved.get("tracked", "")))
	for id: Variant in saved.get("unread", []):
		_unread[StringName(String(id))] = true
	var sources: Dictionary = saved.get("sources", {})
	for id: Variant in sources:
		_sources[StringName(String(id))] = String(sources[id])
	_synced = true
	quests_changed.emit()


func get_quests(category: StoryQuest.Category, status: Status) -> Array[StoryQuest]:
	var found: Array[StoryQuest] = []
	for quest: StoryQuest in CATALOG.quests:
		if quest.category == category and get_status(quest) == status:
			found.append(quest)
	return found


## Met and total of a quest's tally; zero total when it has none.
func get_count(quest: StoryQuest) -> Vector2i:
	var merchant := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	var met := 0
	for condition: QuestCondition in quest.counter:
		if condition.is_met(_session, merchant):
			met += 1
	return Vector2i(met, quest.counter.size())


## A finished quest has every step ticked, even one whose fact has since gone away (a
## blueprint no longer waiting once the weapon is forged).
func is_step_done(quest: StoryQuest, step: QuestStep) -> bool:
	if get_status(quest) == Status.COMPLETED:
		return true
	var merchant := get_node_or_null("/root/SilasProgress") as SilasProgressStore
	return step.done != null and step.done.is_met(_session, merchant)


## Whether Foxy has heard enough for `step` to be listed. A step already done always is.
func is_step_known(quest: StoryQuest, step: QuestStep) -> bool:
	if step.known == null or is_step_done(quest, step):
		return true
	return step.known.is_met(_session, get_node_or_null("/root/SilasProgress"))


## Steps whose clue is on the chart right now.
func get_open_clues(quest: StoryQuest) -> Array[QuestStep]:
	var open: Array[QuestStep] = []
	if get_status(quest) != Status.ACTIVE:
		return open
	for step: QuestStep in quest.steps:
		if step.clue_room.is_empty() or is_step_done(quest, step):
			continue
		if is_step_known(quest, step):
			open.append(step)
	return open


## The room "Show on map" goes to; empty when the quest has none.
func get_map_room(quest: StoryQuest) -> String:
	var clues := get_open_clues(quest)
	return quest.map_room if clues.is_empty() else clues[0].clue_room


func _record_source(quest: StoryQuest, hunt_just_began: bool, merchant: SilasProgressStore) -> void:
	if quest.place.is_empty():
		return
	var source := SOURCE_REMEMBERED if hunt_just_began else SOURCE_SIGHTED
	if quest.completes.is_met(_session, merchant):
		source = SOURCE_FOUND
	elif RUMOR_TELLER.was_heard(_session, quest.id):
		source = SOURCE_HEARD
	_sources[quest.id] = source


func _check_tallies(announce: bool) -> bool:
	var rose := false
	for quest: StoryQuest in CATALOG.quests:
		if quest.counter.is_empty():
			continue
		var met := get_count(quest).x
		var before: int = _counts.get(quest.id, -1)
		_counts[quest.id] = met
		if before >= 0 and met > before and get_status(quest) == Status.ACTIVE:
			rose = true
			if announce and is_on_hud(quest):
				quest_progressed.emit(quest)
	return rose


func _check_steps(announce: bool) -> bool:
	var changed := false
	for quest: StoryQuest in CATALOG.quests:
		for step: QuestStep in quest.steps:
			var done := is_step_done(quest, step)
			var before: bool = _step_states.get(step, done)
			_step_states[step] = done
			if done and not before and get_status(quest) == Status.ACTIVE:
				changed = true
				if announce:
					quest_step_completed.emit(quest, step)
	return changed
