class_name MistyLanternFestival
extends Node3D
## The lantern street of Misty room 35. When Foxy has lit every lantern in `lanterns`, they all
## drift up into the sky over `rise_seconds`. On later visits the poles are empty and the room
## is a little brighter. No reward: the moment is the point.

const BRIGHTER_AMBIENT := 1.25

@export var lanterns: Array[MistyPaperLantern] = []
@export_range(1.0, 15.0, 0.5, "suffix:s") var rise_seconds: float = 5.0
@export var done_flag: StringName

var _done := false

@onready var _hint := get_node_or_null("FestivalHint") as Label3D


func _ready() -> void:
	var manager := get_node_or_null("/root/GameManager")
	_done = not done_flag.is_empty() and manager != null and manager.call("has_story_flag", done_flag)
	if _done:
		if _hint != null:
			_hint.hide()
		for lantern: MistyPaperLantern in lanterns:
			lantern.show_flown.call_deferred()
		_brighten.call_deferred()
		return
	for lantern: MistyPaperLantern in lanterns:
		lantern.lit.connect(_on_lantern_lit)


func is_done() -> bool:
	return _done


func lit_count() -> int:
	return lanterns.filter(func(lantern: MistyPaperLantern) -> bool: return lantern.is_lit).size()


func _on_lantern_lit() -> void:
	if _done:
		return
	if lit_count() < lanterns.size():
		_refresh_progress()
		return
	_done = true
	var manager := get_node_or_null("/root/GameManager")
	if not done_flag.is_empty() and manager != null:
		manager.call("set_story_flag", done_flag)
	for lantern: MistyPaperLantern in lanterns:
		lantern.fly(rise_seconds * randf_range(0.85, 1.0))
	_brighten()
	if _hint != null:
		_hint.text = &"MISTY_35_FLY"
		var notice := create_tween()
		notice.tween_interval(rise_seconds)
		notice.tween_callback(_hint.hide)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_progress()


func _refresh_progress() -> void:
	if _hint == null or _done:
		return
	var count := lit_count()
	if count > 0:
		_hint.text = tr(&"MISTY_35_PROGRESS") % [count, lanterns.size()]


func _brighten() -> void:
	var world := get_tree().current_scene.get_node_or_null("General/WorldEnvironment")
	if world is WorldEnvironment and (world as WorldEnvironment).environment != null:
		(world as WorldEnvironment).environment.ambient_light_energy *= BRIGHTER_AMBIENT
