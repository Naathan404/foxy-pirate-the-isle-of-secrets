class_name PlayerPerformance
extends Node
## Decides when Foxy acts something out: resting, celebrating, respawning, dancing, or fidgeting
## after standing still. PlayerVisual plays the clips and drops them for any real action.

signal emote_choice_cancelled

const TIRED: Array[StringName] = [&"G1_Tired"]
const INTERACT: Array[StringName] = [&"G1_Interact"]
const SPAWN: Array[StringName] = [&"G1_Spawn"]
const CELEBRATE: Array[StringName] = [&"G1_Victory", &"G1_Victory_Loop"]
const SIT: Array[StringName] = [&"G1_Rest_Start", &"G1_Rest_Loop"]
const SIT_AND_COOK: Array[StringName] = [
	&"G1_Rest_Start",
	&"G1_Rest_Loop",
	&"G1_Fish_Start",
	&"G1_Fish_Roast",
	&"G1_Fish_Roast",
	&"G1_Fish_Eat",
	&"G1_Rest_Loop",
]
## Sitting down happens once; everything after it repeats while the fire menu stays open.
const SIT_LOOP_FROM := 1
## The clip opens with the fish already cooked.
const EAT_AND_STAND_UP: Array[StringName] = [&"G1_Fish_Eat", &"G1_Rest_End"]
const STAND_UP: Array[StringName] = [&"G1_Rest_End"]
const ENEMY_GROUPS: Array[StringName] = [&"enemy", &"boss"]

@export var player: Player
@export var visual: PlayerVisual
@export var fidget_clips: Array[StringName] = [
	&"G1_Idle_Butterfly",
	&"G1_Idle_Coin",
	&"G1_Idle_Snooze",
]
@export_range(5.0, 120.0, 1.0, "suffix:s") var fidget_min_seconds := 15.0
@export_range(5.0, 120.0, 1.0, "suffix:s") var fidget_max_seconds := 22.0
## Same limit as the red low-health edge of the screen.
@export_range(0.01, 1.0, 0.01) var tired_health_ratio := 0.3
@export_range(0.0, 5.0, 0.1, "suffix:s") var tired_delay_seconds := 1.0
## Foxy only relaxes this long after the last hit, with no enemy inside the radius.
@export_range(0.0, 30.0, 0.5, "suffix:s") var calm_after_combat_seconds := 3.0
@export_range(0.0, 40.0, 0.5, "suffix:m") var calm_radius_meters := 12.0
## A victory waits this long for the player to stand still.
@export_range(0.0, 20.0, 0.5, "suffix:s") var celebration_window_seconds := 6.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var celebration_still_seconds := 0.25
## Controls return once Foxy has landed out of the respawn light.
@export_range(0.0, 3.0, 0.05, "suffix:s") var spawn_lock_seconds := 1.6

## Set by the emote wheel while it is open.
var choosing_emote := false
## Foxy is still inside the respawn light; she cannot walk out of it.
var spawning := false
## A scene that keeps Foxy still for its talks, like the prologue, lets her look tired through
## them while her health is low. Elsewhere being held still drops the tired clip, so a cutscene
## keeps the pose it gives her.
var tired_while_held := false
var _still_seconds := 0.0
var _since_combat_seconds := INF
var _celebration_remaining := 0.0
var _spawn_lock_remaining := 0.0
var _next_fidget_seconds := 0.0
var _last_fidget: StringName = &""
var _is_tired := false
var _is_fidgeting := false


func _ready() -> void:
	_next_fidget_seconds = randf_range(fidget_min_seconds, fidget_max_seconds)
	player.combat_activity.connect(_on_combat_activity)
	visual.performance_ended.connect(_on_performance_ended)
	get_node("/root/GameManager").player_respawned.connect(_on_player_respawned)


func _process(delta: float) -> void:
	_since_combat_seconds += delta
	_celebration_remaining = maxf(0.0, _celebration_remaining - delta)
	if _spawn_lock_remaining > 0.0:
		_spawn_lock_remaining -= delta
		if _spawn_lock_remaining <= 0.0:
			spawning = false
	var free := _is_standing_free()
	if not free and not (tired_while_held and _is_held_still()):
		_still_seconds = 0.0
		return
	if visual.is_performing():
		var celebrates := free and _celebration_remaining > 0.0 and (_is_tired or _is_fidgeting)
		if celebrates or (_is_tired and not _is_health_low()):
			visual.stop_performance()
		return
	_still_seconds += delta
	if not free:
		_try_look_tired()
	elif _celebration_remaining > 0.0:
		if _still_seconds >= celebration_still_seconds:
			_celebration_remaining = 0.0
			visual.play_performance(CELEBRATE)
	elif _is_health_low():
		_try_look_tired()
	elif _still_seconds >= _next_fidget_seconds and _is_calm():
		_play_fidget()


## Foxy ignores the controls while choosing an emote or arriving in the respawn light.
func holds_input() -> bool:
	return choosing_emote or spawning


## True while the tired clip plays and the current scene lets a talk keep it.
func keeps_tired_pose() -> bool:
	return tired_while_held and _is_tired and _is_health_low()


## Closes the emote wheel without playing anything.
func cancel_emote_choice() -> void:
	if choosing_emote:
		choosing_emote = false
		emote_choice_cancelled.emit()


## Whether the emote wheel may open: Foxy stands still, in control, with no fight around her.
func can_emote() -> bool:
	return _is_standing_free() and visual.can_perform() and _is_calm()


func play_emote(emote: FoxyEmote) -> bool:
	return can_emote() and visual.play_performance(emote.clips, emote.loop_from)


## Foxy cheers as soon as she stands still, unless the player moves on first.
func celebrate() -> void:
	_celebration_remaining = celebration_window_seconds


## Sits down by a campfire; only a safe one is worth cooking at.
func sit_down(safe: bool) -> void:
	visual.play_performance(SIT_AND_COOK if safe else SIT, SIT_LOOP_FROM)


## The meal after a rest that healed. `PlayerVisual.performance_ended` follows once Foxy is on her
## feet; returns false when this build cannot show it.
func eat_and_stand_up() -> bool:
	return visual.play_performance(EAT_AND_STAND_UP)


func stand_up() -> void:
	visual.play_performance(STAND_UP)


## Reaches out to whatever was just used; skipped while Foxy walks or acts something else out.
func reach_out() -> void:
	if _is_in_idle_state() and not visual.is_performing():
		visual.play_performance(INTERACT)


func _on_player_respawned() -> void:
	if player.dead or not visual.play_performance(SPAWN):
		return
	spawning = true
	_spawn_lock_remaining = spawn_lock_seconds


func _on_performance_ended() -> void:
	_is_tired = false
	_is_fidgeting = false
	_still_seconds = 0.0
	_spawn_lock_remaining = 0.0
	spawning = false


func _on_combat_activity() -> void:
	_since_combat_seconds = 0.0


func _try_look_tired() -> void:
	if _is_health_low() and _still_seconds >= tired_delay_seconds:
		_is_tired = visual.play_performance(TIRED, 0)


func _play_fidget() -> void:
	var choices := fidget_clips.filter(
		func(clip: StringName) -> bool: return clip != _last_fidget
	)
	_next_fidget_seconds = randf_range(fidget_min_seconds, fidget_max_seconds)
	if choices.is_empty():
		return
	_last_fidget = choices.pick_random()
	var chain: Array[StringName] = [_last_fidget]
	_is_fidgeting = visual.play_performance(chain)


func _is_in_idle_state() -> bool:
	return (
		not player.dead
		and is_instance_valid(player.fsm)
		and player.fsm.current_state != null
		and player.fsm.current_state == player.fsm.states.get("idle")
	)


func _is_standing_free() -> bool:
	return _is_held_still() and not player.blocked and not player.dialogue_restricted


## Standing on the spot, whether the player or a scene holds her there.
func _is_held_still() -> bool:
	return (
		_is_in_idle_state()
		and not player.falling_into_void
		and not player.is_charm_casting()
		and player.move_direction.is_zero_approx()
		and player.scripted_move_direction.is_zero_approx()
	)


func _is_health_low() -> bool:
	return player.hp.get_current_hp() <= player.hp.get_max_hp() * tired_health_ratio


func _is_calm() -> bool:
	if _since_combat_seconds < calm_after_combat_seconds:
		return false
	for group in ENEMY_GROUPS:
		for node: Node in get_tree().get_nodes_in_group(group):
			var enemy := node as Node3D
			if enemy == null or not enemy.is_visible_in_tree() or enemy.get(&"dead") == true:
				continue
			var distance := enemy.global_position.distance_to(player.global_position)
			if distance <= calm_radius_meters:
				return false
	return true
