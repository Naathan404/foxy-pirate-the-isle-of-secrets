extends VBoxContainer
## Development-only buttons use the skills configured for the active boss phase.

const SKILL_DATA := preload("res://data/bosses/seraphina_skill_data.gd")
const BUTTON_MINIMUM_SIZE := Vector2(172.0, 32.0)
# Starting a skill halfway through another one tears the body out of its current pose.
const READY_STATES: Array[String] = ["PATROL", "RECOVERY"]
const NO_SKILL := -1
# A whip pressed out of reach would only sweep empty ground, so let the tail come closer first.
const WHIP_REACH_WAIT_SECONDS := 6.0
const QUEUED_TINT := Color(1.0, 0.85, 0.35)

var _boss: SeraphinaBoss
var _buttons: HFlowContainer
var _queued_kind := NO_SKILL
var _reach_wait_left := 0.0


func setup(boss: SeraphinaBoss) -> void:
	_boss = boss
	var heading := Label.new()
	heading.text = "DEBUG_SERAPHINA_SKILLS"
	add_child(heading)
	_buttons = HFlowContainer.new()
	_buttons.add_theme_constant_override("h_separation", 8)
	_buttons.add_theme_constant_override("v_separation", 8)
	add_child(_buttons)
	_boss.phase_changed.connect(_refresh_phase)
	_refresh_phase(_boss.phase_index)


func _process(delta: float) -> void:
	if not is_instance_valid(_boss):
		return
	var disabled := not _boss.fighting or _boss.dead
	for child: Node in _buttons.get_children():
		if child is Button:
			(child as Button).disabled = disabled
	_reach_wait_left -= delta
	if disabled:
		_queue_skill(NO_SKILL)
	elif _queued_kind != NO_SKILL and _can_start_skill():
		var kind := _queued_kind
		_queue_skill(NO_SKILL)
		_boss.trigger_skill_for_test(kind)


func _refresh_phase(index: int) -> void:
	_queued_kind = NO_SKILL
	if not is_instance_valid(_boss) or _boss.boss_data == null:
		return
	for child: Node in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	if index < 0 or index >= _boss.boss_data.phases.size():
		return
	for base_skill: BossSkillData in _boss.boss_data.phases[index].skills:
		var skill := base_skill as SeraphinaSkillData
		if skill == null:
			continue
		var button := Button.new()
		button.name = "Skill%d" % int(skill.kind)
		button.text = _skill_text_key(skill.kind)
		button.custom_minimum_size = BUTTON_MINIMUM_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = not _boss.fighting or _boss.dead
		button.pressed.connect(_activate_skill.bind(int(skill.kind)))
		_buttons.add_child(button)


func _activate_skill(kind: int) -> void:
	if not is_instance_valid(_boss) or not _boss.fighting or _boss.dead:
		return
	var phase := _boss.phase_index
	if phase < 0 or phase >= _boss.boss_data.phases.size():
		return
	for base_skill: BossSkillData in _boss.boss_data.phases[phase].skills:
		var skill := base_skill as SeraphinaSkillData
		if skill != null and int(skill.kind) == kind:
			_queue_skill(kind)
			return


func _can_start_skill() -> bool:
	return (
		_boss.get_current_state_name() in READY_STATES
		and not _boss.get_visual_bridge().body_tied_up
		and not (
			_queued_kind == SKILL_DATA.Kind.SERPENT_LUNGE and _boss.get_visual_bridge().uncoiling
		)
		and (
			_queued_kind != SKILL_DATA.Kind.TAIL_WHIP or _reach_wait_left <= 0.0
			or _boss.get_visual_bridge().tail_lash.can_reach(_boss._target_position())
		)
	)


func _queue_skill(kind: int) -> void:
	_queued_kind = kind
	_reach_wait_left = WHIP_REACH_WAIT_SECONDS
	for child: Node in _buttons.get_children():
		if child is Button:
			var queued := child.name == "Skill%d" % kind
			(child as Button).modulate = QUEUED_TINT if queued else Color.WHITE


func _skill_text_key(kind: SeraphinaSkillData.Kind) -> String:
	match kind:
		SKILL_DATA.Kind.COBRA_SLAM:
			return "DEBUG_SERAPHINA_COBRA_SLAM"
		SKILL_DATA.Kind.TAIL_WHIP:
			return "DEBUG_SERAPHINA_TAIL_WHIP"
		SKILL_DATA.Kind.VENOM_SPIT:
			return "DEBUG_SERAPHINA_VENOM"
		SKILL_DATA.Kind.SPRING_LEAP:
			return "DEBUG_SERAPHINA_LEAP"
		SKILL_DATA.Kind.CLINGING_RING:
			return "DEBUG_SERAPHINA_RING"
		SKILL_DATA.Kind.SHED_DECOY:
			return "DEBUG_SERAPHINA_SHED"
		SKILL_DATA.Kind.VENOMOUS_GAZE:
			return "DEBUG_SERAPHINA_GAZE"
		SKILL_DATA.Kind.SERPENT_LUNGE:
			return "DEBUG_SERAPHINA_LUNGE"
		SKILL_DATA.Kind.MIST_AMBUSH:
			return "DEBUG_SERAPHINA_MIST_AMBUSH"
		SKILL_DATA.Kind.COIL_STOMP:
			return "DEBUG_SERAPHINA_COIL_STOMP"
		SKILL_DATA.Kind.CURSED_VINES:
			return "DEBUG_SERAPHINA_VINES"
	return ""
