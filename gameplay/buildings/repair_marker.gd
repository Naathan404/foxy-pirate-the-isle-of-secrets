extends Node3D
## A shared, text-free repair cue: a hammer over the ruin and, once Foxy is close, a ring around
## its foot. The cue sits at the building's foot (its origin). The art turns to face the camera,
## so the hammer rises along the camera's up axis to just above the frame that is drawn.

const BADGE_TEXTURE := preload("res://assets/ui/repair/repair_hammer.png")
const BADGE_PIXEL_SIZE := 0.011
## From the top of the drawn art to the middle of the hammer.
const BADGE_CLEARANCE_METERS := 0.9
const BOB_HEIGHT_METERS := 0.12
const PULSE_PERIOD_SECONDS := 2.4
const GROUND_HEIGHT_METERS := 0.08
const RING_INNER_RADIUS := 0.92
const RING_OUTER_RADIUS := 1.0
const RING_MIN_ALPHA := 0.35
const RING_MAX_ALPHA := 0.65
const RING_COLOR := Color(1.0, 0.76, 0.24)
## The ring reaches a little past both sides of the drawn base.
const RING_WIDTH_RATIO := 1.1
const RING_MIN_DIAMETER_METERS := 1.2
const RING_MAX_DIAMETER_METERS := 10.0
## Art pixels fainter than this count as empty when measuring the drawn silhouette.
const ART_ALPHA_THRESHOLD := 0.25
## The art is measured on a copy shrunk by this factor; the cue needs no finer placement.
const ART_MEASURE_DOWNSCALE := 8

## Drawn part of each art frame in frame pixels, by texture path and frame.
static var _silhouettes: Dictionary[String, Rect2i] = {}

var _art: Sprite3D
var _art_rest_height_meters := 0.0
var _interaction: Area3D
var _clock_seconds := 0.0
var _measured_frame := -1
var _art_top_meters := 0.0
var _badge: Sprite3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _active := false


## `art` is the building's sprite, anchored at this marker's origin.
func configure(art: Sprite3D, interaction: Area3D) -> void:
	_art = art
	# Read before a script turns the art toward the camera: how far its origin is above the foot.
	_art_rest_height_meters = art.position.y
	_interaction = interaction


func _ready() -> void:
	_badge = Sprite3D.new()
	_badge.texture = BADGE_TEXTURE
	_badge.pixel_size = BADGE_PIXEL_SIZE
	_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge.shaded = false
	_badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_badge)
	_ring = MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = RING_INNER_RADIUS
	mesh.outer_radius = RING_OUTER_RADIUS
	mesh.rings = 32
	mesh.ring_segments = 8
	_ring.mesh = mesh
	_ring.position.y = GROUND_HEIGHT_METERS
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color = Color(RING_COLOR, RING_MIN_ALPHA)
	_ring.material_override = _ring_material
	add_child(_ring)
	set_active(false)


func set_active(active: bool) -> void:
	_active = active
	_update_visibility()


## The ring first shows when Foxy walks up, so room warm-up draws it ahead of time.
func get_warmup_meshes() -> Array[MeshInstance3D]:
	return [_ring]


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		if is_node_ready():
			_update_visibility()


func _update_visibility() -> void:
	# Facility menus keep the tree paused throughout repair cinematics. Hide nearby cues too.
	visible = _active and not get_tree().paused
	set_process(visible)


func _process(delta: float) -> void:
	if _art.frame != _measured_frame:
		_measure_art()
	_clock_seconds = fmod(_clock_seconds + delta, PULSE_PERIOD_SECONDS)
	var wave := sin(_clock_seconds * TAU / PULSE_PERIOD_SECONDS)
	_ring_material.albedo_color.a = lerpf(RING_MIN_ALPHA, RING_MAX_ALPHA, (wave + 1.0) * 0.5)
	# Close by, the interaction prompt takes the hammer's place and the ring marks the spot.
	var near := _is_player_near()
	_ring.visible = near
	_badge.visible = not near
	if near:
		return
	var camera := get_viewport().get_camera_3d()
	var up := camera.global_basis.y.normalized() if camera != null else Vector3.UP
	var lift := _art_top_meters + BADGE_CLEARANCE_METERS + wave * BOB_HEIGHT_METERS
	_badge.global_position = global_position + up * lift * global_basis.get_scale().y


func _is_player_near() -> bool:
	if not is_instance_valid(_interaction):
		return false
	for body: Node3D in _interaction.get_overlapping_bodies():
		if body is Player:
			return true
	return false


func _measure_art() -> void:
	_measured_frame = _art.frame
	if not _art.centered:
		push_error("RepairMarker: the building art must be a centered Sprite3D.")
		return
	var frame_size := _art.texture.get_size() / Vector2(_art.hframes, _art.vframes)
	var frame_rect := Rect2i(_art.frame_coords * Vector2i(frame_size), Vector2i(frame_size))
	var drawn := _silhouette(_art.texture, frame_rect)
	# Sprite3D y grows upward; image rows grow downward from the frame's top edge.
	var top_pixels := _art.offset.y + frame_size.y * 0.5 - drawn.position.y
	_art_top_meters = _art_rest_height_meters + top_pixels * _art.pixel_size * _art.scale.y
	var diameter := clampf(
		drawn.size.x * _art.pixel_size * _art.scale.x * RING_WIDTH_RATIO,
		RING_MIN_DIAMETER_METERS,
		RING_MAX_DIAMETER_METERS
	)
	_ring.scale = Vector3(diameter * 0.5, 1.0, diameter * 0.5)


static func _silhouette(texture: Texture2D, frame_rect: Rect2i) -> Rect2i:
	var key := "%s#%s" % [texture.resource_path, frame_rect]
	if _silhouettes.has(key):
		return _silhouettes[key]
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	var frame := image.get_region(frame_rect)
	var small := (frame_rect.size / ART_MEASURE_DOWNSCALE).max(Vector2i.ONE)
	frame.resize(small.x, small.y, Image.INTERPOLATE_BILINEAR)
	var low := small
	var high := Vector2i(-1, -1)
	for y in small.y:
		for x in small.x:
			if frame.get_pixel(x, y).a >= ART_ALPHA_THRESHOLD:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	var drawn := Rect2i(Vector2i.ZERO, frame_rect.size)
	if high.x >= 0:
		var scale := Vector2(frame_rect.size) / Vector2(small)
		drawn = Rect2i(
			Vector2i(Vector2(low) * scale), Vector2i(Vector2(high - low + Vector2i.ONE) * scale)
		)
	_silhouettes[key] = drawn
	return drawn
