extends SceneTree
## The deal both Misty Skeletons offer: a strike that hits nothing leaves them exposed to extra
## damage, a strike that lands lets them slip away at once.

const SCENES: Array[String] = [
	"res://gameplay/enemies/misty_skeleton/misty_skeleton.tscn",
	"res://gameplay/enemies/misty_skeleton/elite_misty_skeleton.tscn",
]
const TIMEOUT_FRAMES := 900
const DODGE_METERS := 3.0
const TOLERANCE := 0.01
const HOVER_SECONDS := 2.0
const MAX_SINK_METERS := 0.02
const RUN_VELOCITY := Vector3(0.0, 0.0, 3.0)
const ESCAPE_POSITION := Vector3(60.0, 0.9, 0.0)
## Inside the ring that breaks out around it.
const RING_TARGET_METERS := 2.0
## How far inside or outside the drawn edge the feet are when the edge is tested.
const EDGE_MARGIN := 0.08
const EDGE_DELAY := 0.25
const CHOICE_ROUNDS := 40
## Long enough for every figure of a split to strike once.
const MIRAGE_ROUND_FRAMES := 840
## Longest time as a flame near a target.
const MAX_MIST_SECONDS := 4.0
## Well below the speed at which a room takes an enemy for falling into the void.
const MAX_FLAME_FALL := 0.5
const MAX_LEAD_ERROR := 0.1

var _failures := 0


class Target:
	extends CharacterBody3D
	var hit_count := 0

	func receive_damage(damage: DamageContext) -> float:
		hit_count += 1
		return damage.amount_hp


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	current_scene = arena
	var floor_body := StaticBody3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(40.0, 0.5, 40.0)
	floor_body.add_child(_make_collision(floor_shape))
	floor_body.position.y = -0.25
	arena.add_child(floor_body)
	for path: String in SCENES:
		await _check_hover(path)
		await _check_edges(path)
		for attack: int in _get_attacks(path):
			await _check_escape(path, attack)
			for dodges: bool in [false, true]:
				await _check_deal(path, attack, dodges)
		await _check_slip(path)
	await _check_mirages()
	await _check_mirage_escape()
	if _failures == 0:
		print("Misty Skeleton test passed.")
	quit(1 if _failures > 0 else 0)


## The normal one leaves the falling bones to the elite.
func _get_attacks(path: String) -> Array:
	var skeleton := (load(path) as PackedScene).instantiate() as MistySkeleton
	var attacks := MistySkeleton.Attack.values()
	_expect(
		skeleton.calls_bone_wall == (skeleton is EliteMistySkeleton),
		path.get_file() + " has the wrong set of attacks"
	)
	if not skeleton.calls_bone_wall:
		attacks.erase(MistySkeleton.Attack.BONE_WALL)
		for _round in CHOICE_ROUNDS:
			var attack := skeleton.choose_attack(true, Vector3.ZERO)
			_expect(attack in attacks, path.get_file() + " called the falling bones")
	skeleton.free()
	return attacks


## Waiting in the mist must not let it sink into the floor.
func _check_hover(path: String) -> void:
	var target := _make_target()
	current_scene.add_child(target)
	var skeleton := (load(path) as PackedScene).instantiate() as MistySkeleton
	# Long enough to hover without flying on.
	skeleton.haunt_seconds = HOVER_SECONDS * 2.0
	current_scene.add_child(skeleton)
	await create_timer(0.2).timeout
	skeleton.cooldown_remaining = HOVER_SECONDS * 2.0
	skeleton.enter_mist()
	skeleton.request_state(&"stalk", 99)
	await create_timer(HOVER_SECONDS).timeout
	_expect(skeleton.fsm.current_state.name == &"Stalk", path.get_file() + " stopped hovering")
	target.velocity = RUN_VELOCITY
	await create_timer(1.0).timeout
	var lead := skeleton.predict_target_spot(1.0) - target.global_position
	lead.y = 0.0
	_expect(
		lead.distance_to(RUN_VELOCITY) < MAX_LEAD_ERROR, "%s aimed %s" % [path.get_file(), lead]
	)
	# It expected a run, but the target stood still: the next strike leads less.
	skeleton.aim_strike(1.0)
	skeleton.learn_dodge()
	var learned := skeleton.predict_target_spot(1.0) - target.global_position
	learned.y = 0.0
	_expect(learned.length() < lead.length(), path.get_file() + " learned nothing")
	_expect(skeleton.global_position.y > -MAX_SINK_METERS, path.get_file() + " sank")
	skeleton.queue_free()
	target.queue_free()
	await create_timer(0.5).timeout


## A strike hurts right up to the edge of its warning circle and not a step further.
func _check_edges(path: String) -> void:
	var skeleton := (load(path) as PackedScene).instantiate() as MistySkeleton
	skeleton.detection_radius = 0.1
	skeleton.position = Vector3(-15.0, 0.0, 0.0)
	current_scene.add_child(skeleton)
	await create_timer(0.1).timeout
	for attack: int in MistySkeleton.Attack.values():
		for side: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3(-0.7071, 0.0, -0.7071)]:
			for margin: float in [-EDGE_MARGIN, EDGE_MARGIN]:
				var radius := _strike_at_origin(skeleton, attack)
				var target := _make_target()
				var edge := radius * MistyStrike.DRAWN_EDGE_SHARE
				target.position = side * (edge + margin) + Vector3.UP * 0.9
				current_scene.add_child(target)
				await create_timer(EDGE_DELAY * 3.0).timeout
				_expect(
					(target.hit_count > 0) == (margin < 0.0),
					(
						"%s attack %d at %+.2f m: %d hits"
						% [path.get_file(), attack, margin, target.hit_count]
					)
				)
				target.queue_free()
				await process_frame
	skeleton.queue_free()
	await create_timer(0.5).timeout


func _strike_at_origin(skeleton: MistySkeleton, attack: int) -> float:
	match attack:
		MistySkeleton.Attack.GRASP:
			skeleton.send_grasp(Vector3.ZERO, EDGE_DELAY)
			return skeleton.grasp_radius
		MistySkeleton.Attack.BONE_RING:
			skeleton.send_bone_ring(Vector3.ZERO, EDGE_DELAY)
			return skeleton.ring_radius
	skeleton.send_bone_rain([Vector3.ZERO], EDGE_DELAY)
	return skeleton.bone_radius


## A mark is a promise: the strike comes even if its target has run out of sight by then.
func _check_escape(path: String, attack: int) -> void:
	var label := "%s attack %d escape" % [path.get_file(), attack]
	var target := _make_target()
	current_scene.add_child(target)
	var skeleton := (load(path) as PackedScene).instantiate() as MistySkeleton
	skeleton.combo_length = 1
	if attack == MistySkeleton.Attack.BONE_RING:
		target.position.x = RING_TARGET_METERS
	current_scene.add_child(skeleton)
	var escaped := false
	var result := &""
	for _frame in TIMEOUT_FRAMES:
		await physics_frame
		var state := skeleton.fsm.current_state
		if state == null:
			continue
		if escaped and state.name != &"Attack":
			result = state.name
			break
		if state.name == &"Stalk":
			skeleton.cooldown_remaining = 0.0
		elif state.name == &"Attack" and state._phase == state.Phase.EMERGE:
			continue
		elif state.name == &"Attack" and state._attack != attack:
			skeleton.request_state(&"stalk", 99)
		elif state.name == &"Attack" and not escaped:
			escaped = true
			target.position = ESCAPE_POSITION
	_expect(not skeleton.has_target(), label + " still has its target")
	_expect(result == &"Exposed", "%s ended in %s" % [label, result])
	skeleton.queue_free()
	target.queue_free()
	await create_timer(1.0).timeout


## Cut often enough it is gone at once, and it never stays a flame for long.
func _check_slip(path: String) -> void:
	var target := _make_target()
	current_scene.add_child(target)
	var skeleton := (load(path) as PackedScene).instantiate() as MistySkeleton
	current_scene.add_child(skeleton)
	await create_timer(0.3).timeout
	skeleton.expose(MAX_MIST_SECONDS)
	await physics_frame
	await physics_frame
	for index in skeleton.exposed_slip_hits:
		_expect(not skeleton.is_burrowed, "%s slipped after %d cuts" % [path.get_file(), index])
		var damage := _make_damage(target)
		damage.amount_hp = 0.1
		damage.tag = &"normal"
		skeleton.hurtbox.take_damage(damage)
		await physics_frame
		await physics_frame
	_expect(skeleton.is_burrowed, path.get_file() + " did not slip away")
	var hidden := 0
	while skeleton.is_burrowed and hidden < TIMEOUT_FRAMES:
		await physics_frame
		hidden += 1
	var seconds := float(hidden) / Engine.physics_ticks_per_second
	_expect(seconds <= MAX_MIST_SECONDS, "%s hid for %.1f s" % [path.get_file(), seconds])
	skeleton.queue_free()
	target.queue_free()
	await create_timer(1.0).timeout


## Mirages stay and strike until they are hit, and a hit on the real one calls them all back.
func _check_mirages() -> void:
	var target := _make_target()
	current_scene.add_child(target)
	var skeleton := (load(SCENES[1]) as PackedScene).instantiate() as EliteMistySkeleton
	current_scene.add_child(skeleton)
	await create_timer(0.3).timeout
	skeleton.request_state(&"mirage", 99)
	await physics_frame
	await physics_frame
	var state := skeleton.fsm.current_state
	var strikers: Dictionary[Object, bool] = {}
	var fastest_fall := 0.0
	var may_fall := false
	for _frame in MIRAGE_ROUND_FRAMES:
		await physics_frame
		if state._phase == state.Phase.WIND_UP:
			strikers[state._striker] = true
		if skeleton.is_burrowed:
			fastest_fall = minf(fastest_fall, skeleton.velocity.y)
			may_fall = may_fall or skeleton.dies_falling_over_void
	_expect(skeleton.fsm.current_state == state, "the mirages did not stay")
	_expect(
		strikers.size() == skeleton.mirage_count + 1,
		"%d figures struck in one round" % strikers.size()
	)
	_expect(target.hit_count > 0, "the mirages hurt nobody")
	# The circle leads over open water, where a room kills whoever is falling.
	_expect(fastest_fall > -MAX_FLAME_FALL and not may_fall, "it fell at %f" % fastest_fall)
	# A hit mirage takes its strike with it; the other figures go on.
	for _frame in TIMEOUT_FRAMES:
		await physics_frame
		if state._phase == state.Phase.WIND_UP and state._striker != null:
			break
	var strike: MistyStrike = state._strike
	target.hit_count = 0
	var mirage := state._striker as MistyMirage
	for index in skeleton.mirage_hits:
		_expect(not mirage.is_gone, "the mirage was gone after %d hits" % index)
		# One swing touches it on several frames but counts once.
		for _touch in 3:
			if is_instance_valid(mirage):
				mirage.hurtbox.take_damage(_make_damage(target))
			await physics_frame
		await create_timer(MistyMirage.HIT_REST_SECONDS).timeout
	_expect(skeleton.fsm.current_state == state, "losing a mirage ended the mirages")
	_expect(state._mirages.size() == skeleton.mirage_count - 1, "the mirage is still there")
	await create_timer(0.7).timeout
	_expect(target.hit_count == 0 and not is_instance_valid(strike), "its strike still landed")
	for _frame in TIMEOUT_FRAMES:
		await physics_frame
		if state._phase == state.Phase.WIND_UP:
			break
	skeleton.hurtbox.take_damage(_make_damage(target))
	await physics_frame
	await physics_frame
	_expect(skeleton.fsm.current_state.name == &"Exposed", "the real one was not exposed")
	_expect(state._mirages.is_empty(), "the mirages were not called back")
	skeleton.queue_free()
	target.queue_free()
	await create_timer(1.0).timeout


## The same promise for the figures of a split: the strike lands although its target is gone.
func _check_mirage_escape() -> void:
	var target := _make_target()
	current_scene.add_child(target)
	var skeleton := (load(SCENES[1]) as PackedScene).instantiate() as EliteMistySkeleton
	current_scene.add_child(skeleton)
	await create_timer(0.3).timeout
	skeleton.request_state(&"mirage", 99)
	var escaped := false
	var landed := false
	for _frame in TIMEOUT_FRAMES:
		await physics_frame
		var state := skeleton.fsm.current_state
		if state.name != &"Mirage":
			if escaped:
				break
			continue
		if not escaped and state._phase == state.Phase.WIND_UP:
			escaped = true
			target.position = ESCAPE_POSITION
		landed = landed or state._phase == state.Phase.FOLLOW
	_expect(landed, "the strike never came after an escape from the mirages")
	_expect(skeleton.fsm.current_state.name == &"Roam", "it did not give up on a lost target")
	skeleton.queue_free()
	target.queue_free()
	await create_timer(1.0).timeout


func _check_deal(path: String, attack: int, dodges: bool) -> void:
	var label := "%s attack %d dodge %s" % [path.get_file(), attack, dodges]
	var target := _make_target()
	current_scene.add_child(target)
	var skeleton := (load(path) as PackedScene).instantiate() as MistySkeleton
	# Only the strike under the target, so that one side step clears either attack.
	skeleton.wall_count = 1
	skeleton.combo_length = 1
	if attack == MistySkeleton.Attack.BONE_RING:
		target.position.x = RING_TARGET_METERS
	current_scene.add_child(skeleton)
	var dodged := false
	var result := &""
	var last_state := &""
	for _frame in TIMEOUT_FRAMES:
		await physics_frame
		if skeleton.fsm.current_state == null:
			continue
		var state := skeleton.fsm.current_state.name
		if state == &"Stalk" and not dodged:
			skeleton.cooldown_remaining = 0.0
		if state == &"Attack":
			var strike := skeleton.fsm.current_state
			if strike._phase == strike.Phase.EMERGE:
				continue
		if state == &"Attack" and skeleton.fsm.current_state._attack != attack:
			# Chosen at random: go round again until it is the one wanted.
			skeleton.request_state(&"stalk", 99)
			continue
		if state == &"Attack" and dodges and not dodged:
			# The mark is down already and must not come after the target.
			dodged = true
			target.position.z += DODGE_METERS
			last_state = state
			continue
		if state in [&"Exposed", &"Drift"] and last_state == &"Attack":
			result = state
			break
		last_state = state
	_expect(result == (&"Exposed" if dodges else &"Drift"), "%s ended in %s" % [label, result])
	_expect((target.hit_count == 0) == dodges, "%s hit %d times" % [label, target.hit_count])
	if dodges:
		var before := skeleton.hp.current_hp
		skeleton.hurtbox.take_damage(_make_damage(target))
		var lost := before - skeleton.hp.current_hp
		_expect(
			absf(lost - skeleton.exposed_damage_multiplier) < TOLERANCE,
			"%s lost %f" % [label, lost]
		)
		_expect(skeleton.damage_taken_multiplier == 1.0, label + " kept the extra damage")
	skeleton.queue_free()
	target.queue_free()
	await create_timer(1.0).timeout


func _make_damage(source: Node) -> DamageContext:
	var damage := DamageContext.new()
	damage.source = source
	damage.source_team = CombatTeams.PLAYER
	damage.base_amount_hp = 1.0
	damage.amount_hp = 1.0
	return damage


func _make_target() -> Target:
	var target := Target.new()
	target.add_to_group("player")
	target.collision_layer = 2
	target.collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	target.add_child(_make_collision(shape))
	var hurtbox := HurtBox.new()
	hurtbox.actor = target
	hurtbox.team = CombatTeams.PLAYER
	hurtbox.collision_layer = CombatLayers.PLAYER_HURTBOX
	hurtbox.add_child(_make_collision(shape))
	target.add_child(hurtbox)
	target.position = Vector3(4.0, 0.9, 0.0)
	return target


func _make_collision(shape: Shape3D) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	return collision


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
