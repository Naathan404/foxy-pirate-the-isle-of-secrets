@tool
extends RefCounted
## Read saved exit metadata without instantiating destination gameplay nodes.

const ROOM_SCRIPT := "res://world/biomes/base/base_room.gd"
const TRIGGER_SCRIPT := "res://world/components/scene_change_trigger.gd"
const BUILDING_SITE_SCRIPT := "res://gameplay/buildings/building_site.gd"
const RAID_CAMPFIRE_SCRIPT := "res://world/gimmick/raid/raid_campfire.gd"
const TIDE_REVEAL_SCRIPT := "res://world/biomes/coral_valley/boss_arena/tide_seal_reveal.gd"
const REST_POINT_SCRIPT := "res://gameplay/save/campfire_rest_point.gd"
const SILAS_SCRIPT := "res://gameplay/npcs/silas/silas_npc.gd"
const PLAYER_SCRIPT := "res://gameplay/player/player.gd"
const DENSE_FOG_SCRIPT := "res://world/gimmick/fog/dense_fog_zone.gd"
const DIRECTIONS := ["up", "right", "down", "left"]
const PATH_NAMES := ["UpPath", "RightPath", "DownPath", "LeftPath"]
const ALL_EXITS_OPEN := 15
const ROOM_ROLE_PROPERTY := "metadata/room_role"


static func get_exit_ids(scene_path: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var nodes := _read_nodes(scene_path)
	if nodes.is_empty():
		return ids
	# BaseRoom owns its four path IDs and enabled flags; saved child values may
	# still be the defaults from the path scene, so use the room's overrides.
	for path: String in nodes:
		var properties: Dictionary = nodes[path]
		if not _uses_script(properties.get("script"), ROOM_SCRIPT):
			continue
		var flags := int(properties.get("open_exits", ALL_EXITS_OPEN))
		for index in DIRECTIONS.size():
			var child_path := _join(path, "Exits/" + PATH_NAMES[index] + "/SceneChangeTrigger")
			if nodes.has(child_path):
				nodes[child_path]["enabled"] = bool(flags & (1 << index))
				nodes[child_path]["trigger_id"] = properties.get(
					DIRECTIONS[index] + "_trigger_id", DIRECTIONS[index]
				)
	for properties: Dictionary in nodes.values():
		if (
			_uses_script(properties.get("script"), TRIGGER_SCRIPT)
			and properties.get("enabled", true)
		):
			var id := String(properties.get("trigger_id", ""))
			if not id.is_empty():
				ids.append(id)
	ids.sort()
	return ids


## Open exits of a BaseRoom scene as direction index (see DIRECTIONS) -> destination
## scene path. Exits without a destination are left out; non-room scenes return {}.
static func get_room_destinations(scene_path: String) -> Dictionary[int, String]:
	var destinations: Dictionary[int, String] = {}
	var room := _room_properties(_read_nodes(scene_path))
	if room.is_empty():
		return destinations
	var flags := int(room.get("open_exits", ALL_EXITS_OPEN))
	for index in DIRECTIONS.size():
		var destination := String(room.get(DIRECTIONS[index] + "_destination_scene", ""))
		if flags & (1 << index) and not destination.is_empty():
			destinations[index] = destination
	return destinations


## The designer note saved on a room root (Inspector metadata `room_role`), or "".
static func get_room_role(scene_path: String) -> String:
	return String(_room_properties(_read_nodes(scene_path)).get(ROOM_ROLE_PROPERTY, ""))


## Whether a BaseRoom scene grants the safe-room rules (`BaseRoom.safe_room`).
static func is_safe_room(scene_path: String) -> bool:
	return bool(get_room_features(scene_path)["safe_room"])


## Read all chart features together so sync only traverses the packed scene once for them.
static func get_room_features(scene_path: String) -> Dictionary:
	var nodes := _read_nodes(scene_path)
	var silas := _has_script(nodes, SILAS_SCRIPT)
	return {
		"safe_room": bool(_room_properties(nodes).get("safe_room", false)) or silas,
		"has_campfire": _has_script(nodes, REST_POINT_SCRIPT),
		"has_silas": silas,
		"dense_fog": _has_script(nodes, DENSE_FOG_SCRIPT),
	}


static func _has_script(nodes: Dictionary, script_path: String) -> bool:
	for properties: Dictionary in nodes.values():
		if _uses_script(properties.get("script"), script_path):
			return true
	return false


## Read inherited fog nodes without constructing gameplay nodes.
static func has_dense_fog(scene_path: String) -> bool:
	for properties: Dictionary in _read_nodes(scene_path).values():
		if _uses_script(properties.get("script"), DENSE_FOG_SCRIPT):
			return true
	return false


## A valid waystone route has exactly one matching pad in a permanent save room.
static func has_waystone_arrival(scene: PackedScene, flag: StringName) -> bool:
	var nodes: Dictionary = {}
	_collect(scene.get_state(), "", nodes)
	if not _room_properties(nodes).get("safe_room", false) and not _earns_waystone(nodes, flag):
		return false
	var matches := 0
	for properties: Dictionary in nodes.values():
		if not _uses_script(properties.get("script"), BUILDING_SITE_SCRIPT):
			continue
		var building := properties.get("definition") as BuildingDefinition
		if (
			building != null
			and building.flag == flag
			and building.travel_scene == scene.resource_path
		):
			matches += 1
	return matches == 1


## A raid room or boss arena turns safe only at runtime, so its scene names the waystone that
## winning hands over.
static func _earns_waystone(nodes: Dictionary, flag: StringName) -> bool:
	for properties: Dictionary in nodes.values():
		var script: Variant = properties.get("script")
		if not (
			_uses_script(script, RAID_CAMPFIRE_SCRIPT) or _uses_script(script, TIDE_REVEAL_SCRIPT)
		):
			continue
		var building := properties.get("waystone") as BuildingDefinition
		if building != null and building.flag == flag:
			return true
	return false


## Validate a Continue target without constructing nodes whose _init schedules work.
static func validate_save_arrival(scene: PackedScene, rest_point: NodePath) -> Error:
	var nodes: Dictionary = {}
	_collect(scene.get_state(), "", nodes)
	var path := String(rest_point).trim_prefix("./")
	if not _uses_script(nodes.get(path, {}).get("script"), REST_POINT_SCRIPT):
		return ERR_DOES_NOT_EXIST
	for properties: Dictionary in nodes.values():
		if _uses_script(properties.get("script"), PLAYER_SCRIPT):
			return OK
	return ERR_UNCONFIGURED


static func _read_nodes(scene_path: String) -> Dictionary:
	var nodes: Dictionary = {}
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path, "PackedScene"):
		return nodes
	var packed := load(scene_path) as PackedScene
	if packed != null:
		_collect(packed.get_state(), "", nodes)
	return nodes


## Saved properties of the scene root when it is a BaseRoom, merged with its base scenes.
static func _room_properties(nodes: Dictionary) -> Dictionary:
	var root: Dictionary = nodes.get("", {})
	return root if _uses_script(root.get("script"), ROOM_SCRIPT) else {}


static func configure_dropdown(
	property: Dictionary, scene_path: String, selected: StringName
) -> void:
	var choices := PackedStringArray([""])
	for id: String in get_exit_ids(scene_path):
		if not choices.has(id):
			choices.append(id)
	# Preserve stale values so a rename does not silently rewire an existing door.
	if not choices.has(String(selected)):
		choices.append(String(selected))
	property.hint = PROPERTY_HINT_ENUM
	property.hint_string = ",".join(choices)


static func destination_warning(scene_path: String, id: StringName) -> String:
	if scene_path.is_empty():
		return "Choose a Destination Scene."
	if not ResourceLoader.exists(scene_path, "PackedScene"):
		return "Destination Scene does not exist or is not a scene."
	if id.is_empty():
		return "Choose a Destination Trigger Id; leaving it empty uses the scene's default spawn."
	var count := get_exit_ids(scene_path).count(String(id))
	if count == 0:
		return (
			"Destination exit '%s' is missing or disabled. Save the destination scene, then refresh exits."
			% id
		)
	if count > 1:
		return "Destination exit ID '%s' is duplicated. Give each exit a unique ID." % id
	return ""


static func _collect(state: SceneState, prefix: String, nodes: Dictionary) -> void:
	var base := state.get_base_scene_state()
	if base != null:
		_collect(base, prefix, nodes)
	for index in state.get_node_count():
		var path := _join(prefix, String(state.get_node_path(index)))
		var instance := state.get_node_instance(index)
		if instance != null:
			_collect(instance.get_state(), path, nodes)
		if not nodes.has(path):
			nodes[path] = {}
		for property_index in state.get_node_property_count(index):
			nodes[path][String(state.get_node_property_name(index, property_index))] = (
				state.get_node_property_value(index, property_index)
			)


static func _join(prefix: String, path: String) -> String:
	path = path.trim_prefix("./")
	if path == "." or path.is_empty():
		return prefix
	return path if prefix.is_empty() else prefix + "/" + path


static func _uses_script(value: Variant, path: String) -> bool:
	var script := value as Script
	while script != null:
		if script.resource_path == path:
			return true
		script = script.get_base_script()
	return false
