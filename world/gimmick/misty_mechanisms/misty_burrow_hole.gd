class_name MistyBurrowHole
extends Node3D
## A burrow dug under a deep-water channel. Pressing Interact beside it takes Foxy down: the
## view closes on her, she comes up beside the partner hole, and the view opens again. Holes
## work both ways and never run out, so a room cut by water can always be crossed this way.
## A `cover` prop (crates, rubble) blocks the hole until Foxy breaks it; the dug rim shows round it.

const IRIS_SHADER: Shader = preload("res://world/components/void_fall_iris.gdshader")
const OVERLAY_LAYER := 120
const OPEN_RADIUS := 1.5
const FOCUS_HEIGHT_METERS := 0.8
const DIVE_SECONDS := 0.45
const HOLD_SECONDS := 0.15
const RISE_SECONDS := 0.4
## Physics ticks given to Foxy to settle on the floor before the view opens.
const LANDING_TICKS := 2

@export var partner: MistyBurrowHole
@export var travel_prompt := ""
## Where Foxy climbs out when she arrives through this hole, relative to the hole.
@export var exit_offset := Vector3(0, 0, 1.4)
## Optional prop standing over the hole; the hole opens once it is destroyed.
@export var cover: DestructibleProp

var _busy := false
var _open := false

@onready var _area: NpcInteractionArea = $InteractionArea
@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	_area.interaction_requested.connect(_on_interaction_requested)
	if not travel_prompt.is_empty():
		_area.set_prompt_text(travel_prompt)
	if is_instance_valid(cover):
		_set_open(false)
		cover.destroyed.connect(_set_open.bind(true), CONNECT_ONE_SHOT)
		# A cover broken on an earlier visit is removed by the room without `destroyed`.
		cover.tree_exiting.connect(_on_cover_removed, CONNECT_ONE_SHOT)
	else:
		_set_open(true)


func is_open() -> bool:
	return _open


func get_arrival_position() -> Vector3:
	return global_transform * exit_offset


func _on_cover_removed() -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		_set_open(true)


func _set_open(value: bool) -> void:
	# The dug rim still shows round the cover, a hint that something lies under it.
	_open = value
	if value:
		_cue.reset()
	else:
		_cue.finish()
	_area.set_interaction_enabled(value)


func _on_interaction_requested(player: Player) -> void:
	if _busy or partner == null or not partner.is_open() or player.dead:
		return
	_travel(player)


func _travel(player: Player) -> void:
	_busy = true
	partner._busy = true
	_area.hide_prompt_immediately()
	player.hold_for_dialogue()
	player.blocked = true
	if is_instance_valid(player.hurtbox):
		player.hurtbox.enabled = false
	var overlay := _make_overlay()
	var material := (overlay.get_child(0) as ColorRect).material as ShaderMaterial
	var dive := create_tween().set_parallel()
	dive.tween_property(player.visual, "scale", Vector3(0.6, 0.2, 0.6), DIVE_SECONDS)
	dive.tween_method(_open_view.bind(material, player), OPEN_RADIUS, 0.0, DIVE_SECONDS)
	await dive.finished
	material.set_shader_parameter("darkness", 1.0)
	await get_tree().create_timer(HOLD_SECONDS, false).timeout
	if is_instance_valid(player) and not player.dead:
		player.global_position = partner.get_arrival_position()
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		player.visual.scale = Vector3.ONE
		var camera := player.camera as BoundedFollowCamera3D
		if is_instance_valid(camera):
			camera.snap_to_follow()
		for _tick in LANDING_TICKS:
			await get_tree().physics_frame
		material.set_shader_parameter("darkness", 0.0)
		var rise := create_tween()
		rise.tween_method(_open_view.bind(material, player), 0.0, OPEN_RADIUS, RISE_SECONDS)
		await rise.finished
		player.blocked = false
		if is_instance_valid(player.hurtbox):
			player.hurtbox.enabled = true
	overlay.queue_free()
	_busy = false
	if is_instance_valid(partner):
		partner._busy = false
	_area.set_interaction_enabled(is_open())


## Centred on Foxy every frame: the camera follows her to the other hole a moment late.
func _open_view(radius: float, material: ShaderMaterial, player: Player) -> void:
	_focus(material, player)
	material.set_shader_parameter("radius", radius)


func _make_overlay() -> CanvasLayer:
	var overlay := CanvasLayer.new()
	overlay.layer = OVERLAY_LAYER
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = IRIS_SHADER
	material.set_shader_parameter("radius", OPEN_RADIUS)
	rect.material = material
	overlay.add_child(rect)
	# The overlay outlives the room's own nodes for a moment, so it sits on the scene root.
	get_tree().root.add_child(overlay)
	return overlay


func _focus(material: ShaderMaterial, player: Player) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(player):
		return
	var focus := player.global_position + Vector3.UP * FOCUS_HEIGHT_METERS
	if camera.is_position_behind(focus):
		return
	var screen := camera.unproject_position(focus) / get_viewport().get_visible_rect().size
	material.set_shader_parameter("center", screen.clamp(Vector2.ONE * 0.1, Vector2.ONE * 0.9))
