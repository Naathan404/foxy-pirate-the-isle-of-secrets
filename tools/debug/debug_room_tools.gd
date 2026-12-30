extends VBoxContainer
## Editor-only room travel, using the chart catalog and the normal progress-carrying transition.

const WORLD_MAP := preload("res://world/world_map/world_map.tres")
const FONTS := preload("res://ui/shared/ui_fonts.gd")
const INPUT_HEIGHT := 32.0
const HUB_SCENE := "res://world/biomes/hub/map/castaway_cove.tscn"
## Same recruitment gates used by the hub NPC scenes; avoid loading NPC visuals in the dock.
const HUB_NPC_FLAGS: Array[StringName] = [
	&"master_tortuga_recruited",
	&"madame_croak_met",
	&"croak_order_done",
	&"croak_met_at_hub",
]

var _biomes: OptionButton
var _summon_npcs: Button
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
	_summon_npcs = Button.new()
	_summon_npcs.name = "SummonHubNpcs"
	_summon_npcs.text = "DEBUG_SUMMON_HUB_NPCS"
	_summon_npcs.tooltip_text = "DEBUG_SUMMON_HUB_NPCS_HINT"
	_summon_npcs.custom_minimum_size.y = INPUT_HEIGHT
	_summon_npcs.pressed.connect(_summon_hub_npcs)
	add_child(_summon_npcs)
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
		_summon_npcs.disabled = not _can_change_room()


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
	return (
		_can_change_room()
		and _rooms.selected >= 0
		and get_tree().current_scene.scene_file_path != _room_data[_rooms.selected].scene_path
	)


func _can_change_room() -> bool:
	var manager := get_node("/root/GameManager")
	var player := manager.player as Player
	return (
		OS.has_feature("editor")
		and OS.is_debug_build()
		and manager.state == manager.State.PLAYING
		and not get_tree().paused
		and is_instance_valid(player)
		and not player.dead
		and not manager.is_room_travel_held()
	)


func _summon_hub_npcs() -> void:
	if not _can_change_room():
		return
	var manager := get_node("/root/GameManager")
	# Re-enter through the normal transition: hub NPCs removed in _ready() must be recreated.
	# Request travel first so a rejected transition cannot change recruitment progress.
	if not manager.change_scene(HUB_SCENE):
		_feedback.text = "DEBUG_ROOM_TRAVEL_FAILED"
		return
	for flag: StringName in HUB_NPC_FLAGS:
		manager.set_story_flag(flag)
	get_node("/root/SilasProgress").mark_met_silas()
	_clear_opening_state(manager.player as Player)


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
