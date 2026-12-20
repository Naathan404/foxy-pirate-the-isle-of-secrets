class_name PlayerSwampStatus
extends RefCounted
## Tracks swamp-flora buffs, mud state, dash-lock sources, and surface speed modifiers.

var permanent_move_speed_multiplier: float = 1.0
## A rest on a Misty park bench: a small speed bonus for a while. 1 = none.
var rest_move_speed_multiplier: float = 1.0
var rest_remaining: float = 0.0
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
	if player.dead or duration_seconds <= 0.0 or multiplier < 1.0:
		return
	player.speed_boost_remaining = maxf(player.speed_boost_remaining, duration_seconds)
	speed_boost_multiplier = maxf(speed_boost_multiplier, multiplier)
	player.speed_boost_started.emit(player.speed_boost_remaining, speed_boost_multiplier)


func apply_rest(duration_seconds: float, multiplier: float) -> void:
	rest_remaining = maxf(rest_remaining, duration_seconds)
	rest_move_speed_multiplier = maxf(rest_move_speed_multiplier, multiplier)


func has_speed_boost(player: Player) -> bool:
	return not player.dead and player.speed_boost_remaining > 0.0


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
	rest_remaining = maxf(0.0, rest_remaining - delta)
	if rest_remaining <= 0.0:
		rest_move_speed_multiplier = 1.0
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


func get_move_speed(player: Player, snare_multiplier: float) -> float:
	if player.data == null:
		return 0.0
	var stats: Dictionary[StringName, float] = {
		&"move_speed_flat": 0.0,
		&"move_speed_multiplier": 1.0,
	}
	if is_instance_valid(player.charm_socket_manager):
		player.charm_socket_manager.modify_stats(stats)
	var status_speed_mult := _status_move_speed_multiplier(player, snare_multiplier)
	var swamp_mult := get_move_speed_multiplier(player)
	# Thứ tự stat: base -> tổng flat -> tích multiplier -> clamp.
	return maxf(
		0.0,
		(
			(player.data.move_speed + stats[&"move_speed_flat"])
			* stats[&"move_speed_multiplier"]
			* permanent_move_speed_multiplier
			* rest_move_speed_multiplier
			* player.environment_move_speed_multiplier
			* status_speed_mult
			* swamp_mult
		)
	)


func _status_move_speed_multiplier(player: Player, snare_multiplier: float) -> float:
	# Wind Surge shrugs off every enemy slow; poison damage and the other effects still apply.
	if player.has_speed_boost():
		return 1.0
	var mult := 1.0
	if player.is_poisoned():
		mult = minf(mult, player.poison_move_speed_multiplier)
	if player.is_dizzy():
		mult = minf(mult, player.dizzy_move_speed_multiplier)
	if player.is_snared():
		mult = minf(mult, snare_multiplier)
	return mult
