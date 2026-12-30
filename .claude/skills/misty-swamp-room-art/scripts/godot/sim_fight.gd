## Plays the fights of one Misty room the way a plain player would, to compare rooms by
## difficulty: Foxy walks round trees and water to the nearest enemy, aims at it with a fake
## pointer (headless only) and keeps striking. She never dashes, dodges or drinks. Enemies deal
## real damage. Passive raids are entered and raid pillars are struck once. Foxy gets `SIM_HP` so
## she always clears the room: HP lost is the damage a player who never dodges would take, an
## upper bound to compare rooms with each other, not a number of hearts.
## Prints `SIM_JSON {...}` with hp lost, deaths, seconds and kills.
##
## godot --headless --fixed-fps 60 --path . --script <this> -- <room scene>
extends SceneTree

const SETTLE_FRAMES := 60
const LIMIT_SECONDS := 120.0
const QUIET_SECONDS := 3.0
const REACH_METERS := 1.3
## A big body keeps Foxy farther out: she strikes from here once she can walk no closer.
const TOUCH_METERS := 2.0
const TOUCH_SECONDS := 0.15
const STUCK_SECONDS := 2.5
const STUCK_MIN_METERS := 0.3
const GIVE_UP_SECONDS := 12.0
const ENTER_RAID_SECONDS := 1.5
const ATTACK_TAP_FRAMES := 2
const SIM_HP := 1000.0
const SIM_HP_SOURCE := &"sim_fight"
## Grid used to walk round trees, ruins and water.
const CELL_METERS := 0.5
const HALF_EXTENT_CELLS := 60
const FOXY_RADIUS_METERS := 0.4
const PROBE_HEIGHT_METERS := 0.75
const FLOOR_MAX_Y := 0.6
const REPATH_SECONDS := 0.3
## Lessons that would stop Foxy to talk.
const STORY_FLAGS: Array[StringName] = [&"pico_misty_plants_taught"]
const MOVES := ["left", "right", "up", "down"]

var _foxy: Player
var _hp_lost := 0.0
var _deaths := 0
var _kills := 0
var _seen: Dictionary = {}
var _target: EnemyBase
var _target_seconds := 0.0
var _given_up: Dictionary = {}
var _unreached := 0
var _stuck_seconds := 0.0
var _last_spot := Vector3.ZERO
var _side := 1.0
var _frame := 0
var _grid := AStarGrid2D.new()
var _path: PackedVector2Array = []
var _repath_left := 0.0


func _initialize() -> void:
	var scene_path: String = OS.get_cmdline_user_args()[0]
	change_scene_to_file.call_deferred(scene_path)
	for _wait in SETTLE_FRAMES:
		await process_frame
	_foxy = get_first_node_in_group(&"player") as Player
	for flag in STORY_FLAGS:
		root.get_node("GameManager").set_story_flag(flag)
	var real_max := _foxy.hp.get_max_hp()
	_foxy.hp.set_max_hp_modifier(SIM_HP_SOURCE, SIM_HP)
	_foxy.hp.set_current_hp(_foxy.hp.get_max_hp())
	_foxy.hp.hp_changed.connect(_on_hp_changed.bind([_foxy.hp.get_current_hp()]))
	_foxy.hp.died.connect(func() -> void: _deaths += 1)
	_build_grid()
	await _enter_raids()
	_strike_raid_pillars()
	var elapsed := 0.0
	var quiet := 0.0
	while elapsed < LIMIT_SECONDS and _deaths == 0:
		await physics_frame
		var delta := root.get_physics_process_delta_time()
		elapsed += delta
		var busy := _step(delta)
		for stage: RaidStage in current_scene.find_children("*", "RaidStage", true, false):
			if stage.get("_active") == true and not stage.is_cleared():
				busy = true
		quiet = 0.0 if busy else quiet + delta
		if quiet >= QUIET_SECONDS:
			break
	_release_all()
	var room := scene_path.get_file().get_basename()
	var report := {
		"room": room,
		"hp_lost": snappedf(_hp_lost, 0.1),
		"max_hp": real_max,
		"deaths": _deaths,
		"seconds": snappedf(elapsed - quiet, 0.1),
		"kills": _kills,
		"enemies": _seen.size(),
		"gave_up": _unreached + _given_up.size(),
		"timed_out": elapsed >= LIMIT_SECONDS,
	}
	print("SIM_JSON %s" % JSON.stringify(report))
	quit()


func _on_hp_changed(current: float, _max_hp: float, last: Array) -> void:
	if current < last[0]:
		_hp_lost += last[0] - current
	last[0] = current


## One physics frame of play. Returns whether an enemy is still alive.
func _step(delta: float) -> bool:
	_frame += 1
	var alive: Array[EnemyBase] = []
	for enemy: EnemyBase in current_scene.find_children("*", "EnemyBase", true, false):
		if not _seen.has(enemy):
			_seen[enemy] = true
			enemy.tree_exiting.connect(func() -> void: _kills += 1)
			if not OS.get_environment("SIM_DEBUG").is_empty():
				enemy.damaged.connect(func(hp: float) -> void: print("SIM hit %s %.1f" % [enemy.name, hp]))
		if not enemy.dead:
			alive.append(enemy)
	if alive.is_empty():
		_release_all()
		return false
	if _target == null or not is_instance_valid(_target) or _target.dead:
		_target = _nearest(alive)
		_target_seconds = 0.0
	if _target == null:
		# Every enemy left was out of reach once: try them all again.
		_unreached += _given_up.size()
		_given_up.clear()
		_target = _nearest(alive)
	if _target == null:
		_release_all()
		return true
	_target_seconds += delta
	if _target_seconds > GIVE_UP_SECONDS:
		_given_up[_target] = true
		_target = null
		return true
	var to_enemy := _target.global_position - _foxy.global_position
	to_enemy.y = 0.0
	if not OS.get_environment("SIM_DEBUG").is_empty() and _frame % 30 == 0:
		print(
			"SIM dbg %s at %.1v foxy %.1v path %d hp %s foxy %.1f busy %s" % [
				_target.name, _target.global_position, _foxy.global_position,
				_path.size(), _target.get("hp").call("get_current_hp")
				if _target.get("hp") != null else "?", _foxy.hp.get_current_hp(),
				_foxy.weapon_controller.busy
			]
		)
	_aim_at(_target.global_position)
	var touching := to_enemy.length() <= TOUCH_METERS and _stuck_seconds > TOUCH_SECONDS
	if to_enemy.length() > REACH_METERS and not touching:
		_walk(_way_to(_target.global_position, delta), delta)
		Input.action_release(_foxy.attack_action)
	else:
		_release_moves()
		# Tap rather than hold: the dagger does not repeat while held.
		if _frame % (ATTACK_TAP_FRAMES * 2) < ATTACK_TAP_FRAMES:
			Input.action_press(_foxy.attack_action)
		else:
			Input.action_release(_foxy.attack_action)
	return true


## Marks the cells Foxy fits in: floor under them and no wall, tree or deep water.
func _build_grid() -> void:
	_grid.region = Rect2i(
		-HALF_EXTENT_CELLS, -HALF_EXTENT_CELLS, HALF_EXTENT_CELLS * 2, HALF_EXTENT_CELLS * 2
	)
	_grid.cell_size = Vector2.ONE * CELL_METERS
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var space := (current_scene as Node3D).get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = FOXY_RADIUS_METERS
	query.collision_mask = CombatLayers.WORLD | CombatLayers.PLAYER_BOUNDARY
	for x in range(-HALF_EXTENT_CELLS, HALF_EXTENT_CELLS):
		for z in range(-HALF_EXTENT_CELLS, HALF_EXTENT_CELLS):
			var at := Vector3(x * CELL_METERS, PROBE_HEIGHT_METERS, z * CELL_METERS)
			var ray := PhysicsRayQueryParameters3D.create(
				at + Vector3.UP * 2.0, at + Vector3.DOWN * 3.0, CombatLayers.WORLD
			)
			var floor_hit := space.intersect_ray(ray)
			query.transform = Transform3D(Basis.IDENTITY, at)
			var solid: bool = (
				floor_hit.is_empty()
				or floor_hit.position.y > FLOOR_MAX_Y
				or not space.intersect_shape(query, 1).is_empty()
			)
			_grid.set_point_solid(Vector2i(x, z), solid)


## Direction of the next step towards `target`, round whatever is in the way.
func _way_to(target: Vector3, delta: float) -> Vector3:
	_repath_left -= delta
	var here := Vector2(_foxy.global_position.x, _foxy.global_position.z)
	if _repath_left <= 0.0:
		_repath_left = REPATH_SECONDS
		var from := _open_cell(_foxy.global_position)
		_path = _grid.get_point_path(from, _open_cell(target), true)
	while not _path.is_empty() and _path[0].distance_to(here) < CELL_METERS:
		_path.remove_at(0)
	var next := Vector2(target.x, target.z) if _path.is_empty() else _path[0]
	var step := next - here
	return Vector3(step.x, 0.0, step.y).normalized()


func _open_cell(at: Vector3) -> Vector2i:
	var limit := HALF_EXTENT_CELLS - 1
	var cell := Vector2i(roundi(at.x / CELL_METERS), roundi(at.z / CELL_METERS))
	cell = cell.clampi(-limit, limit)
	for radius in range(0, 8):
		for dx in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				var near := (cell + Vector2i(dx, dz)).clampi(-limit, limit)
				if maxi(absi(dx), absi(dz)) == radius and not _grid.is_point_solid(near):
					return near
	return cell


func _nearest(alive: Array[EnemyBase]) -> EnemyBase:
	var best: EnemyBase = null
	var best_distance := INF
	for enemy in alive:
		if _given_up.has(enemy):
			continue
		var distance := enemy.global_position.distance_to(_foxy.global_position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _walk(direction: Vector3, delta: float) -> void:
	var moved := _foxy.global_position.distance_to(_last_spot)
	_last_spot = _foxy.global_position
	if direction.is_zero_approx():
		_stuck_seconds = 0.0
	elif moved < STUCK_MIN_METERS * delta:
		_stuck_seconds += delta
	else:
		_stuck_seconds = maxf(_stuck_seconds - delta, 0.0)
	if _stuck_seconds > STUCK_SECONDS:
		# Blocked by a prop or the water: sidestep for a moment.
		direction = direction.cross(Vector3.UP) * _side
		if _stuck_seconds > STUCK_SECONDS * 2.0:
			_side = -_side
			_stuck_seconds = 0.0
	var camera := root.get_camera_3d()
	var right := Vector3.RIGHT
	var back := Vector3.BACK
	if camera != null:
		right = camera.global_basis.x.slide(Vector3.UP).normalized()
		back = camera.global_basis.z.slide(Vector3.UP).normalized()
	var x := direction.dot(right)
	var y := direction.dot(back)
	_press("right", maxf(x, 0.0))
	_press("left", maxf(-x, 0.0))
	_press("down", maxf(y, 0.0))
	_press("up", maxf(-y, 0.0))


func _press(action: String, strength: float) -> void:
	if strength > 0.05:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


## Moves the pointer over the enemy. Only a headless game reads the pointer from input events.
func _aim_at(target: Vector3) -> void:
	var camera := root.get_camera_3d()
	if camera == null or camera.is_position_behind(target):
		return
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_screen_transform() * camera.unproject_position(target)
	motion.global_position = motion.position
	Input.parse_input_event(motion)


func _release_moves() -> void:
	for action: String in MOVES:
		Input.action_release(action)


func _release_all() -> void:
	_release_moves()
	if _foxy != null:
		Input.action_release(_foxy.attack_action)


func _enter_raids() -> void:
	for stage: RaidStage in current_scene.find_children("*", "RaidStage", true, false):
		if stage.is_cleared() or stage.manual_activation or stage.activation_area == null:
			continue
		var area := stage.activation_area
		_foxy.global_position = Vector3(
			area.global_position.x, _foxy.global_position.y, area.global_position.z
		)
		await create_timer(ENTER_RAID_SECONDS).timeout


## Raid and guardian pillars start their fights when struck.
func _strike_raid_pillars() -> void:
	for pillar: Node in current_scene.find_children("*", "", true, false):
		var script := pillar.get_script() as Script
		if script == null:
			continue
		var path := script.resource_path
		if path.contains("raid_pillar") or path.contains("encounter_pillar") or path.contains("guardian"):
			var hit := DamageContext.new()
			hit.source = _foxy
			hit.target = pillar
			hit.source_team = CombatTeams.PLAYER
			hit.amount_hp = 1.0
			hit.base_amount_hp = 1.0
			hit.origin = _foxy.global_position
			if pillar.has_method("receive_damage"):
				pillar.call("receive_damage", hit)
