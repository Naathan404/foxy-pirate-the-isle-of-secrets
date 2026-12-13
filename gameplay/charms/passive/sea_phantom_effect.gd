extends CharmEffect

const FLAME_SCENE := preload("res://gameplay/charms/passive/sea_phantom_flame.tscn")
const FLAME_COLOR := Color(0.2, 1.0, 0.83)
const FLAME_OFFSET := Vector3(0.0, 0.85, 0.0)
const LAUNCH_RADIUS_UNITS := 1.55
const LAUNCH_SECONDS := 0.36
const LAUNCH_SURGE_RADIUS_UNITS := 1.3
const LAUNCH_SHAKE_PIXELS := 2.5
const LAUNCH_SHAKE_SECONDS := 0.10
const PHANTOM_SOUND := preload("res://assets/audio/charms/tide.wav")
const LAUNCH_VOLUME_DB := -7.0
const LAUNCH_PITCH := 0.82
const WALL_SPLASH_RADIUS_UNITS := 0.8
const HIT_RADIUS_UNITS := 1.65
const HIT_FLASH_SECONDS := 0.38
const HIT_SHARDS_RADIUS_UNITS := 1.1
const HIT_SHAKE_PIXELS := 5.5
const HIT_SHAKE_SECONDS := 0.16
const HITSTOP_SECONDS := 0.055
const HIT_WAVE_RADIUS_PIXELS := 132.0
const HIT_WAVE_STRENGTH := 0.014
const HIT_WAVE_SECONDS := 0.34
const HIT_VOLUME_DB := -4.0
const HIT_PITCH := 0.8

var _flights: Array[Flight] = []


func _physics_process(delta: float) -> void:
	for index: int in range(_flights.size() - 1, -1, -1):
		var flight := _flights[index]
		if _advance_flame(flight, delta):
			continue
		if is_instance_valid(flight.visual):
			flight.visual.dissipate()
		_flights.remove_at(index)


func on_equipped() -> void:
	runtime.counter = 0


func on_dash_started() -> void:
	if runtime.counter + 1 < definition.get_param_int(&"dash_threshold"):
		runtime.counter += 1
		return
	runtime.counter = 0
	var start := actor.global_position + FLAME_OFFSET
	var world := actor.get_parent() as Node3D
	CharmVfx.spawn(world, start, FLAME_COLOR, LAUNCH_RADIUS_UNITS, LAUNCH_SECONDS)
	CharmBlastVfx.burst(
		world,
		actor.global_position,
		CharmBlastVfx.Kind.TIDE,
		LAUNCH_SURGE_RADIUS_UNITS,
		FLAME_COLOR
	)
	CharmFeel.shake(actor, LAUNCH_SHAKE_PIXELS, LAUNCH_SHAKE_SECONDS)
	CharmFeel.sound(actor, PHANTOM_SOUND, start, LAUNCH_VOLUME_DB, LAUNCH_PITCH)
	var target := _nearest_target()
	var controller := actor.get("weapon_controller") as WeaponController
	var weapon := controller.equipped if is_instance_valid(controller) else null
	var attack := weapon.get_attack(&"normal") if weapon != null else null
	if not is_instance_valid(target) or attack == null:
		return
	var flight := Flight.new()
	flight.target = target
	flight.amount_hp = (
		weapon.get_forged_damage(attack.damage_hp, attack)
		* definition.get_param_float(&"damage_multiplier")
	)
	flight.seconds_remaining = definition.get_param_float(&"flame_lifetime_seconds")
	flight.visual = FLAME_SCENE.instantiate() as SeaPhantomFlame
	world.add_child(flight.visual)
	flight.visual.global_position = start
	flight.visual.face_direction(start.direction_to(target.global_position + FLAME_OFFSET))
	flight.visual.reset_physics_interpolation()
	_flights.append(flight)


func cancel_active() -> void:
	for flight: Flight in _flights:
		if is_instance_valid(flight.visual):
			flight.visual.queue_free()
	_flights.clear()
	runtime.counter = 0


func _nearest_target() -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	for candidate: Node in _combat_target_candidates():
		var target := candidate as Node3D
		if not _is_alive(target):
			continue
		var distance := actor.global_position.distance_squared_to(target.global_position)
		if distance < nearest_distance:
			nearest = target
			nearest_distance = distance
	return nearest


func _advance_flame(flight: Flight, delta: float) -> bool:
	if not is_instance_valid(flight.visual) or flight.visual.is_queued_for_deletion():
		return false
	if not _is_alive(flight.target) or flight.seconds_remaining <= 0.0:
		return false
	var start := flight.visual.global_position
	var destination := flight.target.global_position + FLAME_OFFSET
	var speed := definition.get_param_float(&"flame_speed_units_per_second")
	var step_seconds := minf(delta, flight.seconds_remaining)
	flight.seconds_remaining -= step_seconds
	var next := start.move_toward(destination, speed * step_seconds)
	if not start.is_equal_approx(next):
		var query := PhysicsRayQueryParameters3D.create(start, next, CombatLayers.WORLD)
		var wall_hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
		if not wall_hit.is_empty():
			var contact: Vector3 = wall_hit.position
			if TrainingDummy.from_movement_body(wall_hit.collider) == flight.target:
				destination = contact
				next = contact
			else:
				flight.visual.global_position = contact
				CharmVfx.spawn(actor.get_parent(), contact, FLAME_COLOR, WALL_SPLASH_RADIUS_UNITS)
				return false
		flight.visual.face_direction(start.direction_to(next))
	flight.visual.global_position = next
	if next != destination:
		return true
	if _damage_target(flight.target, flight.amount_hp, start) > 0.0:
		_play_impact(destination, flight.target)
	return false


func _play_impact(at: Vector3, target: Node3D) -> void:
	var world := actor.get_parent() as Node3D
	CharmVfx.spawn(world, at, FLAME_COLOR, HIT_RADIUS_UNITS, HIT_FLASH_SECONDS)
	CharmBlastVfx.burst(
		world, at - FLAME_OFFSET, CharmBlastVfx.Kind.SPARK, HIT_SHARDS_RADIUS_UNITS, FLAME_COLOR
	)
	CharmFeel.local_hitstop(actor, null, target, HITSTOP_SECONDS)
	CharmFeel.shake(actor, HIT_SHAKE_PIXELS, HIT_SHAKE_SECONDS)
	CharmFeel.shockwave(
		actor, at, FLAME_COLOR, HIT_WAVE_RADIUS_PIXELS, HIT_WAVE_STRENGTH, HIT_WAVE_SECONDS
	)
	CharmFeel.sound(actor, CharmFeel.IMPACT_SOUND, at, HIT_VOLUME_DB, HIT_PITCH)


func _is_alive(target: Node3D) -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if target is EnemyBase:
		return not (target as EnemyBase).dead
	return (
		target is TrainingDummy or (target is BossBase and not (target as BossBase).is_defeated())
	)


class Flight:
	var visual: SeaPhantomFlame
	var target: Node3D
	var amount_hp := 0.0
	var seconds_remaining := 0.0
