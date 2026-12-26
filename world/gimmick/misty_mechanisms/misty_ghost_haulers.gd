class_name MistyGhostHaulers
extends Node3D
## A scene of mist (Misty room 11): when Foxy comes within `wake_radius`, faint figures of mist
## fade in and haul a skiff `haul_meters` along local -X (the way the art faces) over
## `scene_seconds`, then thin away. No words, no gameplay; it plays once per visit.

const FADE_IN_SECONDS := 1.2
const FADE_OUT_SECONDS := 1.5
const BOB_METERS := 0.05
const BOB_SPEED := 2.2

@export_range(1.0, 20.0, 0.5, "suffix:m") var wake_radius: float = 8.0
@export_range(0.0, 10.0, 0.5, "suffix:m") var haul_meters: float = 3.0
@export_range(2.0, 20.0, 0.5, "suffix:s") var scene_seconds: float = 6.0
@export_range(0.0, 1.0, 0.05) var figure_alpha: float = 0.7

var _played := false
var _time := 0.0
var _rest_height := 0.0

@onready var _figures: Sprite3D = $Figures


func _ready() -> void:
	_figures.modulate.a = 0.0
	_rest_height = _figures.position.y
	set_process(false)
	set_physics_process(true)


func has_played() -> bool:
	return _played


func _physics_process(_delta: float) -> void:
	var foxy := get_tree().get_first_node_in_group(&"player") as Node3D
	if foxy == null or foxy.global_position.distance_to(global_position) > wake_radius:
		return
	set_physics_process(false)
	_play()


func _play() -> void:
	_played = true
	set_process(true)
	var start := _figures.position
	var scene := create_tween()
	scene.tween_property(_figures, "modulate:a", figure_alpha, FADE_IN_SECONDS)
	scene.parallel().tween_property(
		_figures, "position:x", start.x - haul_meters, scene_seconds
	)
	scene.tween_property(_figures, "modulate:a", 0.0, FADE_OUT_SECONDS)
	scene.tween_callback(set_process.bind(false))


func _process(delta: float) -> void:
	_time += delta
	_figures.position.y = _rest_height + sin(_time * BOB_SPEED) * BOB_METERS
