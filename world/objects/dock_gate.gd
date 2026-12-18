class_name DockGate
extends StaticBody3D
## One edge where Foxy can step between a deck and something it docks against: a shore, a fixed
## pier or another deck. Closed, it is a wall; it opens only while the other edge is really there.
##
## Place it at the middle of the edge, on the floor, with local +X pointing over the water.
## PlatformWalkways opens and closes it; decks get their four gates from there.

const WALL_HEIGHT_METERS := 6.0
const WALL_FLOOR_OVERLAP_METERS := 0.05
const WALL_THICKNESS_METERS := 0.15
## Two edges this close, facing each other, are one walkway.
const MATING_DISTANCE_METERS := 0.35
const MATING_FACING_DOT := -0.95
## Foxy's body radius plus the wall: closer than this to a closing edge, she is inside the wall.
const CLEARANCE_METERS := 0.68

@export_range(0.5, 20.0, 0.05, "suffix:m") var width_meters: float = 3.45

var _shape := CollisionShape3D.new()


func _ready() -> void:
	collision_layer = CombatLayers.PLAYER_BOUNDARY
	collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(WALL_THICKNESS_METERS, WALL_HEIGHT_METERS, width_meters)
	_shape.shape = box
	_shape.position = Vector3(
		-WALL_THICKNESS_METERS * 0.5, WALL_HEIGHT_METERS * 0.5 - WALL_FLOOR_OVERLAP_METERS, 0.0
	)
	add_child(_shape)


func is_open() -> bool:
	return _shape.disabled


func set_open(open: bool) -> void:
	_shape.disabled = open


func mates_with(other: DockGate) -> bool:
	var offset := other.global_position - global_position
	offset.y = 0.0
	return (
		offset.length() <= MATING_DISTANCE_METERS
		and global_basis.x.normalized().dot(other.global_basis.x.normalized()) <= MATING_FACING_DOT
	)


## Both ends of the edge, in world space.
func get_corners() -> PackedVector3Array:
	var half := global_basis.z.normalized() * width_meters * 0.5
	return PackedVector3Array([global_position - half, global_position + half])


## Moves Foxy fully to the side she is mostly on, so a closing wall never appears inside her.
func clear_threshold(player: Player) -> void:
	var local := global_transform.affine_inverse() * player.global_position
	if absf(local.z) > width_meters * 0.5 + CLEARANCE_METERS or absf(local.x) >= CLEARANCE_METERS:
		return
	local.x = CLEARANCE_METERS if local.x > 0.0 else -CLEARANCE_METERS
	player.global_position = global_transform * local
