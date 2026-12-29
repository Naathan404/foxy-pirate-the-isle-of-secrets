class_name MistyPaperLantern
extends Node3D
## A paper lantern on a pole (Misty room 35). It lights when Foxy walks past it and reports to
## its MistyLanternFestival, which may later send it up into the sky.

signal lit

const RISE_METERS := 14.0
const RISE_SWAY_METERS := 0.8

@export_range(0.5, 4.0, 0.1, "suffix:m") var light_meters: float = 1.8
## Shown once lit. Same frame as the dark art on `Visual`.
@export var lit_texture: Texture2D
## The small lantern that drifts up when the festival ends.
@export var flying_texture: Texture2D

var is_lit := false
var _visual: Sprite3D

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D


func _physics_process(_delta: float) -> void:
	if is_lit:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var offset := player.global_position - global_position
	if Vector2(offset.x, offset.z).length() <= light_meters:
		light()


func light() -> void:
	if is_lit:
		return
	is_lit = true
	if _visual != null and lit_texture != null:
		_visual.texture = lit_texture
	_cue.finish()
	_cue.count_use()
	lit.emit()


## Hides the pole lantern and lets a small one drift up over `seconds`.
func fly(seconds: float) -> void:
	is_lit = true
	set_physics_process(false)
	if _visual != null:
		_visual.visible = false
	if flying_texture == null:
		return
	var flyer := Sprite3D.new()
	flyer.texture = flying_texture
	flyer.pixel_size = _visual.pixel_size if _visual != null else 0.010701
	flyer.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	flyer.shaded = false
	flyer.position = Vector3(0.0, 2.0, 0.0)
	add_child(flyer)
	var rise := create_tween().set_parallel()
	rise.tween_property(flyer, "position:y", RISE_METERS, seconds).set_ease(Tween.EASE_IN)
	rise.tween_property(flyer, "position:x", randf_range(-1.0, 1.0) * RISE_SWAY_METERS, seconds)
	rise.tween_property(flyer, "modulate:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	rise.chain().tween_callback(flyer.queue_free)


## A festival already held: the poles stand empty.
func show_flown() -> void:
	is_lit = true
	_cue.finish()
	set_physics_process(false)
	if _visual != null:
		_visual.visible = false
