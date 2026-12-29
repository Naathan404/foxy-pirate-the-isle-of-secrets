@tool
extends RefCounted
## What Seraphina's body looks like in each phase. The colors change over smoothly from the
## neck to the tip of the tail.

const SWEEP_SECONDS := 1.2
# The change starts at the neck. It ends where the soft edge (MORPH_SOFTNESS in the shader) has
# left the tip of the tail.
const START := 0.0
const FINISHED := 1.3
const PREVIOUS_PREFIX := "previous_"
const SKINS: Array[Dictionary] = [
	{
		"body_color": Color(0.24, 0.39, 0.29),
		"scale_edge_color": Color(0.12, 0.23, 0.17),
		"belly_color": Color(0.86, 0.87, 0.76),
		"belly_line_color": Color(0.55, 0.60, 0.48),
		"band_color": Color(0.24, 0.39, 0.29),
		"band_strength": 0.0,
		"vein_color": Color(0.24, 0.95, 0.40),
		"phase_glow_strength": 0.0,
		"spine_meters": 0.0,
	},
	{
		"body_color": Color(0.13, 0.21, 0.12),
		"scale_edge_color": Color(0.05, 0.10, 0.06),
		"belly_color": Color(0.90, 0.86, 0.50),
		"belly_line_color": Color(0.56, 0.55, 0.24),
		"band_color": Color(0.74, 0.86, 0.16),
		"band_strength": 1.0,
		"vein_color": Color(0.45, 0.98, 0.30),
		"phase_glow_strength": 0.85,
		"spine_meters": 0.16,
	},
	{
		"body_color": Color(0.15, 0.13, 0.15),
		"scale_edge_color": Color(0.07, 0.05, 0.07),
		"belly_color": Color(0.58, 0.55, 0.55),
		"belly_line_color": Color(0.33, 0.29, 0.31),
		"band_color": Color(0.78, 0.10, 0.13),
		"band_strength": 1.0,
		"vein_color": Color(1.0, 0.30, 0.16),
		"phase_glow_strength": 2.4,
		"spine_meters": 0.42,
	},
]
# Her body as a dark shape in the mist: no pale belly, no glow.
const SHROUDED_SKIN := {
	"body_color": Color(0.09, 0.15, 0.14),
	"scale_edge_color": Color(0.07, 0.12, 0.12),
	"belly_color": Color(0.11, 0.18, 0.17),
	"belly_line_color": Color(0.08, 0.13, 0.13),
	"crumble_glow": Color(0.44, 0.48, 0.43),
}
const PULSES_PER_PHASE := [2.0, 2.8, 4.2]

var phase := 0

var _materials: Array[ShaderMaterial] = []
var _morph := FINISHED


static func skin(phase_index: int) -> Dictionary:
	return SKINS[clampi(phase_index, 0, SKINS.size() - 1)]


func bind(body: ShaderMaterial) -> void:
	_materials = [body, body.next_pass as ShaderMaterial]
	wear(phase, false)


func wear(phase_index: int, animated: bool) -> void:
	## A change that starts during another one takes over at once from the skin it was heading for.
	var next := clampi(phase_index, 0, SKINS.size() - 1)
	for parameter: String in SKINS[next]:
		_set_parameter(PREVIOUS_PREFIX + parameter, SKINS[phase][parameter])
		_set_parameter(parameter, SKINS[next][parameter])
	_set_parameter("pulse_speed", PULSES_PER_PHASE[next])
	_morph = START if animated and next != phase else FINISHED
	_set_parameter("morph", _morph)
	phase = next


func shroud() -> void:
	for parameter: String in SHROUDED_SKIN:
		_set_parameter(parameter, SHROUDED_SKIN[parameter])


func advance(delta: float) -> void:
	if is_changing():
		_morph = minf(FINISHED, _morph + delta * (FINISHED - START) / SWEEP_SECONDS)
		_set_parameter("morph", _morph)


func decay(pale: float, crumble: float) -> void:
	_set_parameter(&"pale", pale)
	_set_parameter(&"crumble", crumble)


func is_changing() -> bool:
	return _morph < FINISHED


func _set_parameter(parameter: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(parameter, value)
