@tool
class_name RoomMapData
extends Resource
## One room on the world map. Exits, safety, campfires and fog follow the room scene via
## WorldMapSync; placement, footprint, caption, hidden flag and marker survive normal sync.

enum Direction { UP, RIGHT, DOWN, LEFT }
enum Marker { NONE, CHECKPOINT, NPC, BLACK_MARKET, BOSS }

const DIRECTION_OFFSETS: Dictionary[Direction, Vector2i] = {
	Direction.UP: Vector2i.UP,
	Direction.RIGHT: Vector2i.RIGHT,
	Direction.DOWN: Vector2i.DOWN,
	Direction.LEFT: Vector2i.LEFT,
}

@export_file("*.tscn") var scene_path: String = ""
## Grid position inside the biome; x grows right, y grows down.
@export var cell: Vector2i = Vector2i.ZERO
## Authored footprint in grid cells; ordinary combat rooms keep the default square.
@export var display_size: Vector2 = Vector2.ONE
## Optional chart caption, used for the hub's named central area and small branches.
@export var display_name: String = ""
## Optional override; otherwise uses the biome's room pool, then its world illustration.
@export var map_texture: Texture2D
## Hidden rooms are not drawn at all until the player has entered them.
@export var hidden: bool = false
@export var marker: Marker = Marker.NONE
## Gameplay safety, including Silas rooms. A safe room need not contain a campfire.
@export var safe_room: bool = false
## Synced from actual CampfireRestPoint nodes; only these rooms show a fire badge.
@export var has_campfire: bool = false
## Synced from DenseFogZone nodes; a light mist covers the explored room illustration.
@export var dense_fog: bool = false
## Authored, kept by sync: story flag that turns this room into a rest point during a run (a
## campfire earned by a raid). Empty for rooms that never change.
@export var safe_after_flag: StringName = &""
## Open exits of the scene: direction -> destination scene path.
@export var exits: Dictionary[Direction, String] = {}


static func offset_of(direction: Direction) -> Vector2i:
	return DIRECTION_OFFSETS[direction]
