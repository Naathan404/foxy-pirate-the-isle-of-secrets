extends Node
## First Coral Valley victory: walk out of the surf, read the map, then receive supplies.

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const COMPLETED := &"pico_valley_map_taught"
const HEALTH_GIVEN := &"pico_valley_health_given"
const STAMINA_GIVEN := &"pico_valley_stamina_given"
const HEALTH_COUNT := 3
const STAMINA_COUNT := 1
const WALK_SPEED_SCALE := 0.55
const ARRIVAL_DISTANCE_METERS := 0.45
const WALK_TIMEOUT_SECONDS := 20.0
const FLIGHT_SECONDS := 2.0
const ARRIVAL_OFFSET := Vector3(-12.0, 8.0, 4.0)
const PERCH_OFFSET := Vector3(-2.4, 0.0, -0.8)
const DEPARTURE_OFFSET := Vector3(14.0, 16.0, -24.0)
const REMINDER_SECONDS := 20.0
const GIFT_SECONDS := 0.65
const GIFT_ARC_METERS := 2.0
const GIFT_SIZE_METERS := 1.1
const OVERFLOW_OFFSET := Vector3(1.5, 0.0, 0.0)

@export var room: BaseRoom
@export var player: Player
@export var raid: RaidLockdown
@export var tide: FlatTideController
@export var safe_spot: Marker3D
@export var pico_scene: PackedScene
@export var pickup_scene: PackedScene
@export var healing_potion: Potion
@export var stamina_potion: Potion

var _manager: Node
var _ui: CanvasLayer
var _pico: Node3D
var _running := false
var _owns_control := false
var _waiting_for_map := false
var _map_opened := false
var _reminder_seconds := 0.0
var _old_tutorial_active := false
var _old_tutorial_actions := PackedStringArray()
var _tide_suspended := false
var _tide_was_processing := false


func _ready() -> void:
	_manager = get_node("/root/GameManager")
	if _manager.has_story_flag(COMPLETED):
		queue_free()
		return
	if (
		room == null
		or player == null
		or raid == null
		or tide == null
		or safe_spot == null
		or pico_scene == null
		or pickup_scene == null
		or healing_potion == null
		or stamina_potion == null
	):
		push_error("PicoValleyGuide: assign room, actors, safe spot and gift resources.")
		set_process(false)
		return
	_manager.state_changed.connect(_on_state_changed)
	raid.raid_cleared.connect(_begin, CONNECT_DEFERRED)
	# A cleared raid can be restored before its conversation was completed.
	if raid.is_cleared():
		if _manager.state == _manager.State.TRANSITION:
			_manager.scene_transition_finished.connect(_begin, CONNECT_ONE_SHOT)
		else:
			_begin.call_deferred()


func _process(delta: float) -> void:
	if not _waiting_for_map:
		return
	_reminder_seconds += delta
	if _reminder_seconds >= REMINDER_SECONDS:
		_reminder_seconds = 0.0
		(
			_ui
			. remind(
				"[action=open_world_map] opens your map, rookie. Take a look, then close it to carry on."
			)
		)


func _exit_tree() -> void:
	_restore_control()


func _begin() -> void:
	if _running or player.dead or _manager.has_story_flag(COMPLETED):
		return
	_running = true
	while _manager.state != _manager.State.PLAYING:
		await _manager.state_changed
		if player.dead:
			_running = false
			return
	_old_tutorial_active = player.tutorial_active
	_old_tutorial_actions = player.tutorial_actions.duplicate()
	_owns_control = true
	player.hold_for_dialogue()
	player.blocked = true
	room.set_exits_locked(true)
	# The forced walk must not be swept sideways. Resume the tide once Foxy is on dry sand.
	_tide_was_processing = tide.is_physics_processing()
	_tide_suspended = true
	tide.set_physics_process(false)
	player.environment_move_speed_multiplier = 1.0
	player.environment_dash_distance_multiplier = 1.0
	if not await _walk_to_safety():
		push_warning("PicoValleyGuide: safe walk obstructed; retry on the next room visit.")
		_restore_control()
		return
	_resume_tide()
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = player
	add_child(_ui)
	_pico = pico_scene.instantiate()
	_pico.start_airborne = true
	room.add_child(_pico)
	_pico.global_position = player.global_position + ARRIVAL_OFFSET
	_ui.speech_changed.connect(_pico.set_speaking)
	_pico.fly_to(player.global_position + PERCH_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	_pico.face_toward(player.global_position)
	await _say(
		[
			"Still in one piece! Good. Stay on this dry sand; the surf won't wait for a chat.",
			(
				"Coral Valley twists around on itself. Press [action=open_world_map] to open your map. "
				+ "Pick Coral Valley to see the rooms you've explored and their connections."
			),
			(
				"Your marker shows where you are. Use the wheel to zoom and drag to look around. "
				+ "Press [action=open_world_map] again to fold it away. Go on, try it!"
			),
		]
	)
	_ui.set_objective(
		"CHART YOUR COURSE",
		"Look at Coral Valley, then fold the map away.",
		"[action=open_world_map] Open / close map"
	)
	_waiting_for_map = true
	player.tutorial_active = true
	player.tutorial_actions = PackedStringArray(["world_map"])
	# WorldMap requires unblocked gameplay; the tutorial gate admits only its action.
	player.blocked = false
	while not _map_opened or _manager.state != _manager.State.PLAYING:
		await _manager.state_changed
	_waiting_for_map = false
	player.blocked = true
	player.hold_for_dialogue()
	_ui.set_objective("", "")
	await _say(
		[
			"There. A captain reads the chart before charging into the fog.",
			"Catch! Three healing potions and one stamina potion. Try to make them last.",
		]
	)
	await _give_once(healing_potion, HEALTH_COUNT, HEALTH_GIVEN, OVERFLOW_OFFSET)
	await _give_once(stamina_potion, STAMINA_COUNT, STAMINA_GIVEN, -OVERFLOW_OFFSET)
	await _say(
		[
			(
				"Blubberbeard rules these waters, rookie. A captain with a belly like a cargo "
				+ "hold and a temper to match. Don't let him corner you."
			),
			(
				"Follow the paths, watch the water, and keep your supplies ready. "
				+ "When you find its lair, don't mistake the silence for safety."
			),
			"Onward! I've got a coastline to scout. And you've got a habit of needing rescuing.",
		]
	)
	_manager.set_story_flag(COMPLETED)
	_restore_control()
	_ui.hide()
	_pico.fly_to(_pico.global_position + DEPARTURE_OFFSET, FLIGHT_SECONDS)
	await _pico.landed
	_pico.queue_free()
	queue_free()


func _walk_to_safety() -> bool:
	var elapsed := 0.0
	while elapsed < WALK_TIMEOUT_SECONDS:
		var direction := safe_spot.global_position - player.global_position
		direction.y = 0.0
		if direction.length() <= ARRIVAL_DISTANCE_METERS:
			player.scripted_move_direction = Vector3.ZERO
			player.hold_for_dialogue()
			return true
		player.scripted_move_direction = direction.normalized() * WALK_SPEED_SCALE
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
	player.scripted_move_direction = Vector3.ZERO
	player.hold_for_dialogue()
	return false


func _say(lines: PackedStringArray) -> void:
	_ui.say(lines)
	await _ui.dialogue_finished


func _on_state_changed(state: int) -> void:
	if _waiting_for_map and state == _manager.State.WORLD_MAP:
		_map_opened = true


func _give_once(item: Potion, count: int, flag: StringName, offset: Vector3) -> void:
	if _manager.has_story_flag(flag):
		return
	for index in range(count):
		var sprite := Sprite3D.new()
		sprite.texture = item.icon
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.pixel_size = (
			GIFT_SIZE_METERS / float(maxi(item.icon.get_width(), item.icon.get_height()))
		)
		add_child(sprite)
		var origin := _pico.global_position + Vector3.UP
		var target := player.global_position + Vector3.UP
		var toss := create_tween()
		toss.tween_method(_gift_step.bind(sprite, origin, target), 0.0, 1.0, GIFT_SECONDS)
		await toss.finished
		sprite.queue_free()
	var leftover: int = _manager.inventory.add_item(item, count)
	var received := count - leftover
	if received > 0:
		_manager.inventory.notify_item_picked_up(item, received)
	if leftover > 0:
		var pickup := pickup_scene.instantiate() as ItemPickup
		pickup.item = item
		pickup.quantity = leftover
		room.add_child(pickup)
		pickup.global_position = safe_spot.global_position + offset
		_ui.remind("Pack full? The spare bottles are on the sand beside you.")
	_manager.set_story_flag(flag)


func _gift_step(progress: float, sprite: Sprite3D, origin: Vector3, target: Vector3) -> void:
	sprite.global_position = origin.lerp(target, progress)
	sprite.global_position.y += sin(progress * PI) * GIFT_ARC_METERS
	sprite.rotation.z = progress * TAU


func _resume_tide() -> void:
	if _tide_suspended and is_instance_valid(tide):
		tide.set_physics_process(_tide_was_processing)
	_tide_suspended = false


func _restore_control() -> void:
	if not _owns_control:
		return
	_resume_tide()
	if is_instance_valid(player):
		player.scripted_move_direction = Vector3.ZERO
		player.clear_gameplay_input()
		player.blocked = false
		player.tutorial_active = _old_tutorial_active
		player.tutorial_actions = _old_tutorial_actions
	if is_instance_valid(room):
		room.set_exits_locked(false)
	_waiting_for_map = false
	_owns_control = false
	_running = false
