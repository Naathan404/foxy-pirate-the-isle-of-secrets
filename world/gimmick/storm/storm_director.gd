class_name StormDirector
extends Node3D
## Room-owned schedule of `StormStrike`s. Three ways to choose where a volley lands:
## - AROUND_PLAYER: one strike leads Foxy's movement, the rest scatter around her, so standing
##   still is punished but the rings never trap her.
## - RODS: the storm picks one `LightningRod` at a time; the rod glows during the warning, so
##   the player can lure enemies next to it.
## - PATTERN: each child group of markers erupts together, in order, on a fixed beat that can
##   be learned (slag vents).
## Volleys pause while gameplay input is blocked (dialogue, transitions) and with the tree.

signal volley_started(number: int)
signal strike_landed(position: Vector3, hit_player: bool, hit_enemies: int)

enum Targeting { AROUND_PLAYER, RODS, PATTERN }

const PLAYER_GROUP := &"player"
const GROUND_RAY_UP_METERS := 6.0
const GROUND_RAY_DOWN_METERS := 12.0
## Attempts to find dry ground for one scattered strike before giving it up this volley.
const PLACEMENT_ATTEMPTS := 6
## A hit this close below Foxy's origin is a crate top or wall, not the ground she walks on.
const GROUND_BELOW_PLAYER_METERS := 0.35
## Short probe around a strike point to find a moving deck to attach the strike to.
const CARRIER_PROBE_METERS := 0.5

@export var profile: StormStrikeProfile
@export var targeting: Targeting = Targeting.AROUND_PLAYER
## Start on room load. Otherwise call `start()`, or link a `stage`.
@export var autostart: bool = true
## When set, the storm runs only while this raid stage is fighting.
@export var stage: RaidStage
## With `stage`: stay calm until this wave starts (1 = as soon as the stage starts).
@export_range(1, 16) var first_wave: int = 1
## When set, volleys only fire while this platform is travelling (a raft out at sea).
@export var only_while_travelling: MovingPlatform
## Optional escalation with `stage`: entry N sets `strikes_per_volley` when wave N+1 starts.
@export var strikes_by_wave: Array[int] = []
## Optional escalation with `stage`: entry N (min, max seconds) applies from wave N+1.
@export var interval_by_wave: Array[Vector2] = []
@export_range(0.0, 20.0, 0.1, "suffix:s") var initial_delay_seconds: float = 2.5
@export_range(0.5, 30.0, 0.1, "suffix:s") var min_interval_seconds: float = 3.5
@export_range(0.5, 30.0, 0.1, "suffix:s") var max_interval_seconds: float = 5.5

@export_group("Around Player")
@export_range(1, 8) var strikes_per_volley: int = 2
## Strikes after the first land within this distance of Foxy.
@export_range(0.0, 15.0, 0.1, "suffix:m") var scatter_radius_meters: float = 5.0
## Scattered strikes keep at least this far from each other and from the leading one.
@export_range(0.0, 10.0, 0.1, "suffix:m") var min_separation_meters: float = 3.2
## Share of the telegraph used to lead Foxy's current velocity with the first strike.
@export_range(0.0, 1.0, 0.05) var lead_fraction: float = 0.35
## Seconds between strikes inside one volley, so they crack in sequence.
@export_range(0.0, 1.0, 0.02, "suffix:s") var volley_stagger_seconds: float = 0.18

@export_group("Rods")
@export var rods: Array[LightningRod] = []

@export_group("Pattern")
## Each entry is a Node3D whose Marker3D children erupt together; played in order, looping.
@export var pattern_groups: Array[Node3D] = []

@export_group("Opening Strike")
## Optional demonstration: once Foxy comes within `opening_trigger_meters`, the storm hits this
## rod first (with `opening_profile`) before any ordinary volley, so the player sees the rule.
@export var opening_rod: LightningRod
@export var opening_profile: StormStrikeProfile
@export_range(1.0, 40.0, 0.5, "suffix:m") var opening_trigger_meters: float = 13.0

var running := false
var _opening_pending := false
var _countdown_seconds := 0.0
var _volleys := 0
var _last_rod: LightningRod
var _pattern_index := 0
var _player: Player
## Strikes still showing their warning ring, withdrawn by `stop()`.
var _pending_strikes: Array[StormStrike] = []


func _ready() -> void:
	if profile == null:
		push_error("StormDirector: assign a StormStrikeProfile.")
		return
	if stage != null:
		if first_wave <= 1:
			stage.started.connect(start)
		stage.cleared.connect(stop)
		stage.wave_started.connect(_on_wave_started)
	elif autostart:
		start()


func _process(delta: float) -> void:
	if not running:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
		if _player == null:
			return
	if _player.dead or _player.is_gameplay_input_blocked():
		return
	if is_instance_valid(only_while_travelling) and not only_while_travelling.is_traveling():
		_countdown_seconds = initial_delay_seconds
		return
	if _opening_pending:
		_try_opening_strike()
		return
	_countdown_seconds -= delta
	if _countdown_seconds > 0.0:
		return
	_countdown_seconds = randf_range(
		min_interval_seconds, maxf(min_interval_seconds, max_interval_seconds)
	)
	_fire_volley()


## Read by the loading screen's effect warmup: storms with the same looks need no second pass.
func get_warmup_key() -> String:
	var looks := PackedStringArray()
	for strike_profile: StormStrikeProfile in [profile, opening_profile]:
		if strike_profile != null:
			looks.append(str(strike_profile.look))
	return "storm:" + ",".join(looks)


## Read by the loading screen's effect warmup: one strike of each look this storm can call.
func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = []
	for strike_profile: StormStrikeProfile in [profile, opening_profile]:
		if strike_profile != null:
			visuals.append(StormStrike.build_warmup_visuals(strike_profile))
	return visuals


func start() -> void:
	if running:
		return
	running = true
	_countdown_seconds = initial_delay_seconds
	_opening_pending = is_instance_valid(opening_rod) and opening_profile != null


## Calms the storm at once: rings still warning are withdrawn, so nothing lands after a raid.
func stop() -> void:
	running = false
	for rod: LightningRod in rods:
		if is_instance_valid(rod):
			rod.cancel_charge()
	if is_instance_valid(opening_rod):
		opening_rod.cancel_charge()
	for strike: StormStrike in _pending_strikes:
		if is_instance_valid(strike):
			strike.cancel()
	_pending_strikes.clear()


## The storm thickens as the raid goes on (see `strikes_by_wave`, `interval_by_wave`).
func _on_wave_started(number: int) -> void:
	if number >= first_wave:
		start()
	var index := number - 1
	if index >= 0 and index < strikes_by_wave.size():
		strikes_per_volley = maxi(1, strikes_by_wave[index])
	if index >= 0 and index < interval_by_wave.size():
		min_interval_seconds = interval_by_wave[index].x
		max_interval_seconds = maxf(interval_by_wave[index].x, interval_by_wave[index].y)


func _try_opening_strike() -> void:
	if not is_instance_valid(opening_rod):
		_opening_pending = false
		return
	if _player.global_position.distance_to(opening_rod.global_position) > opening_trigger_meters:
		return
	_opening_pending = false
	_countdown_seconds = opening_profile.telegraph_seconds + initial_delay_seconds
	_charge_rod(opening_rod, opening_profile)


func _charge_rod(rod: LightningRod, strike_profile: StormStrikeProfile) -> void:
	rod.begin_charge(strike_profile.telegraph_seconds)
	var strike := _strike_at(rod.strike_point(), strike_profile)
	strike.struck.connect(rod.discharge.unbind(2), CONNECT_ONE_SHOT)


func _fire_volley() -> void:
	_volleys += 1
	volley_started.emit(_volleys)
	match targeting:
		Targeting.AROUND_PLAYER:
			_volley_around_player()
		Targeting.RODS:
			_volley_on_rod()
		Targeting.PATTERN:
			_volley_on_pattern()


func _volley_around_player() -> void:
	var lead := _player.velocity * profile.telegraph_seconds * lead_fraction
	lead.y = 0.0
	var first: Variant = _ground_point(_player.global_position + lead)
	if first == null:
		first = _ground_point(_player.global_position)
	var placed: Array[Vector3] = []
	if first != null:
		placed.append(first)
		_strike_at(first)
	for index: int in range(1, strikes_per_volley):
		var point: Variant = _scattered_point(placed)
		if point == null:
			continue
		placed.append(point)
		if volley_stagger_seconds > 0.0:
			await get_tree().create_timer(volley_stagger_seconds * index, false).timeout
			if not running:
				return
		_strike_at(point)


func _scattered_point(placed: Array[Vector3]) -> Variant:
	for attempt: int in PLACEMENT_ATTEMPTS:
		var angle := randf() * TAU
		var distance := randf_range(
			min_separation_meters, maxf(min_separation_meters, scatter_radius_meters)
		)
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * distance
		var point: Variant = _ground_point(_player.global_position + offset)
		if point == null:
			continue
		var clear := true
		for other: Vector3 in placed:
			if (point as Vector3).distance_to(other) < min_separation_meters:
				clear = false
				break
		if clear:
			return point
	return null


func _volley_on_rod() -> void:
	var choices: Array[LightningRod] = []
	for rod: LightningRod in rods:
		if is_instance_valid(rod) and rod != _last_rod:
			choices.append(rod)
	if choices.is_empty() and is_instance_valid(_last_rod):
		choices.append(_last_rod)
	if choices.is_empty():
		return
	var rod: LightningRod = choices.pick_random()
	_last_rod = rod
	_charge_rod(rod, profile)


func _volley_on_pattern() -> void:
	if pattern_groups.is_empty():
		return
	var group := pattern_groups[_pattern_index % pattern_groups.size()]
	_pattern_index += 1
	if not is_instance_valid(group):
		return
	for child: Node in group.get_children():
		var marker := child as Marker3D
		if marker != null:
			_strike_at(marker.global_position)


## `strike_profile` defaults to the director's own profile. A strike that lands on a moving
## deck (raft, platform) rides along with it, so its ring stays under the player.
func _strike_at(point: Vector3, strike_profile: StormStrikeProfile = null) -> StormStrike:
	var parent: Node = self
	var carrier := _moving_body_at(point)
	if carrier != null:
		parent = carrier
	var strike := StormStrike.spawn(parent, point, strike_profile if strike_profile else profile)
	_pending_strikes.append(strike)
	strike.struck.connect(
		func(hit_player: bool, hit_enemies: int) -> void:
			_pending_strikes.erase(strike)
			strike_landed.emit(strike.global_position, hit_player, hit_enemies)
	)
	return strike


func _moving_body_at(point: Vector3) -> AnimatableBody3D:
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * CARRIER_PROBE_METERS,
		point + Vector3.DOWN * CARRIER_PROBE_METERS,
		CombatLayers.WORLD
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as AnimatableBody3D


## Walkable ground below `point`, or null over water, voids and the tops of crates or walls.
func _ground_point(point: Vector3) -> Variant:
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * GROUND_RAY_UP_METERS,
		point + Vector3.DOWN * GROUND_RAY_DOWN_METERS,
		CombatLayers.WORLD
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var ground: Vector3 = hit.position
	if ground.y > _player.global_position.y - GROUND_BELOW_PLAYER_METERS:
		return null
	return ground
