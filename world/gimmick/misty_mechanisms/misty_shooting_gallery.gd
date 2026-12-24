class_name MistyShootingGallery
extends Node3D
## The lantern game of the festival street (Misty room 36). Interact at the stall to start a
## round of `round_seconds`: paper lanterns pop up at `spots` (world points), `lanterns_at_once`
## at a time, and hang there `lantern_up_seconds`. A hit from Foxy (blade or arrow) lights a
## lantern and sends it up. Light `goal` of them in time and a chest appears at
## `chest_position`, once for good (`won_flag`). Enemies keep walking the street and may stand
## in the way; hits on them do not count. A lost round can be played again at once.

signal round_finished(won: bool)

const REWARD_CHEST := preload("res://world/objects/treasure_chest.tscn")
const LANTERN_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_paper_lantern.png"
)
const LIT_TEXTURE := preload(
	"res://assets/sprites/biomes/misty_swamp/props/district/misty_paper_lantern_lit.png"
)
## Same scale and foot offset as the paper lanterns of room 35.
const LANTERN_PIXEL_SIZE := 0.010701
const LANTERN_OFFSET_Y := 112.0
const POP_SECONDS := 0.25
const RISE_METERS := 3.0
const RISE_SECONDS := 1.2
const HURT_BOX_SIZE := Vector3(1.1, 2.4, 1.1)
const NOTE_HEIGHT_METERS := 2.8
const NOTE_FONT_SIZE := 48
const NOTE_PIXEL_SIZE := 0.012
const NOTE_OUTLINE_SIZE := 10
const RESULT_SECONDS := 3.0
## Translation keys.
const PROMPT_PLAY := "Play the lantern game"
const PROMPT_AGAIN := "Play again"
const PROGRESS_TEXT := "Lanterns %d/%d · %d s left"
const WON_TEXT := "All lit! A chest has appeared"
const WON_AGAIN_TEXT := "All lit again!"
const LOST_TEXT := "Out of time · Try again at the stall"

@export var spots := PackedVector3Array()
@export_range(5.0, 60.0, 1.0, "suffix:s") var round_seconds: float = 20.0
@export_range(1, 40) var goal: int = 12
@export_range(0.5, 5.0, 0.1, "suffix:s") var lantern_up_seconds: float = 2.2
@export_range(1, 6) var lanterns_at_once: int = 2
@export var chest_position := Vector3.ZERO
@export var chest_gold_range := Vector2i(15, 30)
@export var won_flag: StringName

var hits := 0
var playing := false
var _won := false
var _time_left := 0.0
var _player: Player
var _note: Label3D
## The result of the last round, fading out.
var _result_note: Label3D
## Spot index of every lantern hanging now.
var _up: Dictionary = {}
var _last_spot := -1

@onready var _area: Node = $InteractionArea


func _ready() -> void:
	var manager := get_node_or_null("/root/GameManager")
	_won = not won_flag.is_empty() and manager != null and manager.call("has_story_flag", won_flag)
	if _won:
		_spawn_chest.call_deferred()
	_area.interaction_requested.connect(_start)
	_area.call("set_prompt_text", PROMPT_AGAIN if _won else PROMPT_PLAY)
	set_process(false)


## The lanterns hanging now (for tests and the bot).
func lanterns_up() -> Array[Node3D]:
	var found: Array[Node3D] = []
	for lantern: Node3D in _up.keys():
		if is_instance_valid(lantern):
			found.append(lantern)
	return found


func _start(player: Player) -> void:
	if playing or spots.is_empty():
		return
	playing = true
	hits = 0
	_time_left = round_seconds
	_player = player
	_area.call("set_interaction_enabled", false)
	_area.call("hide_prompt_immediately")
	if is_instance_valid(_result_note):
		_result_note.queue_free()
	_note = _make_note()
	for _lantern in mini(lanterns_at_once, spots.size()):
		_pop_lantern()
	set_process(true)


func _process(delta: float) -> void:
	_time_left = maxf(_time_left - delta, 0.0)
	if is_instance_valid(_player) and is_instance_valid(_note):
		_note.global_position = _player.global_position + Vector3.UP * NOTE_HEIGHT_METERS
		_note.text = tr(PROGRESS_TEXT) % [hits, goal, ceili(_time_left)]
	if hits >= goal:
		_finish(true)
	elif _time_left <= 0.0:
		_finish(false)


func _finish(won: bool) -> void:
	set_process(false)
	playing = false
	for lantern: Node3D in lanterns_up():
		lantern.queue_free()
	_up.clear()
	var first_win := won and not _won
	if first_win:
		_won = true
		var manager := get_node_or_null("/root/GameManager")
		if manager != null and not won_flag.is_empty():
			manager.call("set_story_flag", won_flag)
		_spawn_chest()
	if is_instance_valid(_note):
		_note.text = tr(WON_TEXT if first_win else (WON_AGAIN_TEXT if won else LOST_TEXT))
		var fade := _note.create_tween()
		fade.tween_interval(RESULT_SECONDS)
		fade.tween_property(_note, "modulate:a", 0.0, 0.5)
		fade.tween_callback(_note.queue_free)
	_result_note = _note
	_note = null
	_area.call("set_prompt_text", PROMPT_AGAIN if _won else PROMPT_PLAY)
	_area.call("set_interaction_enabled", true)
	round_finished.emit(won)


## Hangs a lantern at a free spot, never the one just used.
func _pop_lantern() -> void:
	if not playing:
		return
	var free: Array[int] = []
	for index in spots.size():
		if index != _last_spot and not _up.values().has(index):
			free.append(index)
	if free.is_empty():
		return
	var spot: int = free[randi() % free.size()]
	_last_spot = spot
	var lantern := _make_lantern()
	add_child(lantern)
	lantern.global_position = spots[spot]
	_up[lantern] = spot
	lantern.scale = Vector3.ONE * 0.2
	var pop := lantern.create_tween()
	pop.tween_property(lantern, "scale", Vector3.ONE, POP_SECONDS)
	pop.tween_interval(lantern_up_seconds)
	pop.tween_callback(_on_lantern_gone.bind(lantern))


func _on_lantern_hit(damage: DamageContext, lantern: Node3D) -> void:
	if not playing or not _up.has(lantern) or damage == null:
		return
	if damage.source_team != CombatTeams.PLAYER:
		return
	_up.erase(lantern)
	hits += 1
	var art := lantern.get_node("Visual") as Sprite3D
	art.texture = LIT_TEXTURE
	(lantern.get_node("HurtBox") as HurtBox).enabled = false
	var rise := lantern.create_tween().set_parallel()
	var top := lantern.global_position.y + RISE_METERS
	rise.tween_property(lantern, "global_position:y", top, RISE_SECONDS)
	rise.tween_property(art, "modulate:a", 0.0, RISE_SECONDS)
	rise.chain().tween_callback(lantern.queue_free)
	_pop_lantern()


func _on_lantern_gone(lantern: Node3D) -> void:
	if not _up.has(lantern):
		return
	_up.erase(lantern)
	lantern.queue_free()
	_pop_lantern()


func _make_lantern() -> Node3D:
	var lantern := GalleryLantern.new()
	lantern.hit.connect(_on_lantern_hit.bind(lantern))
	var art := Sprite3D.new()
	art.name = &"Visual"
	art.texture = LANTERN_TEXTURE
	art.pixel_size = LANTERN_PIXEL_SIZE
	art.offset = Vector2(0.0, LANTERN_OFFSET_Y)
	art.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	art.shaded = true
	art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	lantern.add_child(art)
	var frame := MeshInstance3D.new()
	var frame_mesh := TorusMesh.new()
	frame_mesh.inner_radius = 0.72
	frame_mesh.outer_radius = 0.83
	var frame_material := StandardMaterial3D.new()
	frame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame_material.albedo_color = Color(1, 0.78, 0.4)
	frame_mesh.material = frame_material
	frame.mesh = frame_mesh
	frame.position.y = 0.06
	frame.scale.y = 0.15
	lantern.add_child(frame)
	# Melee and arrows look for enemy hurt boxes.
	var hurt_box := HurtBox.new()
	hurt_box.name = &"HurtBox"
	hurt_box.actor = lantern
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = HURT_BOX_SIZE
	shape.shape = box
	shape.position.y = HURT_BOX_SIZE.y * 0.5
	hurt_box.add_child(shape)
	lantern.add_child(hurt_box)
	return lantern


func _make_note() -> Label3D:
	var note := Label3D.new()
	note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	note.no_depth_test = true
	note.font_size = NOTE_FONT_SIZE
	note.pixel_size = NOTE_PIXEL_SIZE
	note.outline_size = NOTE_OUTLINE_SIZE
	add_child(note)
	return note


func _spawn_chest() -> void:
	var room: Node = get_parent()
	while room != null and not room is BaseRoom:
		room = room.get_parent()
	if room == null or room.has_node(^"GalleryChest"):
		return
	var chest := REWARD_CHEST.instantiate() as TreasureChest
	chest.name = &"GalleryChest"
	chest.gold_min = chest_gold_range.x
	chest.gold_max = chest_gold_range.y
	room.add_child(chest)
	chest.global_position = chest_position
	(room as BaseRoom).track_object(chest)


## A lantern of the game: passes any hit on to the gallery and takes no damage itself.
class GalleryLantern:
	extends Node3D

	signal hit(damage: DamageContext)

	func receive_damage(damage: DamageContext) -> float:
		hit.emit(damage)
		return 0.0
