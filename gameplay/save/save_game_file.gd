class_name SaveGameFile
extends RefCounted
## One JSON save slot under user://. A write goes to a temporary file, is read back and
## checked, and only then replaces the slot, so a failed or interrupted write never
## destroys the previous good save.

const TEXT := preload("res://ui/localization/game_text.gd")
const TEMP_SUFFIX := ".tmp"
const JSON_INDENT := "\t"
const SLOT_FILE_PATTERN := "slot_%d.json"
const ROOM_FILE_PREFIX := "room_"

## Absolute user:// path of the slot. Tests point this at their own directory.
var path: String
## Number shown to the player, starting at 1.
var number: int


func _init(slot_path: String, slot_number: int = 1) -> void:
	path = slot_path
	number = slot_number


static func create_slots(directory: String, count: int) -> Array[SaveGameFile]:
	var slots: Array[SaveGameFile] = []
	for index: int in count:
		var slot_number := index + 1
		var slot_path := directory.path_join(SLOT_FILE_PATTERN % slot_number)
		slots.append(SaveGameFile.new(slot_path, slot_number))
	return slots


## Readable place of a room scene, e.g. "Coral Valley · Room 05" or "Castaway Cove".
static func describe_place(scene_path: String) -> String:
	var room := scene_path.get_file().get_basename()
	if not room.begins_with(ROOM_FILE_PREFIX):
		return room.capitalize()
	var area := scene_path.get_base_dir().get_base_dir().get_file()
	return "%s · %s" % [area.capitalize(), room.capitalize()]


## Reads and validates the slot. A valid temporary file left by an interrupted replace is
## promoted first, because the slot itself was already removed at that point.
func read() -> ReadResult:
	_recover_interrupted_write()
	var result := (
		_read_file(path)
		if FileAccess.file_exists(path)
		else ReadResult.failed(ERR_FILE_NOT_FOUND, TEXT.text("GAME_TEXT_0544"))
	)
	result.slot_number = number
	return result


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(_temp_path())


## The payload must already be validated by the caller. Returns OK only after the slot on
## disk holds exactly this payload.
func write(payload: Dictionary) -> Error:
	if payload.is_empty():
		return ERR_INVALID_DATA
	var text := JSON.stringify(payload, JSON_INDENT)
	var directory := path.get_base_dir()
	var dir_error := DirAccess.make_dir_recursive_absolute(directory)
	if dir_error != OK:
		return dir_error

	var temp_path := _temp_path()
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_string(text)
	var write_error := file.get_error()
	file.close()
	if not stored or write_error != OK:
		DirAccess.remove_absolute(temp_path)
		return write_error if write_error != OK else ERR_FILE_CANT_WRITE

	var check := _read_file(temp_path)
	if check.error != OK or check.text != text:
		DirAccess.remove_absolute(temp_path)
		return ERR_FILE_CORRUPT
	# Godot replaces an existing target on rename. If the process dies between removing
	# the old slot and renaming, read() promotes the verified temporary file.
	return DirAccess.rename_absolute(temp_path, path)


## Adds story flags and explored rooms to the stored save and leaves everything else as it was
## at the last rest, including its save time. A missing or unreadable save is not touched.
func add_progress(flags: Array[String], visited_rooms: Array[String]) -> Error:
	var saved := read()
	if saved.error != OK:
		return saved.error
	var world: Dictionary = saved.payload.world
	var added := _append_missing(world.story_flags, flags)
	added += _append_missing(world.visited_rooms, visited_rooms)
	if added == 0:
		return OK
	world.story_flags.sort()
	if not GameSaveSnapshot.validate(saved.payload).is_empty():
		return ERR_INVALID_DATA
	return write(saved.payload)


func delete() -> Error:
	for file_path: String in [path, _temp_path()]:
		if FileAccess.file_exists(file_path):
			var error := DirAccess.remove_absolute(file_path)
			if error != OK:
				return error
	return OK


static func _append_missing(stored: Array, values: Array[String]) -> int:
	var missing := values.filter(func(value: String) -> bool: return not stored.has(value))
	stored.append_array(missing)
	return missing.size()


func _temp_path() -> String:
	return path + TEMP_SUFFIX


func _recover_interrupted_write() -> void:
	var temp_path := _temp_path()
	if FileAccess.file_exists(path) or not FileAccess.file_exists(temp_path):
		return
	if _read_file(temp_path).error == OK:
		DirAccess.rename_absolute(temp_path, path)


func _read_file(file_path: String) -> ReadResult:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return ReadResult.failed(FileAccess.get_open_error(), TEXT.text("GAME_TEXT_0819"))
	var text := file.get_as_text()
	var read_error := file.get_error()
	file.close()
	if read_error != OK and read_error != ERR_FILE_EOF:
		return ReadResult.failed(read_error, TEXT.text("GAME_TEXT_0820"))
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return ReadResult.failed(ERR_PARSE_ERROR, TEXT.text("GAME_TEXT_0821"))
	var payload := json.data as Dictionary
	GameSaveSnapshot.migrate(payload)
	var problem := GameSaveSnapshot.validate(payload)
	if not problem.is_empty():
		var error := (
			ERR_FILE_UNRECOGNIZED
			if GameSaveSnapshot.is_unsupported_version(payload)
			else ERR_INVALID_DATA
		)
		return ReadResult.failed(error, problem)
	var result := ReadResult.new()
	result.payload = payload
	result.text = text
	return result


## Outcome of reading a slot; `message` is shown to the player when `error` is not OK.
class ReadResult:
	extends RefCounted

	var error: Error = OK
	var message: String = ""
	var payload: Dictionary = {}
	var text: String = ""
	var slot_number: int = 1

	static func failed(read_error: Error, read_message: String) -> ReadResult:
		var result := ReadResult.new()
		result.error = read_error
		result.message = read_message
		return result

	func is_empty() -> bool:
		return error == ERR_FILE_NOT_FOUND

	## One line for the main menu, e.g. "Slot 1 · Castaway Cove · 2026-11-23 14:05".
	func describe() -> String:
		if is_empty():
			return TEXT.text("GAME_TEXT_0545")
		if error != OK:
			return TEXT.text("GAME_TEXT_0748") % [slot_number, message]
		return TEXT.text("GAME_TEXT_0749") % [slot_number, place_name(), local_time()]

	## Tells the player which save a campfire Save will replace.
	func describe_for_overwrite() -> String:
		if is_empty():
			return TEXT.text("GAME_TEXT_0698") % slot_number
		if error != OK:
			return TEXT.text("GAME_TEXT_0697") % slot_number
		return TEXT.text("GAME_TEXT_0696") % [slot_number, place_name(), local_time()]

	## Progress at a glance; only for a readable save.
	func describe_progress() -> String:
		return (
			TEXT.text("GAME_TEXT_0406")
			% [
				InventoryMenuFormat.number(float(payload.player.hp)),
				int(payload.world.gold),
				(payload.world.visited_rooms as Array).size(),
			]
		)

	func place_name() -> String:
		return SaveGameFile.describe_place(String(payload.location.scene))

	## Zero for a slot without a readable save.
	func saved_at_unix() -> int:
		return int(payload.get("saved_at_unix", 0))

	func local_time() -> String:
		var bias_seconds := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
		var local := Time.get_datetime_dict_from_unix_time(saved_at_unix() + bias_seconds)
		return (
			"%04d-%02d-%02d %02d:%02d"
			% [local.year, local.month, local.day, local.hour, local.minute]
		)
