extends Node
## Second half of the New Game prologue, after Wreckwake Shore. In Castaway Cove Pico teaches
## the campfire, leads Foxy to the broken Tide Pillar and, once it stands again, flies her
## past the other ruins. In Castaway Grove he teaches gathering. Progress lives in story
## flags, so it survives scene changes, rests, deaths and saves; each scene plays its part.

enum Place { COVE, GROVE }
enum Step { IDLE, REST, FOLLOW, GATHER, REPAIR, TOUR }

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
## Set by Wreckwake Shore when Foxy leaves for the Cove.
const INTRO_COMPLETED := &"pico_intro_completed"
## Set as the first rest starts, so the save it writes already counts the lesson.
const RESTED := &"pico_cove_rested"
const GATE_SHOWN := &"pico_cove_gate_shown"
const GROVE_TAUGHT := &"pico_grove_taught"
## GameSaveSnapshot grants this flag to saves made before the Tide Pillar needed repair.
const COMPLETED := &"pico_cove_completed"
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
	Step.REST: "09  /  A safe fire",
	Step.FOLLOW: "10  /  The Tide Pillar",
	Step.GATHER: "11  /  Gather materials",
	Step.REPAIR: "12  /  Mend the pillar",
}
const REST_INSTRUCTION := (
	"Walk to the campfire on the plaza and press [action=interact].\n"
	+ "Choose Rest and Save to keep your journey."
)
const FOLLOW_INSTRUCTION := "Follow Pico east along the road to the broken Tide Pillar."
const GATHER_INSTRUCTION := "Break boulders, grass and big trees in Castaway Grove."
const TOUR_TITLE := "CASTAWAY COVE"
const WELCOME_INSTRUCTION := "Pico has caught up with you."
const TOUR_INSTRUCTION := "The Tide Pillar stands again. The road to Coral Valley is open."
const BLACK_MARKET_LINES := [
	"See that path off the western road? That's the way into Silas's Black Market.",
	(
		"He buys spare materials and sells supplies and Charms. Bring gold, rookie. "
		+ "That shell-backed miser doesn't trade in favours."
	),
]
## Pico's line for each ruin of the tour, by building flag.
const TOUR_LINES := {
	&"built.forge":
	(
		"That cold forge? A smith's fire roared there once. Mend it and every blade you "
		+ "craft gets cheaper."
	),
	&"built.fire_pillar":
	(
		"North, the Fire Pillar. Broken, just like the Tide one. Behind it sleeps the road "
		+ "to Smithy Mountain."
	),
	&"built.grass_pillar":
	"West, the Grove Pillar. It used to keep the fog out of the Misty Swamp.",
	&"built.hub_waystone":
	"That old waystone could carry you across the whole island in a blink. If it still worked.",
	&"built.wind_pillar":
	(
		"And south, the Wind Pillar. While it lies in pieces, "
		+ "the frozen Frostwind Graveyard stays sealed."
	),
}
const REPAIR_INSTRUCTION := "Back to the Tide Pillar. Press [action=interact] to repair it."
const REMINDERS := {
	Step.REST: "The campfire's on the plaza, rookie. Walk up to it and press [action=interact].",
	Step.FOLLOW: "This way! East, toward the gate. Keep up!",
	Step.GATHER: "Hit things! Boulders for Pebbles, grass for Fiber, big trees for Wood Logs.",
	Step.REPAIR:
	"You've got it all. The Tide Pillar, by the eastern gate. [action=interact] to repair!",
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

var step := Step.IDLE
var _teaching := false
var _follow_stop := -1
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
	if not _place_runs(step):
		pico.queue_free()
		queue_free()
		return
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
	if step == Step.FOLLOW:
		_guide_to_gate()
	_reminder_seconds += delta
	if _reminder_seconds >= REMINDER_SECONDS and REMINDERS.has(step):
		_reminder_seconds = 0.0
		_ui.remind(REMINDERS[step])


func _exit_tree() -> void:
	if _teaching and is_instance_valid(_player):
		_player.blocked = false


func _resolve_step() -> Step:
	if not _manager.has_story_flag(INTRO_COMPLETED) or _manager.has_story_flag(COMPLETED):
		return Step.IDLE
	if tide_pillar.is_restored(_manager):
		return Step.TOUR
	if not _manager.has_story_flag(RESTED):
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
			"Made it! Welcome to Castaway Cove, rookie. Or what the curse left of it.",
			(
				"This was the beating heart of the island once. Forges, merchants, waystones. "
				+ "Then the cursed fog rolled in and broke it all."
			),
			(
				"First thing any sailor learns: find a fire. See the campfire on the plaza? "
				+ "Walk up to it and press [action=interact]."
			),
			(
				"Resting heals you and refills your stamina. Pick Rest and Save and your "
				+ "journey is written down, safe from the sea."
			),
		]
	)
	pico.fly_to(campfire_perch.global_position, FLIGHT_SECONDS)
	_show_objective()


func _on_rest_started(_resting: Player) -> void:
	if step == Step.REST:
		_manager.set_story_flag(RESTED)


func _on_rested(_resting: Player) -> void:
	if step != Step.REST:
		return
	step = Step.FOLLOW
	# Pico waits for the talk below before he starts guiding.
	_teaching = true
	# The rest menu may stay open to show the save result.
	await _wait_until_playing()
	await _say(
		[
			"Feel that? Warm bones, full lungs. That's what a campfire does.",
			(
				"Mind this, though: resting wakes the island back up. Monsters return and "
				+ "whatever you broke grows back."
			),
			(
				"And if the sea ever claims you, you'll wake at the last fire you rested by. "
				+ "Rest often, rookie."
			),
			"Now, east. There's something you need to see. Follow me!",
		]
	)
	_follow_stop = -1
	_show_objective()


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


func _show_the_gate() -> void:
	pico.face_toward(_player.global_position)
	await _say(
		[
			"There. The Tide Pillar, smashed to rubble.",
			(
				"It held the fog off the eastern passage. Now the mist has swallowed the road "
				+ "to Coral Valley, the land to the east."
			),
			(
				"Whatever you came to this island for, my feathers say it waits somewhere "
				+ "out there, past that fog."
			),
			"So that's our heading, rookie: explore Coral Valley. But first, this pillar.",
			(
				"It needs 5 Pebbles, 10 Fiber and 5 Wood Logs. Castaway Grove, down the path "
				+ "south of this road, has every last one."
			),
		]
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
			"Castaway Grove! The storm left plenty lying around here.",
			(
				"Smash the boulders for Pebbles. Cut the tall grass for Fiber. Chop the big "
				+ "trees for Wood Logs."
			),
			(
				"Hit them just like the scarecrow, [action=normal_attack] in rhythm. Each one drops "
				+ "a single piece. Walk over it to pick it up."
			),
			(
				"Five boulders, ten tufts of grass, five big trees. Exactly what the pillar "
				+ "needs, so break them all!"
			),
		]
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
		_ui.remind("%s! %d more to go." % [item.display_name, missing])


func _on_inventory_changed() -> void:
	if _teaching or (step != Step.GATHER and step != Step.REPAIR):
		return
	_refresh_material_step()
	_show_objective()


func _announce_materials_ready() -> void:
	await _say(
		[
			"That's everything! Pebbles, Fiber, Wood. The pillar's as good as new.",
			"Well, it will be once you fix it. Back to the Tide Pillar, rookie. I'll meet you there.",
		]
	)
	if place == Place.COVE:
		pico.fly_to(follow_stops[-1].global_position, FLIGHT_SECONDS)
	_show_objective()


func _refresh_material_step() -> void:
	step = Step.REPAIR if _has_materials() else Step.GATHER


func _has_materials() -> bool:
	for item: BaseItem in tide_pillar.materials:
		if not _manager.inventory.has_item(item.item_id, tide_pillar.materials[item]):
			return false
	return true


func _on_story_flag_set(flag: StringName) -> void:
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
	await _wait_until_playing()
	_teaching = true
	_player.hold_for_dialogue()
	_player.blocked = true
	if pico.is_flying():
		await pico.landed
	await _say_while_teaching(
		[
			"LOOK at that! The Tide Pillar stands again, and the fog over the eastern road is lifting!",
			"But don't puff your chest out yet. Have a look around the Cove.",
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
			"The cursed fog broke this island one piece at a time. We'll mend it the same way.",
			(
				"Gather what you find out there, come home and rebuild. Every pillar you raise "
				+ "pushes the fog back and opens a new road."
			),
			"Coral Valley first. Go find what you came for, and bring this island back to life.",
			"I'll be around, rookie. Someone has to keep you from becoming driftwood again!",
		]
	)
	_manager.set_story_flag(COMPLETED)
	step = Step.IDLE
	_player.blocked = false
	_teaching = false
	_ui.hide()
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


## Blocks Foxy for a talk, then hands control back.
func _say(lines: PackedStringArray) -> void:
	_teaching = true
	_player.hold_for_dialogue()
	_player.blocked = true
	await _say_while_teaching(lines)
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
		Step.FOLLOW:
			instruction = FOLLOW_INSTRUCTION
		Step.GATHER:
			instruction = GATHER_INSTRUCTION
			progress = _material_progress()
		Step.REPAIR:
			instruction = REPAIR_INSTRUCTION
			progress = _material_progress()
	_ui.set_objective(OBJECTIVE_TITLES[step], instruction, progress)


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
