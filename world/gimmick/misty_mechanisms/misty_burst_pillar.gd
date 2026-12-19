class_name MistyBurstPillar
extends MistyGimmickProp

signal charged

const COMPLETION_COLOR := Color(1.0, 0.37, 0.30)

@export_range(0.05, 15.0, 0.05, "suffix:s") var window_seconds: float = 1.0
@export_range(0.01, 1000.0, 0.01, "suffix:HP") var required_damage: float = 10.0

var _remaining: float = 0.0
var _accumulated_damage: float = 0.0

@onready var _status: Label3D = $Status


func _physics_process(delta: float) -> void:
	if _remaining <= 0.0:
		return
	_remaining = maxf(_remaining - delta, 0.0)
	if _remaining <= 0.0 and not is_charged():
		_accumulated_damage = 0.0
		_status.text = tr("Hit to build power")


func is_charged() -> bool:
	return _accumulated_damage >= required_damage


## Drops built power, as if the pillar had never been hit (MistyGhostOrder, room 37).
func reset_charge() -> void:
	_accumulated_damage = 0.0
	_remaining = 0.0
	_set_art_active(false)
	_status.text = tr("Hit to build power")


func receive_damage(damage: DamageContext) -> float:
	if not _is_player_hit(damage):
		return 0.0
	if not is_charged():
		if _remaining <= 0.0:
			_remaining = window_seconds
		_accumulated_damage += damage.amount_hp
		_status.text = "%.1f / %.1f" % [minf(_accumulated_damage, required_damage), required_damage]
		if is_charged():
			_remaining = 0.0
			_show_completion(COMPLETION_COLOR)
			_status.text = tr("Power built")
			charged.emit()
	return _confirm_gimmick_hit(damage)
