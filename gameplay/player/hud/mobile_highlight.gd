extends Control
## Points at the control the current lesson asks for: it grows and shrinks inside a gold ring.

const PERIOD_SECONDS := 0.9
const GROW := 0.18
const RING_GAP_PIXELS := 7.0
const RING_SPREAD_PIXELS := 12.0
const RING_WIDTH_PIXELS := 5.0
const RING_SEGMENTS := 64
const GOLD := Color("#ffd36b")
const INK := Color(0.08, 0.03, 0.05, 0.8)
## Objective line of a lesson -> the action it asks for; &"move" is the joystick.
const LESSONS := {
	"PICO_TUTORIAL_009": &"move",
	"PICO_TUTORIAL_011": &"dash",
	"PICO_TUTORIAL_013": &"swap_potion",
	"PICO_TUTORIAL_015": &"potion",
	"PICO_TUTORIAL_017": &"inventory",
	"PICO_TUTORIAL_019": &"normal_attack",
	"PICO_TUTORIAL_021": &"normal_attack",
	"PICO_COVE_GUIDE_005": &"interact",
	"PICO_COVE_GUIDE_018": &"interact",
	"PICO_WAYSTONE_REPAIR": &"interact",
	"PICO_VALLEY_GUIDE_008": &"open_world_map",
	"PICO_CORAL_REST_INSTRUCTION": &"interact",
	"PICO_CORAL_PILLAR_INSTRUCTION": &"interact",
	"PICO_CORAL_VOYAGE_INSTRUCTION": &"inventory",
	"PICO_CORAL_MAP_INSTRUCTION": &"open_world_map",
	"CHARM_EQUIP_STEPS": &"inventory",
}

var _target: Control
var _seconds := 0.0
var _radius := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 3
	visible = false


func _draw() -> void:
	draw_arc(Vector2.ZERO, _radius, 0, TAU, RING_SEGMENTS, INK, RING_WIDTH_PIXELS + 3.0, true)
	draw_arc(Vector2.ZERO, _radius, 0, TAU, RING_SEGMENTS, GOLD, RING_WIDTH_PIXELS, true)


## The action the lesson shown by `ui` asks for, or nothing.
static func action_for(ui: Node) -> StringName:
	var named: StringName = ui.get("highlighted_action")
	return named if not named.is_empty() else LESSONS.get(ui.get("objective_instruction"), &"")


## Call every frame; null puts the last control back to its own size.
func point_at(target: Control, delta: float) -> void:
	if target != _target:
		if is_instance_valid(_target):
			_target.scale = Vector2.ONE
		_target = target
		_seconds = 0.0
	visible = _target != null
	if _target == null:
		return
	_seconds += delta
	var wave := 0.5 - 0.5 * cos(TAU * _seconds / PERIOD_SECONDS)
	_target.pivot_offset = _target.size * 0.5
	_target.scale = Vector2.ONE * (1.0 + GROW * wave)
	position = _target.position + _target.pivot_offset
	_radius = _target.size.x * 0.5 * _target.scale.x + RING_GAP_PIXELS + RING_SPREAD_PIXELS * wave
	queue_redraw()
