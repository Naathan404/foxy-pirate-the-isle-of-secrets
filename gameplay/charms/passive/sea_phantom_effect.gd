extends CharmEffect

const FLAME_COLOR := Color(0.27, 1.0, 0.76)
const FLAME_HEIGHT_UNITS := 0.85
const FLAME_RADIUS_UNITS := 0.65

var _flights: Array[Flight] = []


func _physics_process(delta: float) -> void:
	for index: int in range(_flights.size() - 1, -1, -1):
		var flight := _flights[index]
		if _advance_flame(flight, delta):
			continue
		if is_instance_valid(flight.visual):
			flight.visual.queue_free()
		_flights.remove_at(index)


func on_equipped() -> void:
	runtime.counter = 0


func on_dash_started() -> void:
	if runtime.counter + 1 < definition.get_param_int(&"dash_threshold"):
		runtime.counter += 1
		return
	runtime.counter = 0
	var start := actor.global_position + Vector3.UP * FLAME_HEIGHT_UNITS
	var target := _nearest_enemy()
	var controller := actor.get("weapon_controller") as WeaponController
	var weapon := controller.equipped if is_instance_valid(controller) else null
	var attack := weapon.get_attack(&"normal") if weapon != null else null
	if not is_instance_valid(target) or attack == null:
		CharmVfx.spawn(actor.get_parent(), start, FLAME_COLOR, FLAME_RADIUS_UNITS)
		return
	var flight := Flight.new()
	flight.target = target
	flight.amount_hp = (
		weapon.get_forged_damage(attack.damage_hp, attack)
		* definition.get_param_float(&"damage_multiplier")
	)
	flight.visual = CharmVfx.spawn(
		actor.get_parent(),
		start,
		FLAME_COLOR,
		FLAME_RADIUS_UNITS,
		definition.get_param_float(&"flame_lifetime_seconds"),
		CharmVfx.Style.CHARGE
	)
	_flights.append(flight)


func cancel_active() -> void:
	for flight: Flight in _flights:
		if is_instance_valid(flight.visual):
			flight.visual.queue_free()
	_flights.clear()
	runtime.counter = 0


func _nearest_enemy() -> Node3D:
	var nearest: Node3D
	var nearest_distance := INF
	for candidate: Node in actor.get_tree().get_nodes_in_group(&"enemy"):
		var enemy := candidate as Node3D
		if not _is_alive(enemy):
			continue
		var distance := actor.global_position.distance_squared_to(enemy.global_position)
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest


func _advance_flame(flight: Flight, delta: float) -> bool:
	if not is_instance_valid(flight.visual) or flight.visual.is_queued_for_deletion():
		return false
	if not _is_alive(flight.target):
		return false
	var start := flight.visual.global_position
	var destination := flight.target.global_position + Vector3.UP * FLAME_HEIGHT_UNITS
	var speed := definition.get_param_float(&"flame_speed_units_per_second")
	var next := start.move_toward(destination, speed * delta)
	if not start.is_equal_approx(next):
		var query := PhysicsRayQueryParameters3D.create(start, next, CombatLayers.WORLD)
		if not actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return false
	flight.visual.global_position = next
	if next != destination:
		return true
	if _damage_target(flight.target, flight.amount_hp, start) > 0.0:
		CharmVfx.spawn(actor.get_parent(), destination, FLAME_COLOR, FLAME_RADIUS_UNITS)
	return false


func _is_alive(target: Node3D) -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if target is EnemyBase:
		return not (target as EnemyBase).dead
	return target is BossBase and not (target as BossBase).is_defeated()


class Flight:
	var visual: CharmVfx
	var target: Node3D
	var amount_hp := 0.0
