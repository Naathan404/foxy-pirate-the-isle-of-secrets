extends "res://gameplay/npcs/pico/guide_beacon.gd"
## Marks the one anchor post Pico wants hooked, so it is not mistaken for the posts out on the
## islets. Hidden until the lesson hands Foxy back.

const HINT := "PICO_CHARM_GUIDE_022"
const ARROW_HEIGHT_METERS := 4.0
const RING_RADIUS_METERS := 1.6


func _init() -> void:
	hint_text = HINT
	arrow_height_meters = ARROW_HEIGHT_METERS
	ring_radius_meters = RING_RADIUS_METERS


func _ready() -> void:
	_build()
	set_active(false)


func set_active(active: bool) -> void:
	visible = active
	set_process(active)


func get_warmup_key() -> String:
	return "practice_post_beacon"


## The beacon first shows in the middle of play, so the loading screen draws it ahead of time.
func get_warmup_visuals() -> Array[Node]:
	return [_build_pointer(), _build_ring(_build_material(RING_COLOR))]
