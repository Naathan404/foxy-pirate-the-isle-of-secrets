class_name LightningRod
extends Node3D
## A copper-wound mast the storm aims for. `StormDirector` (RODS) charges one rod at a time:
## its orb and lamp swell through the warning so the player can lure enemies next to it,
## then the strike lands on the rod and the glow dies away.

const IDLE_GLOW := 0.12
const CHARGED_GLOW := 1.0
const PULSE_SPEED := 11.0
const PULSE_DEPTH := 0.25
const DISCHARGE_SECONDS := 0.6
const CHARGE_REVEAL_METERS := 5.0
const TAUGHT_IDLE_GLOW := 0.55
const LURE_PROMPT := "MISTY_CUE_ROD"
const CHARGE_COLOR := Color(1.0, 0.5, 0.35)

## Peak energy of the tip lamp at the end of a charge.
@export_range(0.0, 20.0, 0.5) var lamp_energy: float = 5.0

var _charge_seconds := 0.0
var _charge_elapsed := 0.0
var _charging := false
var _discharge_remaining := 0.0
var _clock := 0.0

@onready var _glow: Sprite3D = $Glow
@onready var _lamp: OmniLight3D = $Lamp
## Rooms that teach luring enemies to the rod add one: its ring runs down to the strike.
@onready var _cue := get_node_or_null("Cue") as GimmickCue


func _ready() -> void:
	_apply_glow(IDLE_GLOW)


func _process(delta: float) -> void:
	_clock += delta
	if _charging:
		_charge_elapsed += delta
		var progress := clampf(_charge_elapsed / maxf(_charge_seconds, 0.01), 0.0, 1.0)
		var pulse := 1.0 - PULSE_DEPTH + PULSE_DEPTH * sin(_clock * PULSE_SPEED * (1.0 + progress))
		var idle := IDLE_GLOW if _cue == null else TAUGHT_IDLE_GLOW
		if _cue != null:
			_cue.dial(1.0 - progress, CHARGE_COLOR)
		_apply_glow(lerpf(idle, CHARGED_GLOW, progress) * pulse)
	elif _discharge_remaining > 0.0:
		_discharge_remaining = maxf(0.0, _discharge_remaining - delta)
		var fade := _discharge_remaining / DISCHARGE_SECONDS
		_apply_glow(lerpf(IDLE_GLOW, CHARGED_GLOW, fade * fade))


## Ground point under the mast where the strike lands.
func strike_point() -> Vector3:
	return global_position


func begin_charge(seconds: float) -> void:
	_charging = true
	_charge_seconds = seconds
	if _cue != null:
		if not _cue.is_learned():
			_cue.say(LURE_PROMPT)
		_set_charge_reveal(true)
		_apply_glow(CHARGED_GLOW * 0.65)
	_charge_elapsed = 0.0


func discharge() -> void:
	_charging = false
	if _cue != null:
		_cue.finish()
		_cue.count_use()
		_set_charge_reveal(false)
	_discharge_remaining = DISCHARGE_SECONDS


func cancel_charge() -> void:
	_charging = false
	if _cue != null:
		_cue.finish()
		_set_charge_reveal(false)
	_discharge_remaining = 0.0
	_apply_glow(IDLE_GLOW)


func _set_charge_reveal(reveal: bool) -> void:
	for node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if zone == null:
			continue
		if reveal:
			zone.set_fixed_reveal(self, CHARGE_REVEAL_METERS)
			zone.reveal_burst_at_world_point(global_position, CHARGE_REVEAL_METERS)
		else:
			zone.clear_fixed_reveal(self)


func _apply_glow(amount: float) -> void:
	_glow.modulate.a = clampf(amount, 0.0, 1.0)
	_glow.scale = Vector3.ONE * (0.7 + amount * 0.6)
	_lamp.light_energy = lamp_energy * amount
