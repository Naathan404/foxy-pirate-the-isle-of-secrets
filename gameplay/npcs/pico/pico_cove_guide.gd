extends Node
## Second half of the New Game prologue, after Wreckwake Shore. In Castaway Cove Pico teaches
## the campfire, has Foxy repair the Hub waystone, leads Foxy to the broken Tide Pillar and,
## once it stands again, flies her past the other ruins. In Castaway Grove he teaches gathering.
## Progress lives in story flags, so it survives scene changes, rests, deaths and saves; each
## scene plays its part.

enum Place { COVE, GROVE }
enum Step { IDLE, REST, WAYSTONE, FOLLOW, GATHER, REPAIR, TOUR }

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const INTRO_SKIP := preload("res://gameplay/npcs/pico/pico_intro_skip.gd")
## Set by Wreckwake Shore when Foxy leaves for the Cove.
const INTRO_COMPLETED := &"pico_intro_completed"
## Set as the first rest starts, so the save it writes already counts the lesson.
const RESTED := &"pico_cove_rested"
const GATE_SHOWN := &"pico_cove_gate_shown"
const GROVE_TAUGHT := &"pico_grove_taught"
## GameSaveSnapshot grants this flag to saves made before the Tide Pillar needed repair.
const COMPLETED := &"pico_cove_completed"
const WAYSTONE_BUILT := &"built.hub_waystone"
const ARRIVAL_TRIGGER := &"wreck_path"
const FLIGHT_SECONDS := 2.0
const GUIDE_FLIGHT_SECONDS := 1.8
const SNAP_SECONDS := 0.05
## Foxy must come this close before Pico flies on to the next stop.
const GUIDE_WAIT_DISTANCE := 7.0
## The Tide Pillar talk starts once Foxy is this close to Pico's last stop.
const GATE_TALK_DISTANCE := 6.0
const ARRIVAL_PERCH_OFFSET := Vector3(-2.2, 0.0, -1.6)
## Arriving from Wreckwake Shore, Foxy walks up the pier path (north) out of the dark
## before Pico catches up.
const ENTRY_WALK_DIRECTION := Vector3.FORWARD
## Share of Foxy's run speed: an unhurried walk that lasts about as long as the reveal.
const ENTRY_WALK_SPEED_SCALE := 0.55
const ENTRY_WALK_METERS := 8.5
## Safety net in case something blocks the path.
const ENTRY_WALK_MAX_SECONDS := 6.0
const ENTRY_REVEAL_SECONDS := 2.6
## Slightly in front of Foxy, so Pico never lands behind what Foxy is standing at.
const PLAYER_PERCH_OFFSET := Vector3(2.4, 0.0, 0.8)
## Pico lands this far in front of (south of) a ruin while the camera looks at it.
const TOUR_PERCH_OFFSET := Vector3(1.2, 0.0, 2.6)
const TOUR_PAN_SECONDS := 1.6
const TOUR_RETURN_SECONDS := 1.4
## Off screen and over open water, so Pico does not land before he disappears.
const DEPARTURE_OFFSET := Vector3(10.0, 14.0, -22.0)
const REMINDER_SECONDS := 25.0
const OBJECTIVE_TITLES := {
	Step.REST: "PICO_COVE_GUIDE_001",
	Step.WAYSTONE: "PICO_WAYSTONE_TITLE",
	Step.FOLLOW: "PICO_COVE_GUIDE_002",
	Step.GATHER: "PICO_COVE_GUIDE_003",
	Step.REPAIR: "PICO_COVE_GUIDE_004",
}
const REST_INSTRUCTION := "PICO_COVE_GUIDE_005"
const FOLLOW_INSTRUCTION := "PICO_COVE_GUIDE_006"
const GATHER_INSTRUCTION := "PICO_COVE_GUIDE_007"
const TOUR_TITLE := "PICO_COVE_GUIDE_008"
const WELCOME_INSTRUCTION := "PICO_COVE_GUIDE_009"
const TOUR_INSTRUCTION := "PICO_COVE_GUIDE_010"
const BLACK_MARKET_LINES := [
	"PICO_COVE_GUIDE_011",
	"PICO_COVE_GUIDE_012",
]
## Pico's line for each ruin of the tour, by building flag.
const TOUR_LINES := {
	&"built.forge": "PICO_COVE_GUIDE_013",
	&"built.fire_pillar": "PICO_COVE_GUIDE_014",
	&"built.grass_pillar": "PICO_COVE_GUIDE_015",
	&"built.wind_pillar": "PICO_COVE_GUIDE_017",
}
const REPAIR_INSTRUCTION := "PICO_COVE_GUIDE_018"
const REMINDERS := {
	Step.REST: "PICO_COVE_GUIDE_019",
	Step.WAYSTONE: "PICO_WAYSTONE_REMINDER",
	Step.FOLLOW: "PICO_COVE_GUIDE_020",
	Step.GATHER: "PICO_COVE_GUIDE_021",
	Step.REPAIR: "PICO_COVE_GUIDE_022",
}

@export var place := Place.COVE
## The Tide Pillar's recipe and flag. Set in the scene rather than preloaded: the Cove scene
## already loads this resource, and a script preload of it during the same threaded scene load
## can leave the loader waiting on itself.
@export var tide_pillar: BuildingDefinition
@export var pico: Node3D
## The plaza campfire in the Cove. Empty in the Grove.
@export var campfire: CampfireRestPoint
## Where Pico waits for Foxy to rest.
@export var campfire_perch: Marker3D
## Pico's short hops from the arrival path to the campfire, before `campfire_perch`.
@export var campfire_stops: Array[Marker3D] = []
## Arrow over the campfire, kept only while the rest lesson is open. Empty in the Grove.
@export var campfire_beacon: CampfireBeacon
## The Hub waystone, repaired right after the first rest with gold Pico throws to Foxy.
## Empty in the Grove.
@export var hub_waystone: BuildingSite
## Pico's hops from the campfire to the waystone; the last one is beside it.
@export var waystone_stops: Array[Marker3D] = []
## The Grove's exit to the Cove, pointed at once Foxy holds the materials. Empty in the Cove.
@export var way_back: Node3D
## Pico's stops from the plaza to the Tide Pillar; the last one is beside the pillar.
@export var follow_stops: Array[Marker3D] = []
## Where Pico waits while Foxy gathers in the Grove: by the Cove's path, or in the Grove.
@export var gather_perch: Marker3D
## Ruins the camera visits after the Tide Pillar stands, in order. Pico's line for each comes
## from TOUR_LINES by the building's flag.
@export var tour_stops: Array[BuildingSite] = []
## The actual scene entrance, so the camera points to the path Foxy can use.
@export var black_market_entrance: Node3D
## Lights the way into Castaway Grove while Foxy still has to gather. Empty in the Grove.
@export var grove_arrow: PathGuideArrow

@export_group("Allow Movement During Dialogue")
@export var welcome: bool = false
@export var after_rest: bool = false
@export var at_tide_pillar: bool = false
@export var gather_materials: bool = false
@export var materials_ready: bool = false

var step := Step.IDLE
var _teaching := false
var _skipping := false
var _skip: Node
var _teaching_before_skip := false
var _follow_stop := -1
var _waystone_stop := -1
var _waystone_talked := false
var _waystone_instruction := "PICO_WAYSTONE_FOLLOW"
## Balance the thrown coins must reach before Pico moves on; zero while none are pending.
var _awaited_gold := 0
## Index of the hop Pico is on toward the campfire; -1 while not leading there.
var _campfire_stop := -1
## Set once Pico has cheered the full set of materials, or when Foxy already held it.
var _materials_announced := false
var _reminder_seconds := 0.0
var _ui: CanvasLayer
var _player: Player
var _manager: Node
var _inventory: Inventory


func _ready() -> void:
	_manager = get_node("/root/GameManager")
	step = _resolve_step()
	_materials_announced = step == Step.REPAIR
	if step != Step.REST and is_instance_valid(campfire_beacon):
		campfire_beacon.queue_free()
	if not _place_runs(step):
		pico.queue_free()
		queue_free()
		return
	add_to_group(&"skippable_tutorial")
	var room := BaseRoom.find_room(self)
	_player = room.get_node("Foxy") as Player
	_inventory = _manager.inventory
	_ui = UI.new()
	_ui.starts_with_closed_eyes = false
	_ui.watched_node = _player
	add_child(_ui)
	_ui.speech_changed.connect(pico.set_speaking)
	pico.landed.connect(_on_pico_landed)
	_inventory.changed.connect(_on_inventory_changed)
	_inventory.item_picked_up.connect(_on_item_picked_up)
	_manager.story_flag_set.connect(_on_story_flag_set)
	if is_instance_valid(campfire):
		campfire.rest_started.connect(_on_rest_started)
		campfire.rested.connect(_on_rested)
	# Loading owns the pause and fade; Pico appears once it has finished.
	if _manager.state == _manager.State.TRANSITION:
		if step == Step.REST and place == Place.COVE:
			# GameManager places Foxy on this same signal before this runs.
			get_tree().scene_changed.connect(_on_scene_arrived, CONNECT_ONE_SHOT)
		_manager.scene_transition_finished.connect(_begin, CONNECT_ONE_SHOT)
	else:
		_begin.call_deferred()


func _process(delta: float) -> void:
	if _teaching or step == Step.IDLE or not is_instance_valid(_player):
		return
	if step == Step.REST:
		_guide_to_campfire()
	elif step == Step.WAYSTONE:
		if _awaited_gold > 0:
			_check_gold_collected()
		elif not _waystone_talked:
			_guide_to_waystone()
	elif step == Step.FOLLOW:
		_guide_to_gate()
	_reminder_seconds += delta
	if _reminder_seconds >= REMINDER_SECONDS and REMINDERS.has(step):
		_reminder_seconds = 0.0
		_ui.remind(REMINDERS[step])


func _exit_tree() -> void:
	if _teaching and is_instance_valid(_player):
		_player.blocked = false


func can_skip_tutorial() -> bool:
	return not _skipping and not _manager.has_story_flag(COMPLETED)


func skip_tutorial() -> bool:
	if not can_skip_tutorial():
		return false
	_skipping = true
	_teaching_before_skip = _teaching
	_teaching = true
	_skip = INTRO_SKIP.new()
	_manager.add_child(_skip)
	_skip.failed.connect(_restore_after_failed_skip)
	if not _skip.request(_player, _manager):
		_skip.queue_free()
		_restore_after_failed_skip()
		return false
	_ui.hide()
	set_process(false)
	return true


func _restore_after_failed_skip() -> void:
	_skipping = false
	_teaching = _teaching_before_skip
	_ui.show()
	set_process(true)


func _resolve_step() -> Step:
	if not _manager.has_story_flag(INTRO_COMPLETED) or _manager.has_story_flag(COMPLETED):
		return Step.IDLE
	var rested: bool = _manager.has_story_flag(RESTED)
	if rested and not _manager.has_story_flag(WAYSTONE_BUILT):
		return Step.WAYSTONE
	if tide_pillar.is_restored(_manager):
		return Step.TOUR
	if not rested:
		return Step.REST
	if not _manager.has_story_flag(GATE_SHOWN):
		return Step.FOLLOW
	return Step.REPAIR if _has_materials() else Step.GATHER


func _place_runs(for_step: Step) -> bool:
	if for_step == Step.IDLE:
		return false
	return place == Place.COVE or for_step == Step.GATHER or for_step == Step.REPAIR


func _begin() -> void:
	match step:
		Step.REST:
			if _manager.arrival_trigger_id == ARRIVAL_TRIGGER:
				await _welcome()
			else:
				_snap_pico(campfire_perch.global_position)
				_show_objective()
		Step.WAYSTONE:
			if place == Place.COVE:
				_snap_pico(campfire_perch.global_position)
				_show_objective()
		Step.FOLLOW:
			_snap_pico(campfire_perch.global_position)
			_show_objective()
			_ui.remind(REMINDERS[Step.FOLLOW])
		Step.GATHER, Step.REPAIR:
			if place == Place.GROVE and not _manager.has_story_flag(GROVE_TAUGHT):
				await _teach_gathering()
				return
			var perch := gather_perch
			if step == Step.REPAIR and place == Place.COVE:
				perch = follow_stops[-1]
			_snap_pico(perch.global_position)
			_show_objective()
		Step.TOUR:
			_snap_pico(follow_stops[-1].global_position)
			_wait_and_tour()


## Keeps the Cove dark behind the loading fade, so the walk-in can brighten it itself.
func _on_scene_arrived() -> void:
	if _manager.arrival_trigger_id != ARRIVAL_TRIGGER:
		return
	_teaching = true
	_player.blocked = true
	_ui.cover_screen()


func _walk_in() -> void:
	_teaching = true
	_player.blocked = true
	_ui.reveal_screen(ENTRY_REVEAL_SECONDS)
	var start := _player.global_position
	var elapsed := 0.0
	_player.scripted_move_direction = ENTRY_WALK_DIRECTION * ENTRY_WALK_SPEED_SCALE
	while (
		start.distance_to(_player.global_position) < ENTRY_WALK_METERS
		and elapsed < ENTRY_WALK_MAX_SECONDS
	):
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
	_player.scripted_move_direction = Vector3.ZERO
	_player.hold_for_dialogue()


func _welcome() -> void:
	await _walk_in()
	_ui.set_objective(TOUR_TITLE, WELCOME_INSTRUCTION)
	var start := _player.global_position + ARRIVAL_PERCH_OFFSET
	pico.fly_to(start, FLIGHT_SECONDS)
	await pico.landed
	pico.face_toward(_player.global_position)
	await _say(
		[
			"PICO_COVE_GUIDE_023",
			"FOXY_NEW_B01_001",
			"PICO_REV_P02_003",
			"FOXY_NEW_B01_002",
			"PICO_REV_P02_005",
			"FOXY_REV_P02_006",
			"PICO_REV_P02_007",
			"PICO_COVE_GUIDE_026",
		],
		welcome
	)
	_campfire_stop = 0
	pico.fly_to(_get_campfire_hop(_campfire_stop), FLIGHT_SECONDS)
	_show_objective()


func _on_rest_started(_resting: Player) -> void:
	if step == Step.REST:
		_manager.set_story_flag(RESTED)


func _on_rested(_resting: Player) -> void:
	if step != Step.REST:
		return
	while _teaching:
		await get_tree().process_frame
	if step != Step.REST:
		return
	step = _resolve_step()
	# Pico waits for the talk below before he starts guiding.
	_teaching = true
	# Foxy may have rested before Pico finished leading the way.
	if _campfire_stop >= 0 and _campfire_stop < campfire_stops.size():
		pico.fly_to(campfire_perch.global_position, FLIGHT_SECONDS)
	# The rest menu may stay open to show the save result.
	await _wait_until_playing()
	await _say(
		[
			"PICO_COVE_GUIDE_027",
			"FOXY_REV_P03A_002",
			"PICO_REV_P03A_003",
			"FOXY_REV_P03A_004",
			"PICO_REV_P03A_005",
			"PICO_COVE_GUIDE_029",
		],
		after_rest
	)
	await _continue_lesson()


## Pico hops on only once Foxy is near him, or has already walked past toward the fire.
func _guide_to_campfire() -> void:
	if _campfire_stop < 0 or _campfire_stop >= campfire_stops.size() or pico.is_flying():
		return
	var goal := campfire_perch.global_position
	var player_at := _player.global_position
	if (
		player_at.distance_to(pico.global_position) > GUIDE_WAIT_DISTANCE
		and player_at.distance_to(goal) >= pico.global_position.distance_to(goal)
	):
		return
	_campfire_stop += 1
	pico.fly_to(_get_campfire_hop(_campfire_stop), GUIDE_FLIGHT_SECONDS)


func _get_campfire_hop(index: int) -> Vector3:
	if index < campfire_stops.size():
		return campfire_stops[index].global_position
	return campfire_perch.global_position


func _guide_to_gate() -> void:
	if pico.is_flying():
		return
	var distance := _player.global_position.distance_to(pico.global_position)
	if _follow_stop >= follow_stops.size() - 1:
		if distance <= GATE_TALK_DISTANCE:
			_show_the_gate()
		return
	if distance <= GUIDE_WAIT_DISTANCE:
		_follow_stop += 1
		pico.fly_to(follow_stops[_follow_stop].global_position, GUIDE_FLIGHT_SECONDS)


func _guide_to_waystone() -> void:
	if pico.is_flying():
		return
	var player_at := _player.global_position
	var distance := player_at.distance_to(pico.global_position)
	if _waystone_stop >= waystone_stops.size() - 1:
		if distance <= GATE_TALK_DISTANCE:
			_teach_waystone()
		return
	var goal := waystone_stops[-1].global_position
	# The first hop leaves at once. Later ones also leave once Foxy has walked on past Pico.
	if (
		_waystone_stop < 0
		or distance <= GUIDE_WAIT_DISTANCE
		or player_at.distance_to(goal) < pico.global_position.distance_to(goal)
	):
		_waystone_stop += 1
		pico.fly_to(waystone_stops[_waystone_stop].global_position, GUIDE_FLIGHT_SECONDS)


func _teach_waystone() -> void:
	_waystone_talked = true
	pico.face_toward(_player.global_position)
	var price := hub_waystone.definition.repair_gold(_manager)
	var missing: int = price - _manager.gold_wallet.get_balance()
	var lines := PackedStringArray(["PICO_WAYSTONE_001", "FOXY_WAYSTONE_001", "PICO_WAYSTONE_002"])
	if missing > 0:
		lines.append("PICO_WAYSTONE_003")
	await _say(lines, false)
	if step != Step.WAYSTONE:
		return
	if missing <= 0:
		_show_waystone_repair()
		return
	# Coins cannot be picked up while dialogue holds Foxy, so they fly after the talk.
	var origin := pico.global_position
	var toward_player := _player.global_position - origin
	GoldPickupPool.for_scene(self).spawn_gold(origin + Vector3.UP, missing, toward_player)
	_awaited_gold = price
	_waystone_instruction = "PICO_WAYSTONE_COLLECT"
	_show_objective()


func _check_gold_collected() -> void:
	if _manager.gold_wallet.get_balance() < _awaited_gold:
		return
	_awaited_gold = 0
	await _say(["FOXY_WAYSTONE_002", "PICO_WAYSTONE_004", "PICO_WAYSTONE_005"], false)
	if step == Step.WAYSTONE:
		_show_waystone_repair()


func _show_waystone_repair() -> void:
	_waystone_instruction = "PICO_WAYSTONE_REPAIR"
	_show_objective()


func _finish_waystone_lesson() -> void:
	_awaited_gold = 0
	_teaching = true
	_ui.set_objective(OBJECTIVE_TITLES[Step.WAYSTONE], "PICO_WAYSTONE_DONE", "", true)
	# The repair menu and its effect own the game until the waystone stands.
	await _wait_until_playing()
	pico.face_toward(_player.global_position)
	await _say(["PICO_WAYSTONE_006"], false)
	step = _resolve_step()
	await _continue_lesson()


## Picks up the lesson the save is on once the rest or waystone talk is over.
func _continue_lesson() -> void:
	if step == Step.FOLLOW:
		await _say(["PICO_REV_P03A_007"], after_rest)
		_follow_stop = -1
	if step == Step.TOUR:
		_wait_and_tour()
	else:
		_show_objective()


## Where the compass under Foxy points; null hides it.
func get_objective_position() -> Variant:
	var target: Node3D = null
	match step:
		Step.REST:
			target = campfire
		Step.WAYSTONE:
			target = hub_waystone
		Step.FOLLOW:
			target = pico
		Step.GATHER:
			target = grove_arrow
		Step.REPAIR:
			target = way_back if place == Place.GROVE else follow_stops[-1]
	if _teaching or not is_instance_valid(target):
		return null
	return target.global_position


func _show_the_gate() -> void:
	pico.face_toward(_player.global_position)
	await _say(
		[
			"PICO_COVE_GUIDE_031",
			"FOXY_NEW_B03_001",
			"PICO_NEW_B03_002",
			"FOXY_NEW_B03_003",
			"PICO_COVE_GUIDE_032",
			"FOXY_REV_P03B_006",
			"PICO_REV_P03B_007",
			"FOXY_REV_P03B_008",
			"PICO_REV_P03B_009",
			"FOXY_REV_P03B_010",
			"PICO_REV_P03B_011",
			"FOXY_COVE_GUIDE_002",
			"PICO_REV_P03B_013",
			"PICO_REV_P03B_014",
		],
		at_tide_pillar
	)
	_manager.set_story_flag(GATE_SHOWN)
	step = Step.GATHER
	pico.fly_to(gather_perch.global_position, FLIGHT_SECONDS)
	_show_objective()


func _teach_gathering() -> void:
	pico.fly_to(_player.global_position + PLAYER_PERCH_OFFSET, FLIGHT_SECONDS)
	await pico.landed
	pico.face_toward(_player.global_position)
	await _say(
		[
			"PICO_REV_P03C_001",
			"PICO_COVE_GUIDE_037",
			"PICO_COVE_GUIDE_038",
			"PICO_COVE_GUIDE_039",
			"FOXY_NEW_B04_001",
			"PICO_NEW_B04_002",
		],
		gather_materials
	)
	_manager.set_story_flag(GROVE_TAUGHT)
	pico.fly_to(gather_perch.global_position, FLIGHT_SECONDS)
	_refresh_material_step()
	_show_objective()


## Only a real pickup earns Pico's remarks. The inventory is also refilled when a scene
## loads, which must update the counts silently.
func _on_item_picked_up(item: BaseItem, _quantity: int) -> void:
	if _teaching or not tide_pillar.materials.has(item):
		return
	if step != Step.GATHER and step != Step.REPAIR:
		return
	if _has_materials():
		if not _materials_announced:
			_materials_announced = true
			_announce_materials_ready()
		return
	var missing := tide_pillar.materials[item] - _inventory.count_item(item.item_id)
	if missing > 0:
		# The pickup already has a sound. Keep the material count as a text reminder.
		var reminder := tr("PICO_COVE_GUIDE_040") % [_ui.item_name(item.display_name), missing]
		_ui.remind(reminder, false)


func _on_inventory_changed() -> void:
	if _teaching or (step != Step.GATHER and step != Step.REPAIR):
		return
	_refresh_material_step()
	_show_objective()


func _announce_materials_ready() -> void:
	await _say(
		[
			"PICO_COVE_GUIDE_041",
			"FOXY_NEW_B05_001",
			"PICO_COVE_GUIDE_042",
		],
		materials_ready
	)
	if place == Place.COVE:
		pico.fly_to(follow_stops[-1].global_position, FLIGHT_SECONDS)
	_show_objective()


func _refresh_material_step() -> void:
	if step != Step.TOUR:
		step = Step.REPAIR if _has_materials() else Step.GATHER


func _has_materials() -> bool:
	for item: BaseItem in tide_pillar.materials:
		if not _manager.inventory.has_item(item.item_id, tide_pillar.materials[item]):
			return false
	return true


func _on_story_flag_set(flag: StringName) -> void:
	if _skipping:
		return
	if step == Step.WAYSTONE:
		if flag == WAYSTONE_BUILT and place == Place.COVE:
			_finish_waystone_lesson()
		return
	if flag != tide_pillar.flag or step == Step.TOUR or step == Step.IDLE:
		return
	step = Step.TOUR
	# Paying the materials just looked like a return to gathering and lit the arrow again.
	_sync_grove_arrow()
	if place == Place.COVE:
		_wait_and_tour()
	else:
		_ui.hide()


## Waits for the repair menu to close, then shows the ruins still waiting for Foxy.
func _wait_and_tour() -> void:
	_ui.set_objective(TOUR_TITLE, TOUR_INSTRUCTION)
	while _teaching:
		await get_tree().process_frame
	await _wait_until_playing()
	_teaching = true
	_player.hold_for_dialogue()
	_player.blocked = true
	if pico.is_flying():
		await pico.landed
	await _say_while_teaching(
		[
			"PICO_COVE_GUIDE_043",
			"FOXY_NEW_B06_001",
			"PICO_COVE_GUIDE_044",
			"FOXY_NEW_B06_002",
		]
	)
	var camera := _player.camera as BoundedFollowCamera3D
	var restore_fov := camera.fov
	camera.begin_dialogue_override()
	for site: BuildingSite in tour_stops:
		if not TOUR_LINES.has(site.definition.flag):
			push_warning("PicoCoveGuide: no tour line for %s" % site.definition.flag)
			continue
		await _show_tour_stop(camera, site.global_position, [TOUR_LINES[site.definition.flag]])
	if is_instance_valid(black_market_entrance):
		await _show_tour_stop(camera, black_market_entrance.global_position, BLACK_MARKET_LINES)
	pico.fly_to(_player.global_position + PLAYER_PERCH_OFFSET, TOUR_RETURN_SECONDS)
	camera.restore_cinematic(restore_fov, TOUR_RETURN_SECONDS)
	await get_tree().create_timer(TOUR_RETURN_SECONDS, false).timeout
	if pico.is_flying():
		await pico.landed
	pico.face_toward(_player.global_position)
	await _say_while_teaching(
		[
			"PICO_COVE_GUIDE_046",
			"PICO_COVE_GUIDE_047",
			"PICO_REV_P03E_END_003",
			"PICO_COVE_GUIDE_049",
			"FOXY_NEW_B06_003",
		]
	)
	_manager.set_story_flag(COMPLETED)
	step = Step.IDLE
	_player.blocked = false
	_teaching = false
	_ui.set_objective("", "")
	pico.fly_to(pico.global_position + DEPARTURE_OFFSET, FLIGHT_SECONDS)
	await pico.landed
	pico.queue_free()
	queue_free()


## Camera and Pico visit the same landmark before its explanation starts.
func _show_tour_stop(
	camera: BoundedFollowCamera3D, point: Vector3, lines: PackedStringArray
) -> void:
	pico.fly_to(point + TOUR_PERCH_OFFSET, TOUR_PAN_SECONDS)
	var pan := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pan.tween_method(
		camera.set_bounded_global_position,
		camera.global_position,
		camera.get_target_follow_position(point),
		TOUR_PAN_SECONDS
	)
	await pan.finished
	pico.face_toward(point)
	await _say_while_teaching(lines)


func _say(lines: PackedStringArray, allow_movement: bool) -> void:
	_teaching = true
	if not allow_movement:
		_player.hold_for_dialogue()
	_player.blocked = not allow_movement
	_ui.say(lines, false, allow_movement)
	await _ui.dialogue_finished
	if not allow_movement:
		_player.clear_gameplay_input()
		_player.blocked = false
	_teaching = false
	_reminder_seconds = 0.0


func _say_while_teaching(lines: PackedStringArray) -> void:
	_ui.say(lines)
	await _ui.dialogue_finished


func _wait_until_playing() -> void:
	while _manager.state != _manager.State.PLAYING:
		await _manager.state_changed


## Places Pico on the ground at `point` without a visible flight.
func _snap_pico(point: Vector3) -> void:
	pico.global_position = point
	pico.fly_to(point, SNAP_SECONDS)


func _on_pico_landed() -> void:
	if step != Step.TOUR and is_instance_valid(_player):
		pico.face_toward(_player.global_position)


func _show_objective() -> void:
	_reminder_seconds = 0.0
	_sync_grove_arrow()
	if not OBJECTIVE_TITLES.has(step):
		return
	var instruction := ""
	var progress := ""
	match step:
		Step.REST:
			instruction = REST_INSTRUCTION
		Step.WAYSTONE:
			instruction = _waystone_instruction
		Step.FOLLOW:
			instruction = FOLLOW_INSTRUCTION
		Step.GATHER:
			instruction = GATHER_INSTRUCTION
			progress = _material_progress()
		Step.REPAIR:
			instruction = REPAIR_INSTRUCTION
			progress = _material_progress()
	_ui.set_objective(OBJECTIVE_TITLES[step], instruction, progress, step == Step.WAYSTONE)


func _sync_grove_arrow() -> void:
	if is_instance_valid(grove_arrow):
		grove_arrow.shown = step == Step.GATHER


func _material_progress() -> String:
	var lines := PackedStringArray()
	for item: BaseItem in tide_pillar.materials:
		var needed: int = tide_pillar.materials[item]
		var held := _inventory.count_item(item.item_id)
		lines.append(_ui.format_progress(item.display_name, held, needed))
	return "\n".join(lines)
