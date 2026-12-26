extends Node
## One-shot New Game prologue. Each lesson advances on real gameplay outcomes. The combat
## lessons drill the Dagger's left-click chain on a practice scarecrow until it sticks.

enum Step { WAKING, MOVE, DASH, SELECT, DRINK, EQUIP, AIM, COMBO, CLEAR, LEAVE }

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
const INTRO_SKIP := preload("res://gameplay/npcs/pico/pico_intro_skip.gd")
const EQUIP_HIGHLIGHT := preload("res://gameplay/npcs/pico/pico_equip_highlight.gd")
const OPENING_CUTSCENE := preload("res://gameplay/npcs/pico/opening_cutscene.gd")
const POTION: Potion = preload("res://data/items/consumables/healing_potion.tres")
const DAGGER: WeaponData = preload("res://data/weapon/weapon_dagger.tres")
const COMPLETED := &"pico_intro_completed"
const WALK_DISTANCE_METERS := 6.0
const DASH_COUNT := 2
const AIM_HIT_COUNT := 3
const PASSAGE_LOG_COUNT := 2
const REMINDER_SECONDS := 20.0
## Minimum gap between remarks about missed swings, so frantic clicking is not spammed.
const WHIFF_REMARK_COOLDOWN_SECONDS := 3.0
## A missed swing farther than this from the scarecrow is blamed on range, not aim.
const DAGGER_REACH_METERS := 3.0
## Lets the scarecrow's straw and splinters fly before Pico starts talking.
const SHATTER_PAUSE_SECONDS := 1.0
const GIFT_SECONDS := 0.85
const GIFT_ARC_METERS := 2.2
const START_HP := 1.0
const WAKING_LINES: PackedStringArray = [
	"PICO_TUTORIAL_001",
	"PICO_TUTORIAL_002",
	"PICO_TUTORIAL_003",
	"PICO_TUTORIAL_004",
]
const LYING: Array[StringName] = [&"G1_Intro_Loop"]
const GETTING_UP: Array[StringName] = [&"G1_Intro_Up"]
## The camera starts this close to the lying Foxy and backs off while she gets up.
const WAKE_CAMERA_DISTANCE_SCALE := 0.35
const WAKE_ZOOM_OUT_SECONDS := 5.0
const FLIGHT_SECONDS := 2.0
const GUIDE_FLIGHT_SECONDS := 1.8
const GUIDE_WAIT_DISTANCE := 6.0
const WAKE_PERCH_OFFSET := Vector3(-2.5, 0.0, -1.8)
const SCARECROW_PERCH_OFFSET := Vector3(2.6, 0.0, 0.8)
const GUIDE_STOPS := [Vector3(2.5, 0.2, -10.0), Vector3(-3.0, 0.2, -17.0)]
const EXIT_PERCH := Vector3(-2.0, 0.2, -27.0)
const PROGRESS_FORMAT := "%s  %d / %d"
const OBJECTIVES := {
	Step.WAKING: ["PICO_TUTORIAL_006", "PICO_TUTORIAL_007"],
	Step.MOVE: ["PICO_TUTORIAL_008", "PICO_TUTORIAL_009"],
	Step.DASH: ["PICO_TUTORIAL_010", "PICO_TUTORIAL_011"],
	Step.SELECT: ["PICO_TUTORIAL_012", "PICO_TUTORIAL_013"],
	Step.DRINK: ["PICO_TUTORIAL_014", "PICO_TUTORIAL_015"],
	Step.EQUIP: ["PICO_TUTORIAL_016", "PICO_TUTORIAL_017"],
	Step.AIM: ["PICO_TUTORIAL_018", "PICO_TUTORIAL_019"],
	Step.COMBO:
	[
		"PICO_TUTORIAL_020",
		"PICO_TUTORIAL_021",
	],
	Step.LEAVE:
	[
		"PICO_TUTORIAL_022",
		"PICO_TUTORIAL_023",
	],
}
const REMINDERS := {
	Step.MOVE: "PICO_TUTORIAL_024",
	Step.DASH: "PICO_TUTORIAL_025",
	Step.SELECT: "PICO_TUTORIAL_026",
	Step.DRINK: "PICO_TUTORIAL_027",
	Step.EQUIP: "PICO_TUTORIAL_028",
	Step.AIM: "PICO_TUTORIAL_029",
	Step.COMBO: "PICO_TUTORIAL_030",
	Step.LEAVE: "PICO_TUTORIAL_031",
}
const AIM_CHEERS: PackedStringArray = [
	"PICO_TUTORIAL_032",
	"PICO_TUTORIAL_033",
]
## One call per chained cut before the finisher; the finisher itself ends the lesson.
const COMBO_CALLOUTS: PackedStringArray = [
	"PICO_COMBO_ONE",
	"PICO_TUTORIAL_034",
	"PICO_TUTORIAL_035",
]
const WHIFF_TOO_FAR := "PICO_TUTORIAL_036"
const WHIFF_OFF_TARGET := "PICO_TUTORIAL_037"
const CHAIN_RESET := "PICO_TUTORIAL_038"
const LOGS_LATER := "PICO_TUTORIAL_LOGS_LATER"

var step: Step = Step.WAKING
var _teaching := false
var _skipping := false
var _skip: Node
var _teaching_before_skip := false
var _distance := 0.0
var _last_position := Vector3.ZERO
var _reminder_seconds := 0.0
var _whiff_cooldown_seconds := 0.0
var _dashes := 0
var _aim_hits := 0
var _combo_hits := 0
var _chain_restarted := false
var _broken_logs := 0
var _opened_inventory := false
var _swing_open := false
var _swing_landed := false
var _swing_combo_index := -1
var _guide_stop := 0
var _finisher_index := 0
var _ui: CanvasLayer
## Absent when this save has already shown it.
var _opening: OPENING_CUTSCENE
var _equip_highlight: EQUIP_HIGHLIGHT
var _player: Player
var _room: BaseRoom
var _manager: Node
var _pico: Node3D
var _scarecrow: DestructibleProp


func _ready() -> void:
	add_to_group(&"skippable_tutorial")
	_room = get_parent() as BaseRoom
	_player = _room.get_node("Foxy") as Player
	_pico = _room.get_node("Pico") as Node3D
	# He waits off screen until his flight in; hidden, his wings stay silent behind Foxy's
	# closed eyes.
	_pico.hide()
	_scarecrow = _room.get_node("PracticeScarecrow") as DestructibleProp
	_manager = get_node("/root/GameManager")
	_finisher_index = DAGGER.normal_attack.combo_steps.size() - 1
	_ui = UI.new()
	_ui.watched_node = _player
	add_child(_ui)
	if not OPENING_CUTSCENE.has_played(_manager):
		_opening = OPENING_CUTSCENE.new()
		add_child(_opening)
	_pico.landed.connect(_on_pico_landed)
	_room.set_exits_locked(true)
	_player.tutorial_active = true
	_player.blocked = true
	_player.hold_for_dialogue()
	_prepare_shipwrecked_player()
	# The castaway stays hunched over through Pico's lessons until the potion heals her.
	_player.performance.tired_while_held = true
	for log_prop: Node in _room.get_node("PassageLogs").get_children():
		log_prop.destroyed.connect(_on_log_destroyed)
		log_prop.refused.connect(_on_log_refused)
	_player.dash_finished.connect(_on_dash_finished)
	_player.potion.equipped_potion_changed.connect(_on_potion_selected)
	_player.potion.feedback_requested.connect(_on_potion_feedback)
	_player.weapon_controller.attack_started.connect(_on_attack_started)
	_player.weapon_controller.attack_finished.connect(_judge_swing)
	_player.weapon_controller.damage_dealt.connect(_on_damage_dealt)
	_manager.state_changed.connect(_on_game_state_changed)
	_set_objective()
	# Loading owns the pause/fade. Eyes start only after it has fully finished.
	if _manager.state == _manager.State.TRANSITION:
		_manager.scene_transition_finished.connect(_wake, CONNECT_ONE_SHOT)
	else:
		_wake.call_deferred()


func _process(delta: float) -> void:
	if _teaching or step == Step.WAKING or not is_instance_valid(_player):
		return
	if _player.inventory_ui.is_open():
		if step == Step.EQUIP:
			_opened_inventory = true
		return
	if _player.potion_selection_active:
		return
	_whiff_cooldown_seconds = maxf(0.0, _whiff_cooldown_seconds - delta)
	_reminder_seconds += delta
	if _reminder_seconds >= REMINDER_SECONDS and REMINDERS.has(step):
		_reminder_seconds = 0.0
		_ui.remind(REMINDERS.get(step, ""))
	match step:
		Step.MOVE:
			_track_walking()
		Step.EQUIP:
			var equipped := _player.weapon_controller.equipped
			if _opened_inventory and equipped != null and equipped.definition == DAGGER:
				_teach(
					Step.AIM,
					[
			"PICO_TUTORIAL_039",
			"PICO_TUTORIAL_040",
			"PICO_TUTORIAL_041",
			"PICO_TUTORIAL_042",
		]
				)
		Step.CLEAR:
			_guide_to_passage()
			if _broken_logs >= PASSAGE_LOG_COUNT:
				_open_passage()


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.tutorial_active = false
		_player.tutorial_actions = []
		_player.blocked = false
		_player.performance.tired_while_held = false


func can_skip_tutorial() -> bool:
	return not _skipping and not _manager.has_story_flag(INTRO_SKIP.COMPLETED)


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


func _prepare_shipwrecked_player() -> void:
	_manager.gold_wallet.try_spend(_manager.gold_wallet.get_balance())
	var inventory: Inventory = _manager.inventory
	for slot: InventorySlot in inventory.slots:
		if not slot.is_empty():
			inventory.remove_item(slot.item.item_id, slot.quantity)
	_player.potion.unequip_secondary_potion()
	_player.potion.unequip_potion()
	for entry: WeaponCollectionEntry in _player.weapon_controller.collection:
		_player.weapon_controller.set_weapon_owned(entry.definition.weapon_id, false)
	_player.charm_registry.restore_owned_ids([])
	_player.hp.set_current_hp(START_HP)
	_player.chaos.consume(_player.chaos.current)


func _wake() -> void:
	# Held since the room loaded, Foxy has not touched the ground yet. Her first free frame would
	# count as a fall and cut the tired pose she keeps through the lessons.
	_player.apply_floor_snap()
	_player.visual.play_performance(LYING, 0)
	_wake_camera().zoom_follow_distance(WAKE_CAMERA_DISTANCE_SCALE)
	await _play_opening_cutscene()
	_ui.say(WAKING_LINES, true)
	await _ui.dialogue_finished
	# Only Pico's lines drive the bird's speaking animation, including during exchanges.
	_ui.speech_changed.connect(_pico.set_speaking)
	_ui.eyes_nearly_open.connect(_get_up, CONNECT_ONE_SHOT)
	await _ui.open_eyes()
	# Pico only sets off once Foxy stands and the camera has settled. The tired clip that may
	# follow getting up is not worth waiting for.
	while (
		(_player.visual.is_performing() and not _player.performance.keeps_tired_pose())
		or not _is_wake_camera_back()
	):
		await get_tree().process_frame
	var perch := _player.global_position + WAKE_PERCH_OFFSET
	perch.y = 0.2
	_pico.show()
	_pico.fly_to(perch, FLIGHT_SECONDS)
	await _pico.landed
	_teach(
		Step.MOVE,
		[
			"PICO_P01_001",
			"FOXY_P01_002",
			"PICO_P01_003",
			"FOXY_P01_004",
			"PICO_P01_005",
			"FOXY_P01_006",
			"PICO_P01_007",
			"FOXY_P01_008",
			"PICO_P01_009",
			"FOXY_P01_010",
			"PICO_P01_011",
			"FOXY_P01_012",
			"PICO_P01_013",
			"FOXY_P01_014",
			"PICO_P01_015",
			"FOXY_P01_016",
			"PICO_P01_017",
			"FOXY_P01_018",
			"PICO_P01_019",
			"FOXY_P01_020",
			"PICO_P01_021",
			"PICO_TUTORIAL_046",
		]
	)


func _get_up() -> void:
	_player.visual.play_performance(GETTING_UP)
	_wake_camera().zoom_follow_distance(1.0, WAKE_ZOOM_OUT_SECONDS)


func _wake_camera() -> BoundedFollowCamera3D:
	return _player.camera as BoundedFollowCamera3D


func _is_wake_camera_back() -> bool:
	return is_equal_approx(_wake_camera().follow_distance_scale, 1.0)


## Plays once per save, over Foxy's closed eyes, so the comic ends where the waking lines begin.
func _play_opening_cutscene() -> void:
	if _opening == null:
		return
	_opening.play()
	await _opening.finished
	OPENING_CUTSCENE.mark_played(_manager)


func _teach(next_step: Step, lines: PackedStringArray) -> void:
	if _teaching:
		return
	_teaching = true
	_player.hold_for_dialogue()
	_player.blocked = true
	if _pico.is_flying():
		await _pico.landed
	if next_step == Step.AIM or next_step == Step.COMBO:
		_pico.face_toward(_scarecrow.global_position)
	_ui.say(lines)
	await _ui.dialogue_finished
	if next_step == Step.SELECT:
		await _throw_gift(POTION.icon)
		_manager.inventory.add_item(POTION, 1)
	elif next_step == Step.EQUIP:
		await _throw_gift(DAGGER.icon)
		_player.weapon_controller.grant_unforged_weapon(DAGGER.weapon_id)
	step = next_step
	_player.tutorial_actions = ["move"]
	if step >= Step.DASH:
		_player.tutorial_actions.append("dash")
	if step >= Step.SELECT:
		_player.tutorial_actions.append("swap_potion")
	if step >= Step.DRINK:
		_player.tutorial_actions.append("potion")
	if step >= Step.EQUIP:
		_player.tutorial_actions.append("inventory")
	if step >= Step.AIM:
		_player.tutorial_actions.append("normal_attack")
	_last_position = _player.global_position
	_reminder_seconds = 0.0
	_whiff_cooldown_seconds = 0.0
	_swing_open = false
	_set_objective(_progress_text())
	_sync_equip_highlight()
	_player.clear_gameplay_input()
	_player.blocked = false
	_teaching = false
	match step:
		Step.AIM:
			_pico.fly_to(_scarecrow.global_position + SCARECROW_PERCH_OFFSET, FLIGHT_SECONDS)
		Step.CLEAR:
			for log_prop: Node in _room.get_node("PassageLogs").get_children():
				log_prop.locked = false
			_guide_stop = 0
			_pico.fly_to(GUIDE_STOPS[0], FLIGHT_SECONDS)


func _sync_equip_highlight() -> void:
	if step == Step.EQUIP:
		_equip_highlight = EQUIP_HIGHLIGHT.new()
		add_child(_equip_highlight)
		_equip_highlight.setup(_player.inventory_ui, _player.weapon_controller, DAGGER)
	elif is_instance_valid(_equip_highlight):
		_equip_highlight.queue_free()


func _open_passage() -> void:
	step = Step.LEAVE
	_reminder_seconds = 0.0
	_manager.set_story_flag(COMPLETED)
	_player.tutorial_active = false
	_room.set_exits_locked(false)
	_ui.complete_objective()
	_ui.highlighted_action = &""
	_pico.fly_to(EXIT_PERCH, FLIGHT_SECONDS)


func _track_walking() -> void:
	var position_now := _player.global_position
	if not _player.move_direction.is_zero_approx() and _player.is_on_floor():
		_distance += Vector2(position_now.x, position_now.z).distance_to(
			Vector2(_last_position.x, _last_position.z)
		)
	_last_position = position_now
	if _distance < WALK_DISTANCE_METERS:
		return
	_teach(
		Step.DASH,
		[
			"PICO_TUTORIAL_047",
			"PICO_TUTORIAL_048",
			"PICO_TUTORIAL_049",
		]
	)


func _throw_gift(icon: Texture2D) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = icon
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.pixel_size = 1.1 / float(maxi(icon.get_width(), icon.get_height()))
	_room.add_child(sprite)
	var origin := _pico.global_position + Vector3.UP
	var destination := _player.global_position + Vector3.UP
	var toss := create_tween()
	toss.tween_method(_gift_step.bind(sprite, origin, destination), 0.0, 1.0, GIFT_SECONDS)
	await toss.finished
	sprite.queue_free()


func _guide_to_passage() -> void:
	if _guide_stop >= GUIDE_STOPS.size() - 1 or _pico.is_flying():
		return
	if _player.global_position.distance_to(_pico.global_position) <= GUIDE_WAIT_DISTANCE:
		_guide_stop += 1
		_pico.fly_to(GUIDE_STOPS[_guide_stop], GUIDE_FLIGHT_SECONDS)


func _gift_step(progress: float, sprite: Sprite3D, origin: Vector3, target: Vector3) -> void:
	sprite.global_position = origin.lerp(target, progress)
	sprite.global_position.y += sin(progress * PI) * GIFT_ARC_METERS
	sprite.rotation.z = progress * TAU


func _on_dash_finished(interrupted: bool) -> void:
	if step != Step.DASH or interrupted or _teaching:
		return
	_dashes = mini(_dashes + 1, DASH_COUNT)
	_set_objective(_progress_text())
	if _dashes < DASH_COUNT:
		_reminder_seconds = 0.0
		_ui.remind("PICO_TUTORIAL_050")
		return
	(
		_teach
		. call_deferred(
			Step.SELECT,
			[
			"PICO_TUTORIAL_051",
			"PICO_TUTORIAL_052",
			"PICO_TUTORIAL_053",
		]
		)
	)


func _on_potion_selected(potion: Potion) -> void:
	if step == Step.SELECT and potion == POTION and not _teaching:
		_teach.call_deferred(Step.DRINK, ["PICO_TUTORIAL_054"])


func _on_potion_feedback(kind: int, potion: Potion, restored: Vector2) -> void:
	if step != Step.DRINK or kind != PotionComponent.Feedback.USED:
		return
	if potion == POTION and restored.x > 0.0 and not _teaching:
		(
			_teach
			. call_deferred(
				Step.EQUIP,
				[
			"PICO_TUTORIAL_055",
			"PICO_TUTORIAL_056",
			"PICO_TUTORIAL_057",
			"FOXY_TUTORIAL_003",
			"PICO_TUTORIAL_058",
		]
			)
		)


func _on_attack_started(context: AttackContext) -> void:
	if context.action != &"normal":
		return
	_judge_swing()
	var previous_index := _swing_combo_index
	_swing_open = true
	_swing_landed = false
	_swing_combo_index = context.combo_index
	# Back at the first cut before the finisher means the click came late. Only call it out
	# once the chain was connecting; misses already get their own remark.
	var chain_reset := (
		step == Step.COMBO
		and context.combo_index == 0
		and previous_index >= 0
		and previous_index < _finisher_index
		and _combo_hits > 0
	)
	if chain_reset:
		_combo_hits = 0
		_chain_restarted = true
		_set_objective(_progress_text())
		_ui.remind(CHAIN_RESET)
		_whiff_cooldown_seconds = WHIFF_REMARK_COOLDOWN_SECONDS


func _on_damage_dealt(_damage: DamageContext, target: Node, _applied_hp: float) -> void:
	if _teaching or not is_instance_valid(_scarecrow) or target != _scarecrow:
		return
	_swing_landed = true
	_reminder_seconds = 0.0
	match step:
		Step.AIM:
			_aim_hits = mini(_aim_hits + 1, AIM_HIT_COUNT)
			_set_objective(_progress_text())
			if _aim_hits >= AIM_HIT_COUNT:
				(
					_teach
					. call_deferred(
						Step.COMBO,
						[
			"PICO_TUTORIAL_059",
			"PICO_TUTORIAL_060",
			"PICO_TUTORIAL_061",
			"PICO_TUTORIAL_062",
		]
					)
				)
				return
			_ui.remind(AIM_CHEERS[mini(_aim_hits, AIM_CHEERS.size()) - 1])
		Step.COMBO:
			_land_combo_hit(_swing_combo_index)


func _land_combo_hit(combo_index: int) -> void:
	_combo_hits = combo_index + 1
	_set_objective(_progress_text())
	if combo_index >= _finisher_index:
		_finish_combo_lesson()
		return
	var callout: String = COMBO_CALLOUTS[mini(combo_index, COMBO_CALLOUTS.size() - 1)]
	# The first cut of a restarted chain keeps the timing advice on screen instead of "PICO_COMBO_ONE".
	if _chain_restarted and combo_index == 0:
		callout = CHAIN_RESET
	_chain_restarted = false
	_ui.remind(callout)


func _finish_combo_lesson() -> void:
	# Holds reminders and further hits while the scarecrow's straw settles.
	_teaching = true
	_scarecrow.break_from_impact.call_deferred()
	await get_tree().create_timer(SHATTER_PAUSE_SECONDS, false).timeout
	_teaching = false
	_teach(
		Step.CLEAR,
		[
			"PICO_E01_001",
			"FOXY_E01_002",
			"PICO_E01_003",
			"FOXY_E01_004",
			"PICO_TUTORIAL_064",
			"PICO_TUTORIAL_065",
			"PICO_TUTORIAL_066",
			"PICO_TUTORIAL_067",
			"PICO_E01_005",
		]
	)


func _judge_swing() -> void:
	if not _swing_open:
		return
	_swing_open = false
	if _swing_landed or _teaching or (step != Step.AIM and step != Step.COMBO):
		return
	if _whiff_cooldown_seconds > 0.0 or not is_instance_valid(_scarecrow):
		return
	_whiff_cooldown_seconds = WHIFF_REMARK_COOLDOWN_SECONDS
	var distance := _player.global_position.distance_to(_scarecrow.global_position)
	_ui.remind(WHIFF_TOO_FAR if distance > DAGGER_REACH_METERS else WHIFF_OFF_TARGET)


func _on_pico_landed() -> void:
	if (step == Step.AIM or step == Step.COMBO) and is_instance_valid(_scarecrow):
		_pico.face_toward(_scarecrow.global_position)
	elif step == Step.CLEAR and _guide_stop == GUIDE_STOPS.size() - 1:
		_pico.face_toward(_pico.global_position + Vector3.RIGHT)


## Also holds back the missed-swing remark, which would talk over this one.
func _on_log_refused() -> void:
	if _teaching or (step != Step.AIM and step != Step.COMBO):
		return
	_swing_landed = true
	if _whiff_cooldown_seconds <= 0.0:
		_whiff_cooldown_seconds = WHIFF_REMARK_COOLDOWN_SECONDS
		_ui.remind(LOGS_LATER)


func _on_log_destroyed() -> void:
	_broken_logs += 1


func _on_game_state_changed(state: int) -> void:
	# Inventory pauses this controller, so remember opening from the manager signal.
	if step == Step.EQUIP and state == _manager.State.INVENTORY:
		_opened_inventory = true
		_player.inventory_ui.select_tab(InventoryUI.Tab.WEAPONS)


## Counter line under the current objective, empty for lessons without a count.
func _progress_text() -> String:
	match step:
		Step.DASH:
			return PROGRESS_FORMAT % [tr("PICO_TUTORIAL_070"), _dashes, DASH_COUNT]
		Step.AIM:
			return PROGRESS_FORMAT % [tr("PICO_TUTORIAL_071"), _aim_hits, AIM_HIT_COUNT]
		Step.COMBO:
			return PROGRESS_FORMAT % [tr("PICO_TUTORIAL_072"), _combo_hits, _finisher_index + 1]
	return ""


func _set_objective(progress: String = "") -> void:
	var display_step := Step.LEAVE if step == Step.CLEAR else step
	var text: Array = OBJECTIVES[display_step]
	_ui.set_objective(text[0], text[1], progress)
	# The logs share the last objective line, but breaking them still takes Attack.
	_ui.highlighted_action = &"normal_attack" if step == Step.CLEAR else &""
