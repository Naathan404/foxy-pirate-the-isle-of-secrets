class_name MistyRaftLine
extends Node3D
## A line of rafts across a lagoon (Misty rooms 12 and 43). Rafts sit one after another along local
## Z, centred on this node. A floating raft carries Foxy; a sunk one is closed by a blocker so
## nobody walks the floor under the water. MistyWinch calls `turn`, which flips the raft of that
## winch and the rafts beside it. Invisible rails keep Foxy from stepping off sideways. Once every
## raft floats they stay up (`done_flag`). The chest waits on the islet from the start, at
## `chest_position`, but opens only once every raft floats.

const RAFT_SURFACE_METERS := 0.05
const SUNK_DEPTH_METERS := 0.18
const SUNK_ALPHA := 0.75
const BLOCKER_HEIGHT_METERS := 4.0
const SINK_SECONDS := 0.4
const RAIL_THICKNESS_METERS := 0.4
## How far past the raft's edge the inner face of a rail stands.
const RAIL_GAP_METERS := 0.2
## Wooden signs with one to five pips: a winch and its raft carry the same one.
const SIGN_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_pip_plaques.png"
)
const SIGN_KINDS := 5
const SIGN_PIXEL_SIZE := 0.0085
const SIGN_HEIGHT_METERS := 0.75
## Rafts that would move glow while Foxy stands at a winch.
const PREVIEW_COLOR := Color(1.0, 0.86, 0.45)
const REWARD_CHEST := preload("res://world/objects/treasure_chest.tscn")

@export var raft_texture: Texture2D
@export var sunken_texture: Texture2D
@export_range(1.0, 5.0, 0.1, "suffix:m") var raft_length: float = 2.6
@export_range(1.0, 5.0, 0.1, "suffix:m") var raft_width: float = 3.0
## Which rafts float when the room loads, from the shore end. Not every start can be solved: with
## five rafts, turning winches 1, 2, 4 and 5 changes nothing, so half of the patterns are dead ends.
@export var floating: Array[bool] = [true, false, true]
@export var done_flag: StringName
@export var chest_position := Vector3.ZERO
@export var chest_gold_range := Vector2i(15, 30)

var _sprites: Array[Sprite3D] = []
var _blockers: Array[CollisionShape3D] = []
var _chest: TreasureChest


func _ready() -> void:
	floating = floating.duplicate()
	var manager := get_node_or_null("/root/GameManager")
	if not done_flag.is_empty() and manager != null and manager.call("has_story_flag", done_flag):
		for index in floating.size():
			floating[index] = true
	for index in floating.size():
		_build_raft(index)
		_show(index, false)
	_build_rails()
	_spawn_chest.call_deferred()


func raft_count() -> int:
	return floating.size()


func all_floating() -> bool:
	return not floating.has(false)


## Flips raft `index` and its neighbours. Refused while Foxy stands on a raft that would sink.
func turn(index: int) -> bool:
	if index < 0 or index >= floating.size() or all_floating():
		return false
	var flipped: Array[int] = []
	for raft in [index - 1, index, index + 1]:
		if raft >= 0 and raft < floating.size():
			flipped.append(raft)
	for raft in flipped:
		if floating[raft] and _player_on(raft):
			return false
	for raft in flipped:
		floating[raft] = not floating[raft]
		_show(raft, true)
	if all_floating() and is_instance_valid(_chest):
		_chest.set_sealed(false)
	if all_floating() and not done_flag.is_empty():
		var manager := get_node_or_null("/root/GameManager")
		if manager != null:
			manager.call("set_story_flag", done_flag)
	return true


## Lights the rafts that winch `index` moves, or none when it is -1.
func preview(index: int) -> void:
	if all_floating():
		index = -1
	for raft in floating.size():
		var tint := PREVIEW_COLOR if index >= 0 and absi(raft - index) <= 1 else Color.WHITE
		_sprites[raft].modulate = Color(tint, _sprites[raft].modulate.a)


static func make_sign(index: int) -> Sprite3D:
	var board := Sprite3D.new()
	board.name = "PipSign"
	board.texture = SIGN_TEXTURE
	board.hframes = SIGN_KINDS
	board.frame = index % SIGN_KINDS
	board.pixel_size = SIGN_PIXEL_SIZE
	board.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	board.shaded = true
	board.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	return board


func _show(index: int, animate: bool) -> void:
	var up := floating[index]
	var sprite := _sprites[index]
	sprite.texture = raft_texture if up else sunken_texture
	var depth := RAFT_SURFACE_METERS if up else RAFT_SURFACE_METERS - SUNK_DEPTH_METERS
	var alpha := 1.0 if up else SUNK_ALPHA
	if animate:
		sprite.modulate = Color(0.56, 0.95, 1.0, sprite.modulate.a)
		var tween := create_tween().set_parallel()
		tween.tween_property(sprite, "modulate", Color(1, 1, 1, alpha), SINK_SECONDS)
		tween.tween_property(sprite, "position:y", depth, SINK_SECONDS)
	else:
		sprite.position.y = depth
		sprite.modulate.a = alpha
	_blockers[index].set_deferred("disabled", up)


func _raft_z(index: int) -> float:
	return (index - (floating.size() - 1) * 0.5) * raft_length


func _player_on(index: int) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var local := to_local(player.global_position)
	return absf(local.x) <= raft_width * 0.5 and absf(local.z - _raft_z(index)) <= raft_length * 0.5


func _build_raft(index: int) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = raft_texture
	sprite.axis = Vector3.AXIS_Y
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = raft_length / raft_texture.get_height()
	sprite.position = Vector3(0.0, RAFT_SURFACE_METERS, _raft_z(index))
	# The art's long side is its height; axis Y lays image up along local -Z.
	sprite.rotation.y = PI
	add_child(sprite)
	_sprites.append(sprite)
	var board := make_sign(index)
	board.position = Vector3(raft_width * 0.5 + 0.3, SIGN_HEIGHT_METERS, _raft_z(index))
	add_child(board)
	var blocker := StaticBody3D.new()
	blocker.collision_layer = CombatLayers.PLAYER_BOUNDARY | CombatLayers.ENEMY_BOUNDARY
	blocker.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(raft_width + 0.6, BLOCKER_HEIGHT_METERS, raft_length)
	shape.shape = box
	shape.position = Vector3(0.0, BLOCKER_HEIGHT_METERS * 0.5, _raft_z(index))
	blocker.add_child(shape)
	add_child(blocker)
	_blockers.append(shape)


## The lagoon floor is solid under the water, so an open side would let Foxy walk around the puzzle.
func _build_rails() -> void:
	var rails := StaticBody3D.new()
	rails.name = "SideRails"
	rails.collision_layer = CombatLayers.PLAYER_BOUNDARY | CombatLayers.ENEMY_BOUNDARY
	rails.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(RAIL_THICKNESS_METERS, BLOCKER_HEIGHT_METERS, raft_length * floating.size())
	var offset := raft_width * 0.5 + RAIL_GAP_METERS + RAIL_THICKNESS_METERS * 0.5
	for side: float in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(side * offset, BLOCKER_HEIGHT_METERS * 0.5, 0.0)
		rails.add_child(shape)
	add_child(rails)


func _spawn_chest() -> void:
	var room: Node = get_parent()
	while room != null and not room is BaseRoom:
		room = room.get_parent()
	if room == null:
		return
	var chest := REWARD_CHEST.instantiate() as TreasureChest
	chest.name = &"RaftChest"
	chest.gold_min = chest_gold_range.x
	chest.gold_max = chest_gold_range.y
	room.add_child(chest)
	chest.global_position = chest_position
	(room as BaseRoom).track_object(chest)
	chest.set_sealed(not all_floating())
	_chest = chest
