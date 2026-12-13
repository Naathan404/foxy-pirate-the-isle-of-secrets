class_name GiantStormshell
extends EliteHermitCrab
## Mini boss: an Elite Hermit that carries the storm. Every leg of its triple dash leaves a
## trail of bolts behind it. Its stun calls the Stormshell's triangle around it; below half HP
## bolts hunting Foxy take the triangle's place.

@export_group("Lightning Trail")
@export var trail_profile: StormStrikeProfile
@export_range(0.5, 8.0, 0.1, "suffix:m") var trail_spacing_meters: float = 2.6
@export_range(1, 8) var max_trail_strikes: int = 5

@export_group("Hunting Bolts")
@export var hunt_profile: StormStrikeProfile
@export_range(0.0, 1.0, 0.05) var hunt_health_ratio: float = 0.5
@export_range(1, 12) var hunt_strike_count: int = 5
@export_range(0.1, 3.0, 0.05, "suffix:s") var hunt_interval_seconds: float = 0.5

var _leg_start: Vector3
var _hunt_strikes_left: int = 0
var _hunt_wait_seconds: float = 0.0

@onready var storm_rod: StormRod = $StormRod


func _physics_process(delta: float) -> void:
	super(delta)
	if dead or _hunt_strikes_left <= 0:
		return
	_hunt_wait_seconds -= delta
	if _hunt_wait_seconds > 0.0:
		return
	_hunt_wait_seconds = hunt_interval_seconds
	_hunt_strikes_left -= 1
	var player := get_node("/root/GameManager").player as Player
	if is_instance_valid(player) and not player.dead:
		var at := player.global_position
		at.y = global_position.y
		storm_rod.strike_points([at], hunt_profile)


func on_dash_leg_started() -> void:
	_leg_start = global_position


func on_dash_leg_ended() -> void:
	var leg := global_position - _leg_start
	leg.y = 0.0
	var count := mini(floori(leg.length() / trail_spacing_meters), max_trail_strikes)
	var points: Array[Vector3] = []
	for index in count:
		points.append(_leg_start + leg.normalized() * trail_spacing_meters * index)
	storm_rod.strike_points(points, trail_profile)


func on_dash_stun_started() -> void:
	if hp.current_hp >= hp.get_max_hp() * hunt_health_ratio:
		storm_rod.call_triangle()
		return
	if _hunt_strikes_left <= 0:
		_hunt_strikes_left = hunt_strike_count
		_hunt_wait_seconds = 0.0
