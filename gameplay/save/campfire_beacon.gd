class_name CampfireBeacon
extends "res://gameplay/npcs/pico/guide_beacon.gd"
## Points out a campfire the first time it matters: a bobbing arrow over the flames and a ring
## pulsing on the ground. It retires for the run once Foxy rests at that fire; leaving the room
## without resting brings it back on the next visit. Place it at the foot of the fire.

const LIGHT_COLOR := Color(1.0, 0.7, 0.25)
const LIGHT_ENERGY := 1.8
const LIGHT_RANGE_METERS := 5.0
const LIGHT_HEIGHT_METERS := 1.6
const DEFAULT_HINT := "Rest by the fire"

@export var rest_point: CampfireRestPoint
## Story flag kept once Foxy has rested at the fire.
@export var seen_flag: StringName = &""
## This close, the arrow steps aside for the fire's own interact prompt.
@export_range(0.0, 8.0, 0.1, "suffix:m") var arrow_hide_radius_meters: float = 3.7

var _light: OmniLight3D


func _ready() -> void:
	set_process(false)
	if rest_point == null or seen_flag.is_empty():
		push_error("CampfireBeacon: assign the rest point and a seen flag.")
		return
	if get_node("/root/GameManager").has_story_flag(seen_flag):
		queue_free()
		return
	if hint_text.is_empty():
		hint_text = DEFAULT_HINT
	_build()
	_light = OmniLight3D.new()
	_light.light_color = LIGHT_COLOR
	_light.omni_range = LIGHT_RANGE_METERS
	_light.position.y = LIGHT_HEIGHT_METERS
	add_child(_light)
	rest_point.rest_started.connect(_on_rest_started, CONNECT_ONE_SHOT)
	# Nothing left to point out while Foxy sits at the fire; leaving without a rest needs it again.
	rest_point.fire_tended.connect(_on_fire_tended)
	rest_point.fire_left.connect(show)
	set_process(true)


func _animate(pulse: float) -> void:
	super(pulse)
	_pointer.visible = not _is_player_beside_fire()
	_light.light_energy = LIGHT_ENERGY * pulse


func _is_player_beside_fire() -> bool:
	var player := get_node("/root/GameManager").player as Player
	if not is_instance_valid(player):
		return false
	var offset := player.global_position - global_position
	offset.y = 0.0
	return offset.length() <= arrow_hide_radius_meters


func _on_fire_tended(_player: Player) -> void:
	hide()


# Set before the rest restores and saves, so Rest and Save writes the flag too.
func _on_rest_started(_player: Player) -> void:
	get_node("/root/GameManager").set_story_flag(seen_flag)
	hide()
	queue_free()
