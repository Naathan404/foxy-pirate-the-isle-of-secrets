class_name CharmRuntime
extends RefCounted
## Trạng thái runtime của một Charm đang sở hữu hoặc được gắn.

signal cooldown_changed(remaining_seconds: float)
## Emitted after a conditional benefit actually resolves, for equipped-slot presentation.
signal proc_triggered(message: String, color: Color)
## A small gain from one hit (Chaos Collector); the HUD adds up quick ones into one word
## such as "+6 CP" (presentation only).
signal gain_ticked(amount: float, unit: String, color: Color)
## An Active Charm was cast from its socket (presentation only).
signal activated
## The socket was pressed but the Active Charm could not be cast; `reason` is
## REJECTED_COOLDOWN or REJECTED_COST (presentation only).
signal activation_rejected(reason: StringName)
## A running cooldown reached zero, so the charm can be used again.
signal cooldown_ready
## Natural completion only; resting/resetting cooldowns should not play a ready sound.
signal cooldown_elapsed
signal counter_changed(value: int)

const REJECTED_COOLDOWN := &"cooldown"
const REJECTED_COST := &"cost"
const COUNTER_HIDDEN := -1

var definition: CharmData
var socket_id: int = CharmConstants.SocketId.UNASSIGNED
var effect: CharmEffect
var cooldown_remaining: float = 0.0
var equipped: bool = false
var counter: int = COUNTER_HIDDEN:
	set(value):
		if counter != value:
			counter = value
			counter_changed.emit(counter)


func setup(charm_definition: CharmData, assigned_socket_id: int) -> bool:
	if charm_definition == null or charm_definition.validate().size() > 0:
		return false
	definition = charm_definition
	socket_id = assigned_socket_id
	cooldown_remaining = 0.0
	equipped = false
	return true


func advance(delta: float) -> void:
	if delta <= 0.0 or cooldown_remaining <= 0.0:
		return
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
	cooldown_changed.emit(cooldown_remaining)
	if cooldown_remaining <= 0.0:
		cooldown_ready.emit()
		cooldown_elapsed.emit()


func can_activate() -> bool:
	return (
		equipped
		and definition != null
		and definition.is_active()
		and cooldown_remaining <= 0.0
		and is_instance_valid(effect)
	)


func can_receive_input() -> bool:
	return equipped and definition != null and is_instance_valid(effect)


func start_cooldown() -> void:
	if definition == null:
		return
	cooldown_remaining = maxf(0.0, definition.cooldown_seconds)
	cooldown_changed.emit(cooldown_remaining)


func reset_cooldown() -> void:
	var was_cooling := cooldown_remaining > 0.0
	cooldown_remaining = 0.0
	cooldown_changed.emit(cooldown_remaining)
	if was_cooling:
		cooldown_ready.emit()
