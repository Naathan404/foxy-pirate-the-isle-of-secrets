class_name CoralTrail
extends Node3D
## The green fire tail of the coral skeleton's shots. Add it as a child of the projectile and
## call `release` before the projectile is freed, so the ribbons fade out where they are.

const RIBBONS := preload("res://assets/vfx/fire_trails/Green_Fire_Trail.tscn")
const DISTORTION_NODE := ^"Distortion"
const RELEASE_MARGIN_SECONDS := 0.1

## Multiplies every ribbon's width; ribbon width ignores node scale.
var width_scale := 1.0
## The heat haze redraws what is behind it; turn it off where many shots fly together.
var distorts := true


func _ready() -> void:
	var ribbons := RIBBONS.instantiate() as Node3D
	if not distorts:
		var haze := ribbons.get_node(DISTORTION_NODE)
		ribbons.remove_child(haze)
		haze.free()
	add_child(ribbons)
	for ribbon: Node in _get_ribbons():
		ribbon.set(&"width", float(ribbon.get(&"width")) * width_scale)


## Stops the ribbons from growing; they keep fading.
func stop() -> void:
	for ribbon: Node in _get_ribbons():
		ribbon.set(&"emitting", false)


## Hands the tail over to `parent` and frees it once it has faded. `faded_seconds` is how long
## ago it was stopped.
func release(parent: Node, faded_seconds: float = 0.0) -> void:
	stop()
	var longest := 0.0
	for ribbon: Node in _get_ribbons():
		longest = maxf(longest, float(ribbon.get(&"time")))
	reparent(parent, true)
	var wait := maxf(0.0, longest - faded_seconds) + RELEASE_MARGIN_SECONDS
	get_tree().create_timer(wait).timeout.connect(queue_free)


func _get_ribbons() -> Array[Node]:
	return find_children("*", "MeshInstance3D", true, false)
