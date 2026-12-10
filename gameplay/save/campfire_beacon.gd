class_name CampfireBeacon
extends Node3D
## Points out a campfire the first time it matters: a bobbing arrow over the flames and a ring
## pulsing on the ground. It retires for the run once Foxy rests at that fire; leaving the room
## without resting brings it back on the next visit. Place it at the foot of the fire.

const UI_FONTS := preload("res://ui/shared/ui_fonts.gd")
const ARROW_TEXTURE := preload("res://assets/ui/tutorial/guide_arrow_down.png")
## The arrow's visible part inside its padded image: top and bottom (the tip) rows.
const ARROW_TOP_PIXEL := 110.0
const ARROW_TIP_PIXEL := 1182.0
const FILL_COLOR := Color(1.0, 0.86, 0.32)
const RING_COLOR := Color(1.0, 0.62, 0.16)
const LIGHT_COLOR := Color(1.0, 0.7, 0.25)
const ARROW_PRIORITY := 10
const OUTLINE_PRIORITY := 9
const BOB_METERS := 0.35
const PULSE_PERIOD_SECONDS := 1.2
const RING_THICKNESS_METERS := 0.16
const RING_SWELL := 0.18
const RING_MIN_ALPHA := 0.2
const RING_MAX_ALPHA := 0.85
const LIGHT_ENERGY := 1.8
const LIGHT_RANGE_METERS := 5.0
const LIGHT_HEIGHT_METERS := 1.6
const LABEL_FONT_SIZE := 96
const LABEL_OUTLINE_SIZE := 24
const LABEL_PIXEL_SIZE := 0.006
const LABEL_GAP_METERS := 0.4

@export var rest_point: CampfireRestPoint
## Story flag kept once Foxy has rested at the fire.
@export var seen_flag: StringName = &""
@export var hint_text: String = "Rest by the fire"
## Height of the arrow's tip above the foot of the fire.
@export_range(2.0, 8.0, 0.1, "suffix:m") var arrow_height_meters: float = 4.3
@export_range(0.5, 4.0, 0.1, "suffix:m") var arrow_length_meters: float = 1.7
@export_range(1.0, 5.0, 0.1, "suffix:m") var ring_radius_meters: float = 2.5
@export_range(0.0, 1.0, 0.05, "suffix:m") var ring_height_meters: float = 0.15
## This close, the arrow steps aside for the fire's own interact prompt.
@export_range(0.0, 8.0, 0.1, "suffix:m") var arrow_hide_radius_meters: float = 3.7

var _clock_seconds := 0.0
var _pointer: Node3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	set_process(false)
	if rest_point == null or seen_flag.is_empty():
		push_error("CampfireBeacon: assign the rest point and a seen flag.")
		return
	if get_node("/root/GameManager").has_story_flag(seen_flag):
		queue_free()
		return
	add_to_group(CinematicUiHider.WORLD_UI_GROUP)
	_build_pointer()
	_build_ring()
	_light = OmniLight3D.new()
	_light.light_color = LIGHT_COLOR
	_light.omni_range = LIGHT_RANGE_METERS
	_light.position.y = LIGHT_HEIGHT_METERS
	add_child(_light)
	rest_point.rest_started.connect(_on_rest_started, CONNECT_ONE_SHOT)
	set_process(true)


func _process(delta: float) -> void:
	_clock_seconds += delta
	var pulse := 0.5 + 0.5 * sin(TAU * _clock_seconds / PULSE_PERIOD_SECONDS)
	_pointer.position.y = arrow_height_meters + BOB_METERS * pulse
	_pointer.visible = not _is_player_beside_fire()
	var swell := 1.0 + RING_SWELL * pulse
	_ring.scale = Vector3(swell, 1.0, swell)
	_ring_material.albedo_color.a = lerpf(RING_MAX_ALPHA, RING_MIN_ALPHA, pulse)
	_light.light_energy = LIGHT_ENERGY * pulse


func _is_player_beside_fire() -> bool:
	var player := get_node("/root/GameManager").player as Player
	if not is_instance_valid(player):
		return false
	var offset := player.global_position - global_position
	offset.y = 0.0
	return offset.length() <= arrow_hide_radius_meters


# Set before the rest restores and saves, so Rest and Save writes the flag too.
func _on_rest_started(_player: Player) -> void:
	get_node("/root/GameManager").set_story_flag(seen_flag)
	hide()
	queue_free()


func _build_pointer() -> void:
	_pointer = Node3D.new()
	_pointer.position.y = arrow_height_meters
	add_child(_pointer)
	_pointer.add_child(_build_arrow())
	var label := Label3D.new()
	label.text = hint_text
	label.font = UI_FONTS.HANDWRITING
	label.font_size = LABEL_FONT_SIZE
	label.outline_size = LABEL_OUTLINE_SIZE
	label.pixel_size = LABEL_PIXEL_SIZE
	label.modulate = FILL_COLOR
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = ARROW_PRIORITY
	label.outline_render_priority = OUTLINE_PRIORITY
	# Offset in the billboard's own plane, like the arrow: a world height would be foreshortened
	# by the camera pitch and sink the text into the shaft.
	label.offset.y = (arrow_length_meters + LABEL_GAP_METERS) / LABEL_PIXEL_SIZE
	_pointer.add_child(label)


# Faces the camera and draws over scenery, so palms never swallow the arrow. Its tip sits on
# the node's origin.
func _build_arrow() -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = ARROW_TEXTURE
	sprite.pixel_size = arrow_length_meters / (ARROW_TIP_PIXEL - ARROW_TOP_PIXEL)
	sprite.offset = Vector2(0.0, ARROW_TIP_PIXEL - ARROW_TEXTURE.get_height() * 0.5)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.shaded = false
	sprite.no_depth_test = true
	sprite.render_priority = ARROW_PRIORITY
	return sprite


func _build_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = ring_radius_meters - RING_THICKNESS_METERS
	torus.outer_radius = ring_radius_meters
	_ring_material = _build_material(RING_COLOR)
	_ring = _add_mesh(self, torus, _ring_material)
	_ring.position.y = ring_height_meters


func _add_mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _build_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material
