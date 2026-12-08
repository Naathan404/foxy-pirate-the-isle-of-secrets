extends SceneChangeTrigger
## The barrier, caption and walk-through trigger follow the same persistent pillar flag.

const TEXT := preload("res://ui/localization/game_text.gd")
@export var pillar: BuildingDefinition
@export var pillar_art: Texture2D
@export var region_name: String

@onready var _wall: CollisionShape3D = $Barrier/Shape
@onready var _veil: MeshInstance3D = $Veil
@onready var _caption: Label3D = $Caption
@onready var _posts: Array[Sprite3D] = [$LeftPost, $RightPost]


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	var session := get_node("/root/GameManager")
	session.story_flag_set.connect(_flag_set)
	for post in _posts:
		post.texture = pillar_art
		post.pixel_size = 3.0 / pillar_art.get_height()
		post.frame = 1
	_show_gate(pillar.is_restored(session))


func _flag_set(flag: StringName) -> void:
	if flag == pillar.flag:
		_show_gate(true)


func _show_gate(open: bool) -> void:
	enabled = open
	_wall.set_deferred("disabled", open)
	_veil.visible = not open
	_caption.text = (
		region_name
		if open
		else (TEXT.text("GAME_TEXT_0050") % [TEXT.text(region_name), TEXT.text(pillar.title)])
	)
