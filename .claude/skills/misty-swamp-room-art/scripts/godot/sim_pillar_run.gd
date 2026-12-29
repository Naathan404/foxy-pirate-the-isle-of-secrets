## Plays the Sustain pillars of one Misty room on foot, the way a player with only the dagger
## would: Foxy starts next to the first pillar, runs to each pillar in the shortest order with
## real input and strikes it once in reach. Reports whether every pillar glowed at the same
## time and how long the run took against the pillars' light time. Doused pillars and pillars
## that need another weapon are left out and counted.
## Prints `RUN_JSON {...}`.
##
## godot --path . --resolution 1280x720 --script <this> -- <room scene> [tries]
extends SceneTree

const SETTLE_FRAMES := 60
## From the pillar's centre: its body keeps Foxy about a metre away.
const REACH_METERS := 2.0
const TRY_LIMIT_SECONDS := 30.0
const STUCK_SECONDS := 1.0
const DAGGER := preload("res://data/weapon/weapon_dagger.tres")
const MOVES := ["left", "right", "up", "down"]

var _foxy: Player
var _last_spot := Vector3.ZERO
var _stuck := 0.0
var _side := 1.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var tries := int(args[1]) if args.size() > 1 else 3
	change_scene_to_file.call_deferred(args[0])
	for _wait in SETTLE_FRAMES:
		await process_frame
	_foxy = get_first_node_in_group(&"player") as Player
	var pillars: Array[MistySustainPillar] = []
	var skipped := 0
	for node: Node in current_scene.find_children("*", "MistySustainPillar", true, false):
		var pillar := node as MistySustainPillar
		if pillar.get("_doused") == true:
			skipped += 1
		else:
			pillars.append(pillar)
	pillars = pillars.filter(func(p: MistySustainPillar) -> bool: return is_instance_valid(p))
	var report := {
		"room": args[0].get_file().get_basename(),
		"pillars": pillars.size(),
		"skipped": skipped,
		"light_seconds": pillars[0].light_seconds if not pillars.is_empty() else 0.0,
		"tries": [],
	}
	if pillars.size() >= 2:
		for attempt in tries:
			report.tries.append(await _try(_order(pillars, attempt)))
	_release()
	print("RUN_JSON %s" % JSON.stringify(report))
	quit()


## Nearest-neighbour order, starting from a different pillar each try.
func _order(pillars: Array[MistySustainPillar], attempt: int) -> Array[MistySustainPillar]:
	var left := pillars.duplicate()
	var order: Array[MistySustainPillar] = [left.pop_at(attempt % left.size())]
	while not left.is_empty():
		var last := order[-1].global_position
		left.sort_custom(
			func(a: Node3D, b: Node3D) -> bool:
				return a.global_position.distance_to(last) < b.global_position.distance_to(last)
		)
		order.append(left.pop_front())
	return order


func _try(order: Array[MistySustainPillar]) -> Dictionary:
	for pillar in order:
		await _wait_dark(pillar)
	var start := order[0].global_position
	_foxy.global_position = Vector3(start.x + REACH_METERS * 0.5, _foxy.global_position.y, start.z)
	await physics_frame
	var elapsed := 0.0
	var first_hit := -1.0
	var all_lit := false
	for pillar in order:
		while elapsed < TRY_LIMIT_SECONDS:
			var to_pillar := pillar.global_position - _foxy.global_position
			to_pillar.y = 0.0
			if to_pillar.length() <= REACH_METERS:
				break
			_walk(to_pillar.normalized())
			await physics_frame
			elapsed += root.get_physics_process_delta_time()
		_release()
		if elapsed >= TRY_LIMIT_SECONDS:
			break
		pillar.receive_damage(_blow(pillar))
		if not OS.get_environment("RUN_DEBUG").is_empty():
			print(
				(
					"RUN hit %s at %.1f s from %s, lit %s"
					% [
						pillar.name,
						elapsed,
						_foxy.global_position.snapped(Vector3.ONE * 0.1),
						order.map(func(p: MistySustainPillar) -> bool: return p.is_lit())
					]
				)
			)
		if first_hit < 0.0:
			first_hit = elapsed
		if order.all(func(p: MistySustainPillar) -> bool: return p.is_lit()):
			all_lit = true
			break
	return {
		"all_lit": all_lit,
		"run_seconds": snappedf(elapsed - first_hit, 0.1),
		"timed_out": elapsed >= TRY_LIMIT_SECONDS,
	}


func _wait_dark(pillar: MistySustainPillar) -> void:
	var waited := 0.0
	while pillar.is_lit() and waited < pillar.light_seconds + 1.0:
		await physics_frame
		waited += root.get_physics_process_delta_time()


func _walk(direction: Vector3) -> void:
	var delta := root.get_physics_process_delta_time()
	var moved := _foxy.global_position.distance_to(_last_spot)
	_last_spot = _foxy.global_position
	_stuck = _stuck + delta if moved < 0.3 * delta else maxf(_stuck - delta, 0.0)
	if _stuck > STUCK_SECONDS:
		direction = direction.cross(Vector3.UP) * _side
		if _stuck > STUCK_SECONDS * 2.0:
			_side = -_side
			_stuck = 0.0
	var camera := root.get_camera_3d()
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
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


func _release() -> void:
	for action: String in MOVES:
		Input.action_release(action)


func _blow(pillar: Node3D) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = _foxy
	damage.target = pillar
	damage.source_team = CombatTeams.PLAYER
	damage.amount_hp = 1.0
	damage.base_amount_hp = 1.0
	damage.weapon_id = DAGGER.weapon_id
	damage.origin = _foxy.global_position
	return damage
