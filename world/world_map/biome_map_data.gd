@tool
class_name BiomeMapData
extends Resource
## One biome on the world map. Its rooms are the scenes in
## `res://world/biomes/<biome_id>/map/`, kept in sync by WorldMapSync.

enum Status { UNCHARTED, LOCKED, UNEXPLORED, EXPLORED }

## Must match the biome folder name under the world map's biomes root.
@export var biome_id: StringName = &""
@export var display_name: String = ""
## Painted miniature on the world layer; also the fallback for room illustrations.
@export var map_texture: Texture2D
## Optional shared room icons. Scene-path hashing keeps each room's random choice stable.
@export var room_textures: Array[Texture2D] = []
## Scale shared room art to suit the biome's grid spacing; includes the hover footprint.
@export_range(0.5, 3.0, 0.05) var room_art_scale: float = 2.2
## Subtle hover growth keeps densely spaced room silhouettes apart.
@export_range(1.0, 1.3, 0.01) var room_hover_scale: float = 1.14
## Thin links let the painted room landmarks remain the focus in dense regions.
@export_range(0.25, 1.5, 0.05) var room_pier_width_scale: float = 1.0
## Position on the world layer; the hub sits at (0, 0).
@export var world_cell: Vector2i = Vector2i.ZERO
@export var accent: Color = Color(0.77, 0.61, 0.53)
## Story flag that opens this biome on the map; empty means always open.
@export var unlock_flag: StringName = &""
@export var rooms: Array[RoomMapData] = []


func get_room_texture(room: RoomMapData) -> Texture2D:
	if room.map_texture != null:
		return room.map_texture
	if not room_textures.is_empty():
		return room_textures[posmod(room.scene_path.hash(), room_textures.size())]
	return map_texture


func find_room(scene_path: String) -> RoomMapData:
	for room: RoomMapData in rooms:
		if room.scene_path == scene_path:
			return room
	return null


func get_status(progress: MapProgress, unlocked: bool) -> Status:
	if rooms.is_empty():
		return Status.UNCHARTED
	if not unlocked:
		return Status.LOCKED
	return Status.EXPLORED if count_visited(progress) > 0 else Status.UNEXPLORED


func count_visited(progress: MapProgress) -> int:
	var count := 0
	for room: RoomMapData in rooms:
		if progress.has_visited(room.scene_path):
			count += 1
	return count


## Rooms the player can know about: hidden rooms count only once entered.
func count_known(progress: MapProgress) -> int:
	var count := 0
	for room: RoomMapData in rooms:
		if not room.hidden or progress.has_visited(room.scene_path):
			count += 1
	return count
