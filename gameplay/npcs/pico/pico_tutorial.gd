extends Node
## One-shot New Game prologue. Each lesson advances on real gameplay outcomes. The combat
## lessons drill the Dagger's left-click chain on a practice scarecrow until it sticks.

enum Step { WAKING, MOVE, DASH, SELECT, DRINK, EQUIP, AIM, COMBO, CLEAR, LEAVE }

const UI := preload("res://gameplay/npcs/pico/pico_tutorial_ui.gd")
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
	"Cold... Why is everything so cold?",
	"The storm... wood breaking... then the water.",
	"Sand beneath my fingers...? The sea washed me ashore.",
	"Come on, Foxy. Breathe. Just... open your eyes.",
]
const FLIGHT_SECONDS := 2.0
const GUIDE_FLIGHT_SECONDS := 1.8
const GUIDE_WAIT_DISTANCE := 6.0
const WAKE_PERCH_OFFSET := Vector3(-2.5, 0.0, -1.8)
const SCARECROW_PERCH_OFFSET := Vector3(2.6, 0.0, 0.8)
const GUIDE_STOPS := [Vector3(2.5, 0.2, -10.0), Vector3(-3.0, 0.2, -17.0)]
const EXIT_PERCH := Vector3(-2.0, 0.2, -27.0)
const PROGRESS_FORMAT := "%s  %d / %d"
const OBJECTIVES := {
	Step.WAKING: ["WRECKWAKE SHORE", "The storm has passed..."],
	Step.MOVE:
	[
		"01  /  Find your feet",
		"[action=up][action=left][action=down][action=right]  -  walk along the shore"
	],
	Step.DASH: ["02  /  A quick escape", "Move + tap [action=dash]  -  dash"],
	Step.SELECT:
	[
		"03  /  Catch your breath",
		"Hold [action=swap_potion], point at the Healing Potion, release [action=swap_potion]"
	],
	Step.DRINK: ["04  /  Drink up", "[action=potion]  -  drink your ready potion"],
	Step.EQUIP:
	[
		"05  /  Your old blade",
		"[action=inventory] > Weapons > Dagger > Equip, then close with [action=inventory]"
	],
	Step.AIM:
	["06  /  Strike true", "Walk up close, cursor on the scarecrow, [action=normal_attack] to cut"],
	Step.COMBO:
	[
		"07  /  Find the rhythm",
		(
			"[action=normal_attack] [action=normal_attack] [action=normal_attack] "
			+ "[action=normal_attack]  -  strike again before each cut ends"
		),
	],
	Step.LEAVE:
	[
		"CASTAWAY COVE",
		(
			"Head north up the pier. Pico will meet you there.\n"
			+ "[action=up][action=left][action=down][action=right]  Walk\n"
			+ "[action=dash]  Dash\n"
			+ "[action=normal_attack]  Attack, strike in rhythm\n"
			+ "Hold [action=swap_potion]  Ready a potion\n"
			+ "[action=potion]  Drink\n"
			+ "[action=inventory]  Pack and weapons"
		),
	],
}
const REMINDERS := {
	Step.MOVE:
	(
		"Those legs survived the sea. [action=up][action=left][action=down][action=right], "
		+ "rookie. One foot, then the other."
	),
	Step.DASH: "Hold a direction and tap [action=dash]. Nothing? Your stamina needs a breather.",
	Step.SELECT:
	(
		"Hold [action=swap_potion], hover over the red bottle, then RELEASE [action=swap_potion]. "
		+ "Don't just tap it!"
	),
	Step.DRINK: "[action=potion], rookie. The medicine belongs in you, not in your pocket.",
	Step.EQUIP:
	"[action=inventory] opens your pack. Weapons, Dagger, Equip. Then [action=inventory] to close it.",
	Step.AIM: "Walk right up to the scarecrow. Cursor on the straw, then [action=normal_attack].",
	Step.COMBO:
	"Don't wait for the swing to end! Press [action=normal_attack] again while the blade still moves.",
	Step.LEAVE: "North, rookie. Up the pier to Castaway Cove. I'll be waiting!",
}
const AIM_CHEERS: PackedStringArray = [
	"That's it! Feel that? Two more.",
	"Again! Cursor on the straw, then attack. One more!",
]
## One call per chained cut before the finisher; the finisher itself ends the lesson.
const COMBO_CALLOUTS: PackedStringArray = [
	"One!",
	"Two! Keep swinging!",
	"Three! Now the FINISHER!",
]
const WHIFF_TOO_FAR := "Too far! A dagger only reaches an arm's length. Walk closer."
const WHIFF_OFF_TARGET := "Missed! Put your cursor right on the scarecrow before you swing."
const CHAIN_RESET := "Too slow, the chain started over! Strike again before the cut finishes."

var step: Step = Step.WAKING
var _teaching := false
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
var _player: Player
var _room: BaseRoom
var _manager: Node
var _pico: Node3D
var _scarecrow: DestructibleProp


func _ready() -> void:
	_room = get_parent() as BaseRoom
	_player = _room.get_node("Foxy") as Player
	_pico = _room.get_node("Pico") as Node3D
	_scarecrow = _room.get_node("PracticeScarecrow") as DestructibleProp
	_manager = get_node("/root/GameManager")
	_finisher_index = DAGGER.normal_attack.combo_steps.size() - 1
	_ui = UI.new()
	_ui.watched_node = _player
	add_child(_ui)
	_pico.landed.connect(_on_pico_landed)
	_room.set_exits_locked(true)
	_player.tutorial_active = true
	_player.blocked = true
	_player.hold_for_dialogue()
	_prepare_shipwrecked_player()
	for log_prop: Node in _room.get_node("PassageLogs").get_children():
		log_prop.destroyed.connect(_on_log_destroyed)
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
						"There she is. A blade does nobody any good at the bottom of a pack.",
						(
							"See that scarecrow? I rigged it from storm junk while you were "
							+ "snoring. Meet your sparring partner."
						),
						(
							"Walk up close and put your cursor on it. Your blade follows the "
							+ "cursor, not your nose."
						),
						(
							"Then press [action=normal_attack] to cut. Land three clean hits. "
							+ "It won't hit back. Probably."
						),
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
	_ui.say(WAKING_LINES, true)
	await _ui.dialogue_finished
	# Pico's speaking animation only follows her own dialogue after Foxy's monologue.
	_ui.speech_changed.connect(_pico.set_speaking)
	await _ui.open_eyes()
	var perch := _player.global_position + WAKE_PERCH_OFFSET
	perch.y = 0.2
	_pico.fly_to(perch, FLIGHT_SECONDS)
	await _pico.landed
	_teach(
		Step.MOVE,
		[
			"Oi! OI! ...Ha, there's breath in you after all. Thought the storm had kept you.",
			"Fished you out of that wreck myself, I did. You're welcome. Captain Pico, at your service.",
			(
				"Yes, CAPTAIN. Don't let the feathers fool you. This island's curse has a rotten "
				+ "sense of humour."
			),
			(
				"The tide stole your gear and you can barely stand. So, small steps first. "
				+ "Walk with [action=up][action=left][action=down][action=right]."
			),
		]
	)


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
	_player.clear_gameplay_input()
	_player.blocked = false
	_teaching = false
	match step:
		Step.AIM:
			_pico.fly_to(_scarecrow.global_position + SCARECROW_PERCH_OFFSET, FLIGHT_SECONDS)
		Step.CLEAR:
			_guide_stop = 0
			_pico.fly_to(GUIDE_STOPS[0], FLIGHT_SECONDS)


func _open_passage() -> void:
	step = Step.LEAVE
	_reminder_seconds = 0.0
	_manager.set_story_flag(COMPLETED)
	_player.tutorial_active = false
	_room.set_exits_locked(false)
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
			"Wobbly, but walking! Now, this island bites. When something lunges, you don't stroll away.",
			"Move and tap [action=dash] to dash. Twice, so I know it wasn't luck.",
			"Each dash spends stamina. Let it refill between bursts, or you'll be stuck mid-stumble.",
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
		_ui.remind("Ha! Once more. Mind the stamina!")
		return
	(
		_teach
		. call_deferred(
			Step.SELECT,
			[
				"Quick feet! But you're white as sea foam, and one more scratch would finish you.",
				"Here, a Healing Potion. Catch!",
				(
					"Hold [action=swap_potion] to open your Quick Potions. Point at the bottle, then let go of "
					+ "[action=swap_potion] to ready it."
				),
			]
		)
	)


func _on_potion_selected(potion: Potion) -> void:
	if step == Step.SELECT and potion == POTION and not _teaching:
		_teach.call_deferred(
			Step.DRINK,
			["That's the one, ready in your hand. Now press [action=potion] to drink it."]
		)


func _on_potion_feedback(kind: int, potion: Potion, restored: Vector2) -> void:
	if step != Step.DRINK or kind != PotionComponent.Feedback.USED:
		return
	if potion == POTION and restored.x > 0.0 and not _teaching:
		(
			_teach
			. call_deferred(
				Step.EQUIP,
				[
					(
						"Colour in your cheeks again! Mind the bottle count, though. Medicine "
						+ "doesn't grow on parrots."
					),
					(
						"Remember: hold [action=swap_potion] to ready a potion, "
						+ "[action=potion] to drink it. Say it back in your sleep."
					),
					"Now, this washed up beside you. Familiar weight, eh? Catch!",
					(
						"Open your pack with [action=inventory], go to Weapons, choose the Dagger and "
						+ "Equip it. [action=inventory] again closes the pack."
					),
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
							"Ha! Now you're remembering. But single pokes won't scare anything on this island.",
							"Your Dagger chains: three quick cuts, then a heavy finisher. The trick is rhythm.",
							(
								"Press [action=normal_attack] again while the last cut is still swinging. "
								+ "Wait too long and the chain starts over."
							),
							"Land the whole chain on the scarecrow. Cut, cut, cut, FINISHER!",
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
	# The first cut of a restarted chain keeps the timing advice on screen instead of "One!".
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
			"HA! Straw everywhere! THAT is a finisher, rookie.",
			(
				"Remember the beat. Strike, strike, strike, and commit to the last one. It hits "
				+ "hardest, but it needs a heartbeat to wind up."
			),
			"Before we go on, let's run through everything I taught you. Eyes up, rookie.",
			(
				"[action=up][action=left][action=down][action=right] to walk, and [action=dash] to dash out of "
				+ "trouble. [action=normal_attack] to attack, striking again before each cut ends "
				+ "to chain the combo."
			),
			(
				"Hold [action=swap_potion] to ready a potion, release it on the bottle you want, then "
				+ "[action=potion] to drink. [action=inventory] opens your pack and your weapons."
			),
			"I scribbled it all in the corner of your screen, in case that bump on your head wins.",
			(
				"Castaway Cove lies north, up that pier. I'll fly ahead. Come along when "
				+ "you're ready, rookie."
			),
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
			return PROGRESS_FORMAT % ["Dashes", _dashes, DASH_COUNT]
		Step.AIM:
			return PROGRESS_FORMAT % ["Hits landed", _aim_hits, AIM_HIT_COUNT]
		Step.COMBO:
			return PROGRESS_FORMAT % ["Chain", _combo_hits, _finisher_index + 1]
	return ""


func _set_objective(progress: String = "") -> void:
	var display_step := Step.LEAVE if step == Step.CLEAR else step
	var text: Array = OBJECTIVES[display_step]
	var instruction: String = text[1]
	# The control summary is the card Pico "scribbled in the corner": it never folds away.
	if display_step == Step.LEAVE:
		var card := instruction if progress.is_empty() else instruction + "\n" + progress
		_ui.set_objective(text[0], "", card)
		return
	_ui.set_objective(text[0], instruction, progress)
