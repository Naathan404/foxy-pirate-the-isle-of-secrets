class_name JournalReaderBadge
extends Button
## Magnifier on the Journal page divider; clicking it is the only way to open the full-page
## reader. While the page is new, the Full-Chaos halo (recoloured to the icon in the scene's
## material) burns around it and the badge breathes, until the page is opened in the reader.

## The halo shader draws in its own space of this many pixels; the rect squeezes it.
const HALO_SHADER_PIXELS := 380.0
## Gap between the badge rim and the foot of the flames, in screen pixels.
const RIM_GAP_PIXELS := 1.0
## The sonar ring leaves the badge at the top of each breath.
const RING_PHASE_OFFSET := 0.5
const CENTER_RATIO := 0.5

@export_range(40.0, 240.0, 1.0, "suffix:px") var halo_pixels: float = 124.0
@export_range(0.6, 3.0, 0.05, "suffix:s") var pulse_seconds: float = 1.2
@export_range(1.0, 1.3, 0.01) var pulse_scale: float = 1.12
@export_range(0.05, 1.0, 0.05, "suffix:s") var fade_seconds: float = 0.3
@export_range(1.0, 1.3, 0.01) var hover_lift: float = 1.1

var _glowing := false
var _strength := 0.0
var _clock := 0.0

@onready var _face: Control = %Face
@onready var _halo: ColorRect = %Halo
@onready var _halo_material: ShaderMaterial = _halo.material as ShaderMaterial


func _ready() -> void:
	InventoryHoverFeedback.attach(self, null, hover_lift)
	_face.resized.connect(_layout)
	_layout()
	_rest()


func _notification(what: int) -> void:
	# Keeps animating only while the Journal page is on screen.
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		set_process(_glowing and is_visible_in_tree())


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 1.0 if _glowing else 0.0, delta / fade_seconds)
	if _strength <= 0.0 or not is_visible_in_tree():
		_rest()
		return
	_clock += delta
	var phase := fposmod(_clock / pulse_seconds, 1.0)
	var swell := CENTER_RATIO - CENTER_RATIO * cos(phase * TAU)
	_face.scale = Vector2.ONE * lerpf(1.0, pulse_scale, swell * _strength)
	_halo.show()
	_halo_material.set_shader_parameter("strength", _strength)
	_halo_material.set_shader_parameter("beat", swell)
	_halo_material.set_shader_parameter("wave", fposmod(phase - RING_PHASE_OFFSET, 1.0))


func set_glowing(glowing: bool) -> void:
	if glowing == _glowing:
		return
	_glowing = glowing
	if glowing:
		_clock = 0.0
	set_process(is_visible_in_tree())


func _rest() -> void:
	set_process(false)
	_strength = 0.0
	_halo.hide()
	_face.scale = Vector2.ONE


func _layout() -> void:
	_face.pivot_offset = _face.size * CENTER_RATIO
	_halo.size = Vector2.ONE * halo_pixels
	_halo.position = (_face.size - _halo.size) * CENTER_RATIO
	var shader_scale := HALO_SHADER_PIXELS / halo_pixels
	_halo_material.set_shader_parameter("size_pixels", HALO_SHADER_PIXELS)
	_halo_material.set_shader_parameter(
		"rim_pixels", (_face.size.x * CENTER_RATIO + RIM_GAP_PIXELS) * shader_scale
	)
