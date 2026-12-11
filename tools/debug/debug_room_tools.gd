extends VBoxContainer
## Editor-only room travel, using the chart catalog and the normal progress-carrying transition.

const WORLD_MAP := preload("res://world/world_map/world_map.tres")
const FONTS := preload("res://ui/shared/ui_fonts.gd")
const INPUT_HEIGHT := 32.0

var _biomes: OptionButton
var _rooms: OptionButton
var _teleport: Button
var _details: Label
var _feedback: Label
var _room_data: Array[RoomMapData] = []


func setup(player: Player) -> void:
	name = "RoomTeleportTools"
	add_theme_font_override("font", FONTS.BODY)
	add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "DEBUG_ROOM_TRAVEL"
	add_child(title)
	var reveal_map := Button.new()
	reveal_map.name = "RevealWorldMap"
	reveal_map.text = "DEBUG_REVEAL_WORLD_MAP"
	reveal_map.tooltip_text = "DEBUG_REVEAL_WORLD_MAP_HINT"
	reveal_map.custom_minimum_size.y = INPUT_HEIGHT
	reveal_map.pressed.connect(_reveal_world_map)
	add_child(reveal_map)
	_biomes = _make_picker()
	_biomes.item_selected.connect(_populate_rooms.unbind(1))
	_rooms = _make_picker()
	_rooms.item_selected.connect(_refresh_destination.unbind(1))
	_details = Label.new()
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.add_theme_font_size_override("font_size", 14)
	add_child(_details)
	_teleport = Button.new()
	_teleport.text = "DEBUG_ROOM_TELEPORT"
	_teleport.custom_minimum_size.y = INPUT_HEIGHT
	_teleport.pressed.connect(_travel)
	add_child(_teleport)
	_feedback = Label.new()
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.add_theme_font_size_override("font_size", 14)
	add_child(_feedback)
	var current_biome := WORLD_MAP.find_biome_of_room(player.owner.scene_file_path)
	for biome: BiomeMapData in WORLD_MAP.biomes:
		_biomes.add_item(tr(biome.display_name))
		if biome == current_biome:
			_biomes.select(_biomes.item_count - 1)
	_populate_rooms()
	for index in _room_data.size():
		if _room_data[index].scene_path == player.owner.scene_file_path:
			_rooms.select(index)
	_refresh_destination()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_biomes):
		for index in WORLD_MAP.biomes.size():
			_biomes.set_item_text(index, tr(WORLD_MAP.biomes[index].display_name))
		for index in _room_data.size():
			_rooms.set_item_text(index, _room_caption(_room_data[index]))


func _process(_delta: float) -> void:
	if is_instance_valid(_teleport):
		_teleport.disabled = not _can_travel()


func _make_picker() -> OptionButton:
	var picker := OptionButton.new()
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.custom_minimum_size.y = INPUT_HEIGHT
	add_child(picker)
	return picker


func _populate_rooms() -> void:
	_rooms.clear()
	_room_data.clear()
	var biome: BiomeMapData = WORLD_MAP.biomes[_biomes.selected]
	_room_data.assign(biome.rooms)
	_room_data.sort_custom(
		func(a: RoomMapData, b: RoomMapData) -> bool:
			return a.scene_path.naturalnocasecmp_to(b.scene_path) < 0
	)
	for room in _room_data:
		_rooms.add_item(_room_caption(room))
		_rooms.set_item_tooltip(_rooms.item_count - 1, room.scene_path)
	_rooms.disabled = _room_data.is_empty()
	_refresh_destination()


func _room_caption(room: RoomMapData) -> String:
	var room_id := room.scene_path.get_file().get_basename()
	return room_id if room.display_name.is_empty() else "%s — %s" % [room_id, tr(room.display_name)]


func _refresh_destination() -> void:
	_details.text = (
		_room_data[_rooms.selected].scene_path if _rooms.selected >= 0 else "DEBUG_ROOM_EMPTY"
	)
	_feedback.text = ""
	_teleport.disabled = not _can_travel()


func _can_travel() -> bool:
	var manager := get_node("/root/GameManager")
	var player := manager.player as Player
	return (
		OS.has_feature("editor")
		and OS.is_debug_build()
		and _rooms.selected >= 0
		and manager.state == manager.State.PLAYING
		and not get_tree().paused
		and is_instance_valid(player)
		and not player.dead
		and get_tree().current_scene.scene_file_path != _room_data[_rooms.selected].scene_path
	)


func _reveal_world_map() -> void:
	if not OS.has_feature("editor") or not OS.is_debug_build():
		return
	var manager := get_node("/root/GameManager")
	manager.map_progress.debug_all_rooms_revealed = true
	var player := manager.player as Player
	if is_instance_valid(player):
		var map := player.get_node_or_null("WorldMap") as WorldMap
		if is_instance_valid(map):
			map.refresh_progress()


func _travel() -> void:
	if not _can_travel():
		return
	var manager := get_node("/root/GameManager")
	_clear_opening_state(manager.player as Player)
	if not manager.change_scene(_room_data[_rooms.selected].scene_path):
		_feedback.text = "DEBUG_ROOM_TRAVEL_FAILED"


## The teleport works from the first frame, so it must also leave an unfinished opening
## (tutorial, dialogue, input lock) behind instead of carrying it into the next room.
func _clear_opening_state(player: Player) -> void:
	player.tutorial_active = false
	player.blocked = false
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic != null and dialogic.current_timeline != null:
		dialogic.end_timeline()
