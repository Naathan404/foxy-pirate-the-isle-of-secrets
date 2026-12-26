extends RefCounted
## Lights the effects a loading screen draws ahead of time. The renderer compiles a material once
## for places an omni light reaches and once more for places none does, and play shows most
## effects in both, so each is drawn under a lamp and then in the dark.

## What a room's suns and environment add to every material drawn there. An effect first shown in
## a room with another setup compiles again, so each setup needs its own preparation.
enum Setup {
	SHADOW_SUN = 1,
	PLAIN_SUN = 2,
	FOG = 4,
	DEPTH_FOG = 8,
	SUN_SCATTER = 16,
	POST_PROCESSING = 32,
}

const ARRIVAL_RENDER := preload("res://core/utils/arrival_render.gd")
## Lights everything the follow camera sees around Foxy, like the largest weapon light.
const LAMP_RANGE_METERS := 20.0
## Draws one round takes: lit, then dark.
const DRAWS_PER_ROUND := 2

var _lamp := OmniLight3D.new()
## The layers each lamp of the room shines on, to give back afterwards. Keyed by instance id,
## because the lamp of a short effect may be gone by then.
var _room_masks: Dictionary[int, int] = {}


## The effects are children of `holder`, which is in the tree below `room`. A room lamp near Foxy
## would leave no dark place, so all are switched off by their mask, which no gameplay script
## writes, unlike `visible`.
func _init(room: Node, holder: Node3D, lamp_range_meters := LAMP_RANGE_METERS) -> void:
	for node: Node in room.find_children("*", "Light3D", true, false):
		if node is DirectionalLight3D:
			continue
		var light := node as Light3D
		_room_masks[light.get_instance_id()] = light.light_cull_mask
		light.light_cull_mask = 0
	_lamp.omni_range = lamp_range_meters
	holder.add_child(_lamp)


## The `Setup` flags of `room`, which must be in the tree.
static func get_setup(room: Node) -> int:
	var setup := 0
	for node: Node in room.find_children("*", "DirectionalLight3D", true, false):
		var sun := node as DirectionalLight3D
		if sun.is_visible_in_tree():
			setup |= Setup.SHADOW_SUN if sun.shadow_enabled else Setup.PLAIN_SUN
	var viewport := room.get_viewport()
	var environment := viewport.find_world_3d().environment
	if not is_equal_approx(viewport.scaling_3d_scale, 1.0):
		setup |= Setup.POST_PROCESSING
	if environment == null:
		return setup
	if environment.glow_enabled or environment.adjustment_enabled:
		setup |= Setup.POST_PROCESSING
	# The renderer reads the two details below even while the fog is off.
	if environment.fog_enabled:
		setup |= Setup.FOG
	if environment.fog_mode == Environment.FOG_MODE_DEPTH:
		setup |= Setup.DEPTH_FOG
	if environment.fog_sun_scatter > 0.0:
		setup |= Setup.SUN_SCATTER
	return setup


## Draws everything once lit and once dark.
func draw_round(render: ARRIVAL_RENDER, with_overlays := false) -> void:
	for lit: bool in [true, false]:
		_lamp.visible = lit
		await render.draw(with_overlays)


func restore() -> void:
	for id: int in _room_masks:
		var light := instance_from_id(id) as Light3D
		if light != null:
			light.light_cull_mask = _room_masks[id]
	_room_masks.clear()
	_lamp.queue_free()
