class_name StaminaComponent
extends Node

signal stamina_changed(current_sp: float, max_sp: float)
## A press was refused because there is not enough SP; presentation listens to this.
signal shortage

var current_sp: float:
	get:
		return _current_sp

var _current_sp: float = 0.0
var _max_sp: float = 0.0
# Max gốc ban đầu, chưa có thêm tăng/giảm bonus
var _base_max_sp: float = 0.0
# Mỗi nguồn có 1 bonus riêng, không ảnh hưởng đến cái khác
var _max_modifiers: Dictionary[StringName, float] = {}
### hồi phục sp
var _regen_rate: float = 0.0
var _regen_delay: float = 0.0
## Recovery speeds up the longer it runs undisturbed: SP/s gained per second, up to the cap.
var _regen_ramp: float = 0.0
var _regen_max_rate: float = 0.0
## Seconds of recovery since SP was last spent or recovery was last stopped.
var _regen_elapsed: float = 0.0
var _recovery_blocks: Dictionary[StringName, bool] = {}
var _regeneration_enabled: bool = true
var _regeneration_multiplier: float = 1.0
var _consumption_multiplier: float = 1.0
var _temporary_regeneration_multiplier: float = 1.0
# thời gian chờ thêm trước khi bắt đầu hồi thể lực
var _delay_remaining: float = 0.0

var _configured: bool = false


## `regen_sp_per_sec` is the starting rate; it grows by `regen_ramp_per_sec` every second of
## undisturbed recovery until `regen_max_sp_per_sec`. Leave both at 0 for a constant rate.
func init(
	max_sp: float,
	regen_sp_per_sec: float,
	regen_delay_sec: float,
	regen_ramp_per_sec: float = 0.0,
	regen_max_sp_per_sec: float = 0.0
) -> void:
	if _configured:
		push_error("StaminaComponent: init() chỉ được gọi 1 lần")
		return

	_base_max_sp = maxf(0.0, max_sp)
	_max_sp = _base_max_sp
	_current_sp = _max_sp
	_regen_rate = maxf(0.0, regen_sp_per_sec)
	_regen_delay = maxf(0.0, regen_delay_sec)
	_regen_ramp = maxf(0.0, regen_ramp_per_sec)
	_regen_max_rate = maxf(_regen_rate, regen_max_sp_per_sec)

	_configured = true

	stamina_changed.emit(_current_sp, _max_sp)


# Tăng thể lực tối đa, không tự hồi thể lực, không cộng dồn cùng 1 nguồn bonus
func set_max_sp_modifier(source: StringName, bonus: float) -> void:
	if _configured and not source.is_empty():
		_max_modifiers[source] = bonus
		_refresh_max_sp()


# loại bỏ bonus
func remove_max_sp_modifier(source: StringName) -> void:
	if _max_modifiers.erase(source):
		_refresh_max_sp()


# refresh sp tối đa
func _refresh_max_sp() -> void:
	_max_sp = _base_max_sp
	for bonus: float in _max_modifiers.values():
		_max_sp += bonus
	_max_sp = maxf(0.0, _max_sp)
	_current_sp = minf(_current_sp, _max_sp)
	stamina_changed.emit(_current_sp, _max_sp)


# check có thể tiêu thụ sp không
func can_consume(cost_sp: float) -> bool:
	return _configured and cost_sp >= 0.0 and _current_sp >= cost_sp * _consumption_multiplier


## Called where a press is refused; `can_consume` alone stays a silent query.
func report_shortage() -> void:
	shortage.emit()


# tiêu thụ sp
func try_consume(cost_sp: float) -> bool:
	if not can_consume(cost_sp):
		return false
	if cost_sp > 0.0:
		_current_sp -= cost_sp * _consumption_multiplier
		_delay_remaining = _regen_delay
		_regen_elapsed = 0.0
		stamina_changed.emit(_current_sp, _max_sp)
	return true


# Hồi SP và trả về lượng thực tế đã hồi, không vượt quá max hiện tại.
func restore(amount_sp: float) -> float:
	if not _configured or amount_sp <= 0.0 or not _recovery_blocks.is_empty():
		return 0.0
	var applied := minf(amount_sp, _max_sp - _current_sp)
	if applied > 0.0:
		_current_sp += applied
		stamina_changed.emit(_current_sp, _max_sp)
	return applied


# bật công tắc hồi sp =)))
func set_recovery_block(source: StringName, blocked: bool) -> void:
	if blocked:
		_recovery_blocks[source] = true
		_regen_elapsed = 0.0
	else:
		_recovery_blocks.erase(source)


func set_regeneration_enabled(enabled: bool) -> void:
	_regeneration_enabled = enabled
	if not enabled:
		_regen_elapsed = 0.0


## SP/s recovery runs at right now (the starting rate until some time has passed).
func get_current_regen_rate() -> float:
	return (
		minf(_regen_max_rate, _regen_rate + _regen_ramp * _regen_elapsed)
		* _regeneration_multiplier
		* _temporary_regeneration_multiplier
	)


## Scales natural recovery only; direct restores and the recovery delay stay unchanged.
func set_regeneration_multiplier(multiplier: float) -> void:
	if is_finite(multiplier) and multiplier >= 0.0:
		_regeneration_multiplier = multiplier


## Temporary potion effects compose with permanent upgrades and reset when buffs end.
func set_potion_multipliers(consumption: float, regeneration: float) -> void:
	if is_finite(consumption) and consumption >= 0.0:
		_consumption_multiplier = consumption
	if is_finite(regeneration) and regeneration >= 0.0:
		_temporary_regeneration_multiplier = regeneration


# Update để hồi stamina
func _physics_process(delta: float) -> void:
	if (
		not _configured
		or not _regeneration_enabled
		or not _recovery_blocks.is_empty()
		or delta <= 0.0
	):
		return
	# Neu het thoi gian cho giua frame, chi hoi trong phan thoi gian con lai cua frame do.
	var regen_delta := maxf(0.0, delta - _delay_remaining)
	_delay_remaining = maxf(0.0, _delay_remaining - delta)
	if regen_delta > 0.0 and _current_sp < _max_sp:
		var previous_sp := _current_sp
		# Rate at the middle of this step, so the ramp adds up the same at any frame rate.
		var rate_at_start := get_current_regen_rate()
		_regen_elapsed += regen_delta
		var rate := (rate_at_start + get_current_regen_rate()) * 0.5
		_current_sp = minf(_max_sp, _current_sp + rate * regen_delta)
		if _current_sp != previous_sp:
			stamina_changed.emit(_current_sp, _max_sp)


# helpers
func get_current_sp() -> float:
	return _current_sp


func set_current_sp(value: float) -> void:
	if not _configured or not is_finite(value):
		return
	_current_sp = clampf(value, 0.0, _max_sp)
	stamina_changed.emit(_current_sp, _max_sp)


func get_max_sp() -> float:
	return _max_sp
