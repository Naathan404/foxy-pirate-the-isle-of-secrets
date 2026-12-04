extends Node
## Marks the elite of a raid's last wave as the chief jailer, with the cell key hanging over
## its head, and announces the key once the raid is won. The key itself is the stage's cleared
## flag, so a raid won before this story existed already counts.

const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
const KEY_TEXTURE := preload("res://assets/ui/quests/cell_key.png")
const NAME_FONT := preload("res://dialog/ui/dialogue_title_font.tres")
const RECRUITED_FLAG := &"master_tortuga_recruited"
const KEY_HEIGHT_METERS := 6.6
const NAME_HEIGHT_METERS := 7.9
const KEY_SIZE_METERS := 1.7
const KEY_BOB_METERS := 0.18
const KEY_BOB_SECONDS := 0.7
const NAME_FONT_SIZE := 96
const NAME_OUTLINE_PIXELS := 28
const NAME_PIXEL_SIZE := 0.008
const ACCENT := Color(1.0, 0.86, 0.45)

@export var room: BaseRoom
@export var stage: RaidStage
@export var spawner: RaidGroundSpawner
@export var jailer_name: String = "Chief Jailer"

var _wave := 0


func _ready() -> void:
	if room == null or stage == null or spawner == null:
		push_error("ChiefJailer: assign the room, raid stage and spawner.")
		return
	if stage.is_cleared() or get_node("/root/GameManager").has_story_flag(RECRUITED_FLAG):
		return
	stage.wave_started.connect(func(number: int) -> void: _wave = number)
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	stage.cleared.connect(_on_cleared)


func _on_enemy_spawned(enemy: EnemyBase, is_elite: bool) -> void:
	if not is_elite or _wave != stage.waves.size():
		return
	var key := Sprite3D.new()
	key.name = "CellKey"
	key.texture = KEY_TEXTURE
	key.pixel_size = KEY_SIZE_METERS / KEY_TEXTURE.get_height()
	key.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	key.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	key.no_depth_test = true
	key.position = Vector3.UP * KEY_HEIGHT_METERS
	enemy.add_child(key)
	var bob := key.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(key, "position:y", KEY_HEIGHT_METERS + KEY_BOB_METERS, KEY_BOB_SECONDS)
	bob.tween_property(key, "position:y", KEY_HEIGHT_METERS, KEY_BOB_SECONDS)
	var label := Label3D.new()
	label.text = jailer_name
	label.font = NAME_FONT
	label.font_size = NAME_FONT_SIZE
	label.outline_size = NAME_OUTLINE_PIXELS
	label.pixel_size = NAME_PIXEL_SIZE
	label.modulate = ACCENT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	label.outline_render_priority = 1
	label.outline_modulate = Color(0.12, 0.05, 0.04)
	label.position = Vector3.UP * NAME_HEIGHT_METERS
	enemy.add_child(label)


func _on_cleared() -> void:
	ROOM_BANNER.announce(room, "CELL KEY TAKEN", "Someone in the prison forge needs it.", ACCENT)
