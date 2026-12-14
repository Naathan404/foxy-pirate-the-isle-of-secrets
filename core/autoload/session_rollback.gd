extends RefCounted
## A Continue that fails before replacing the room must keep the live session intact.

var _values: Dictionary
var _quest_board: Dictionary
var _story_quests: Dictionary
var _death_recovery: Dictionary
var _merchant: Dictionary
var _notes: Dictionary
var _exit_progress: Dictionary


func _init(session: Node) -> void:
	_exit_progress = session.unsaved_progress.capture_tracking_state()
	_values = {
		"run_save_slot": session.run_save_slot,
		"gold_wallet": session.gold_wallet,
		"map_progress": session.map_progress,
		"room_states": session.room_states,
		"story_flags": session.story_flags.duplicate(),
		"boss_encounters": session.boss_encounters.duplicate(true),
		"last_world_map_biome_id": session.last_world_map_biome_id,
		"debug_all_charms_granted": session.debug_all_charms_granted,
	}
	_quest_board = session.quest_board.get_save_data().duplicate(true)
	_story_quests = session.story_quests.get_save_data().duplicate(true)
	_death_recovery = session.death_recovery.get_save_data().duplicate(true)
	_merchant = session.get_node("/root/SilasProgress").get_save_data().duplicate(true)
	_notes = session.get_node("/root/NoteProgress").get_save_data().duplicate(true)


func restore(session: Node) -> void:
	session.unsaved_progress.restore_tracking_state(_exit_progress)
	for property: String in _values:
		session.set(property, _values[property])
	session.quest_board.restore(_quest_board)
	session.story_quests.restore(_story_quests)
	session.death_recovery.restore(_death_recovery)
	session.get_node("/root/SilasProgress").apply_save_data(_merchant)
	session.get_node("/root/NoteProgress").apply_save_data(_notes)
