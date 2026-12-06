extends Node3D

const PROP_SCENES: Array[PackedScene] = [
	preload("res://world/biomes/coral_valley/objects/shell.tscn"),
	preload("res://world/biomes/coral_valley/objects/stone.tscn"),
	preload("res://world/biomes/coral_valley/objects/octopus.tscn"),
]

const CORAL_SCENES: Array[PackedScene] = [
	preload("res://world/biomes/coral_valley/objects/beach_coral_orange.tscn"),
	preload("res://world/biomes/coral_valley/objects/beach_coral_pink.tscn"),
	preload("res://world/biomes/coral_valley/objects/beach_coral_turquoise.tscn"),
	preload("res://world/biomes/coral_valley/objects/beach_coral_gum_pastel.tscn"),
	preload("res://world/biomes/coral_valley/objects/beach_coral_pipe_cyan.tscn"),
	preload("res://world/biomes/coral_valley/objects/beach_coral_reel_cyan.tscn"),
]

const CORAL_SCENE_PREFIX := "res://world/biomes/coral_valley/objects/beach_coral_"
## Room two props need on the tilted camera so one crown does not cover the other: side by side,
## or this far apart up and down the screen.
const CROWN_CLEARANCE_METERS := Vector2(3.0, 2.4)
const CAMERA_PITCH_RADIANS := deg_to_rad(40.0)

@export var spawn_positions: PackedVector3Array
@export var fixed_spawn_count := 0
@export var prop_scenes: Array[PackedScene] = PROP_SCENES.duplicate()
@export var include_coral: bool = false
# //NLVP sửa: Cho phép cấu hình nhóm chỉ sinh 1–3 vật thể.
@export_range(1, 64, 1) var min_spawn_count := 3
@export_range(1, 64, 1) var max_spawn_count := 6
## Spawned destructible props also take damage from enemy and boss attacks.
@export var props_receive_enemy_attacks := false


## Spawns use the room's cycle seed: the same props and enemies appear whenever the room is
## re-entered, and a new mix appears after the next campfire rest or death. Spawned children
## get stable names, so the room can remember which of them were killed or broken.
func _ready() -> void:
	var scenes := prop_scenes.filter(func(scene: PackedScene) -> bool: return scene != null)
	if include_coral:
		scenes.append_array(CORAL_SCENES)
	if scenes.is_empty():
		return
	var random := BaseRoom.create_random(self)
	var positions := Array(spawn_positions)
	_shuffle(positions, random)
	var count := (
		fixed_spawn_count
		if fixed_spawn_count > 0
		else random.randi_range(min_spawn_count, maxi(min_spawn_count, max_spawn_count))
	)
	var standing := _standing_props()
	for index in mini(count, positions.size()):
		var scene: PackedScene = scenes[random.randi_range(0, scenes.size() - 1)]
		var prop := scene.instantiate() as Node3D
		prop.position = _take_position(positions, prop, standing)
		if prop is DestructibleProp:
			standing.append([to_global(prop.position), _is_coral(prop)])
		if props_receive_enemy_attacks and "receives_enemy_attacks" in prop:
			prop.set("receives_enemy_attacks", true)
		add_child(prop, true)


## The first shuffled candidate whose crown stays clear. When none is, the next one is used
## anyway: the room keeps the number of props it was designed with.
func _take_position(positions: Array, prop: Node3D, standing: Array) -> Vector3:
	var chosen := 0
	if prop is DestructibleProp:
		for index in positions.size():
			if not _covers_coral(to_global(positions[index]), _is_coral(prop), standing):
				chosen = index
				break
	return positions.pop_at(chosen)


## Hand-placed and already spawned props of this room, as [world position, is coral].
func _standing_props() -> Array:
	var standing: Array = []
	var room := get_parent()
	if room == null:
		return standing
	for node: Node in room.find_children("*", "Node3D", true, false):
		if node is DestructibleProp and not node.is_queued_for_deletion():
			standing.append([(node as Node3D).global_position, _is_coral(node)])
	return standing


## Only pairs with a coral in them matter; other props may crowd each other.
func _covers_coral(at: Vector3, coral: bool, standing: Array) -> bool:
	for entry: Array in standing:
		if not coral and not bool(entry[1]):
			continue
		var offset: Vector3 = at - (entry[0] as Vector3)
		var screen_rise := (
			offset.y * cos(CAMERA_PITCH_RADIANS) - offset.z * sin(CAMERA_PITCH_RADIANS)
		)
		if (
			absf(offset.x) < CROWN_CLEARANCE_METERS.x
			and absf(screen_rise) < CROWN_CLEARANCE_METERS.y
		):
			return true
	return false


func _is_coral(node: Node) -> bool:
	return node.scene_file_path.begins_with(CORAL_SCENE_PREFIX)


## Fisher-Yates with the seeded source; Array.shuffle() would use the global generator.
func _shuffle(values: Array, random: RandomNumberGenerator) -> void:
	for index in range(values.size() - 1, 0, -1):
		var other := random.randi_range(0, index)
		var held: Variant = values[index]
		values[index] = values[other]
		values[other] = held
