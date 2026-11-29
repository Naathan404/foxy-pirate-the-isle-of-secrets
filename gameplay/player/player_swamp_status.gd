class_name PlayerSwampStatus
extends RefCounted
## Tracks swamp-flora buffs, mud state, dash-lock sources, and surface speed modifiers.

var speed_boost_multiplier: float = 1.0
var _dash_block_sources: Dictionary[int, bool] = {}
var _mud_sources: Dictionary[int, bool] = {}
var _surface_move_modifiers: Dictionary[int, float] = {}


func apply_mist_vision(player: Player, duration_seconds: float) -> void:
	if player.dead or duration_seconds <= 0.0:
		return
	player.mist_vision_remaining = maxf(player.mist_vision_remaining, duration_seconds)
	player.mist_vision_started.emit(player.mist_vision_remaining)


func apply_speed_boost(player: Player, duration_seconds: float, multiplier: float) -> void:
	if player.dead or duration_seconds <= 0.0 or multiplier <= 1.0:
		return
	player.speed_boost_remaining = maxf(player.speed_boost_remaining, duration_seconds)
	speed_boost_multiplier = maxf(speed_boost_multiplier, multiplier)
	player.speed_boost_started.emit(player.speed_boost_remaining, speed_boost_multiplier)


func has_speed_boost(player: Player) -> bool:
	return not player.dead and player.speed_boost_remaining > 0.0 and speed_boost_multiplier > 1.0


func set_dash_blocked_by(player: Player, source_id: int, is_blocked: bool) -> void:
	if is_blocked:
		_dash_block_sources[source_id] = true
		player.dash_buffer_remaining = 0.0
	else:
		_dash_block_sources.erase(source_id)


func is_dash_blocked(player: Player) -> bool:
	if player.dead or has_speed_boost(player):
		return false
	return not _dash_block_sources.is_empty()


func set_in_mud_by(source_id: int, in_mud: bool) -> void:
	if in_mud:
		_mud_sources[source_id] = true
	else:
		_mud_sources.erase(source_id)


func is_in_mud(player: Player) -> bool:
	return not player.dead and not _mud_sources.is_empty()


func set_surface_move_modifier(source_id: int, multiplier: float, min_mult: float) -> void:
	_surface_move_modifiers[source_id] = clampf(multiplier, min_mult, 1.5)


func clear_surface_move_modifier(source_id: int) -> void:
	_surface_move_modifiers.erase(source_id)


func step_timers(player: Player, delta: float) -> void:
	var had_mist_vision := player.mist_vision_remaining > 0.0
	player.mist_vision_remaining = maxf(0.0, player.mist_vision_remaining - delta)
	if had_mist_vision and player.mist_vision_remaining <= 0.0:
		player.mist_vision_ended.emit()
	var had_speed_boost := player.speed_boost_remaining > 0.0
	player.speed_boost_remaining = maxf(0.0, player.speed_boost_remaining - delta)
	if player.speed_boost_remaining <= 0.0:
		speed_boost_multiplier = 1.0
		if had_speed_boost:
			player.speed_boost_ended.emit()


func reset(player: Player) -> void:
	var had_mist_vision := player.mist_vision_remaining > 0.0
	var had_speed_boost := player.speed_boost_remaining > 0.0
	player.mist_vision_remaining = 0.0
	player.speed_boost_remaining = 0.0
	speed_boost_multiplier = 1.0
	_dash_block_sources.clear()
	_mud_sources.clear()
	_surface_move_modifiers.clear()
	if had_mist_vision:
		player.mist_vision_ended.emit()
	if had_speed_boost:
		player.speed_boost_ended.emit()


func get_move_speed_multiplier(player: Player) -> float:
	if has_speed_boost(player):
		return speed_boost_multiplier
	var surface_mult := 1.0
	for mult: float in _surface_move_modifiers.values():
		surface_mult = minf(surface_mult, mult)
	return surface_mult
