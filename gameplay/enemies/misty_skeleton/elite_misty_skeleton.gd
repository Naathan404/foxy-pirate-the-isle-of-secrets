class_name EliteMistySkeleton
extends MistySkeleton
## Strikes several times in a row, never the same twice running, and learns fast how its target
## dodges. Every few attacks it splits into mirages of itself that strike as well; only their
## paler flame gives them away.

@export_group("Elite Mirage")
@export_range(1, 20, 1) var attacks_before_mirage := 3
@export_range(1, 5, 1) var mirage_count := 2
@export_range(1.5, 10.0, 0.1, "suffix:m") var mirage_distance := 5.5
## Its flame splits and the parts circle around the target for this long.
@export_range(0.5, 8.0, 0.05, "suffix:s") var mirage_circle_duration := 2.8
@export_range(1.0, 10.0, 0.1, "suffix:m") var mirage_circle_radius := 4.2
@export_range(0.0, 4.0, 0.05) var mirage_circle_turns := 1.0
## All figures just stand there, open to attack, before the first of them strikes.
@export_range(0.0, 6.0, 0.05, "suffix:s") var mirage_standoff := 0.8
## They strike one after another, with this much rest in between.
@export_range(0.0, 6.0, 0.05, "suffix:s") var mirage_turn_gap := 0.45
## Hits it takes to blow one mirage away.
@export_range(1, 20, 1) var mirage_hits := 3
## How long a hit on the real one among its mirages leaves it exposed.
@export_range(0.1, 6.0, 0.1, "suffix:s") var mirage_break_exposure := 2.0

var _attacks_done := 0


func finish_attack() -> void:
	super()
	_attacks_done += 1


func pick_next_state() -> StringName:
	if _attacks_done >= attacks_before_mirage and has_target():
		_attacks_done = 0
		return &"mirage"
	return super()


## The hit that found the real one: the spell breaks and it stands exposed.
func break_mirage() -> void:
	cooldown_remaining = maxf(cooldown_remaining, attack_cooldown)
	expose(mirage_break_exposure)
