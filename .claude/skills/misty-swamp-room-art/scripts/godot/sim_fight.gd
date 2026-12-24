## Plays the fights of one Misty room the way a plain player would, to compare rooms by
## difficulty: Foxy walks straight at the nearest enemy and holds the normal attack, aiming
## with a fake mouse event, never dashes, dodges or drinks. Enemies deal real damage. Passive
## raids are entered and raid pillars are struck once. Foxy gets `SIM_HP` so she always clears
## the room: HP lost is the damage a player who never dodges would take, an upper bound to
## compare rooms with each other, not a number of hearts.
## Prints `SIM_JSON {...}` with hp lost, deaths, seconds and kills.
##
## godot --path . --resolution 1280x720 --script <this> -- <room scene>
extends SceneTree

const SETTLE_FRAMES := 60
const LIMIT_SECONDS := 120.0
const QUIET_SECONDS := 3.0
const REACH_METERS := 1.3
const STAND_METERS := 0.9
const ARRIVE_METERS := 0.35
const AIM_DOT := 0.8
const STUCK_SECONDS := 2.5
const STUCK_MIN_METERS := 0.3
const GIVE_UP_SECONDS := 12.0
const ENTER_RAID_SECONDS := 1.5
const ATTACK_TAP_FRAMES := 2
const SIM_HP := 1000.0
const SIM_HP_SOURCE := &"sim_fight"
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


func _initialize() -> void:
	var scene_path: String = OS.get_cmdline_user_args()[0]
	change_scene_to_file.call_deferred(scene_path)
	for _wait in SETTLE_FRAMES:
		await process_frame
	_foxy = get_first_node_in_group(&"player") as Player
	var real_max := _foxy.hp.get_max_hp()
	_foxy.hp.set_max_hp_modifier(SIM_HP_SOURCE, SIM_HP)
	_foxy.hp.set_current_hp(_foxy.hp.get_max_hp())
	_foxy.hp.hp_changed.connect(_on_hp_changed.bind([_foxy.hp.get_current_hp()]))
	_foxy.hp.died.connect(func() -> void: _deaths += 1)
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
			"SIM dbg %s d %.2f hp %s foxy %.1f busy %s" % [
				_target.name, to_enemy.length(), _target.get("hp").call("get_current_hp")
				if _target.get("hp") != null else "?", _foxy.hp.get_current_hp(),
				_foxy.weapon_controller.busy
			]
		)
	# The game aims at the OS cursor, which this script leaves alone: stand so that the enemy
	# lies along the current aim instead.
	var aim := _aim_direction()
	var stand := _target.global_position - aim * STAND_METERS
	var to_stand := stand - _foxy.global_position
	to_stand.y = 0.0
	var lined_up := to_enemy.length() <= REACH_METERS and aim.dot(to_enemy.normalized()) > AIM_DOT
	if not lined_up and to_stand.length() > ARRIVE_METERS:
		_walk(to_stand.normalized(), delta)
		Input.action_release(_foxy.attack_action)
	else:
		_walk(Vector3.ZERO, delta)
		# Tap rather than hold: the dagger does not repeat while held.
		if _frame % (ATTACK_TAP_FRAMES * 2) < ATTACK_TAP_FRAMES:
			Input.action_press(_foxy.attack_action)
		else:
			Input.action_release(_foxy.attack_action)
	return true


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


func _aim_direction() -> Vector3:
	var camera := root.get_camera_3d()
	var fallback := _foxy.last_facing_direction.slide(Vector3.UP).normalized()
	if camera == null:
		return fallback
	var mouse := root.get_mouse_position()
	var plane := Plane(Vector3.UP, _foxy.global_position.y)
	var point: Variant = plane.intersects_ray(
		camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)
	)
	if point == null:
		return fallback
	var direction: Vector3 = (point - _foxy.global_position).slide(Vector3.UP)
	return fallback if direction.length() < 0.2 else direction.normalized()


func _release_all() -> void:
	for action: String in MOVES:
		Input.action_release(action)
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
