class_name MistyBloodTide
extends MistyRhythmZone
## A hollow of the blood lake that floods on a beat (Misty room 44): while the blood is up,
## everyone standing in it, Foxy and enemies alike, loses health every second. Lure enemies
## into the hollow just before it floods; wait on the high ground between hollows.

@export_range(0.0, 20.0, 0.25) var player_damage_per_tick_hp: float = 1.0
@export_range(0.0, 50.0, 0.5) var enemy_damage_per_tick_hp: float = 3.0
@export_range(0.2, 5.0, 0.05, "suffix:s") var tick_seconds: float = 1.5
## Scales the hit recoil, which pushes away from the hollow's centre: a nudge toward dry ground.
@export_range(0.0, 2.0, 0.05) var knockback_multiplier: float = 0.4

var _tick_left := 0.0


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	if new_phase == Phase.ACTIVE:
		# The first tick lands as the blood arrives, so stepping in late still costs.
		_tick_left = 0.0


func _while_active(delta: float) -> void:
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left = tick_seconds
	for body: Node3D in bodies_inside():
		if body is Player:
			var damage := _make_damage(player_damage_per_tick_hp, global_position)
			damage.knockback_multiplier = knockback_multiplier
			(body as Player).receive_damage(damage)
		elif body is EnemyBase:
			(body as EnemyBase).receive_damage(
				_make_damage(enemy_damage_per_tick_hp, global_position)
			)
