class_name TortugaForgePopup
extends Control
## Modal shown after a Forge roll has been paid: two different results side by side, each with
## its description and a now -> new comparison grouped into better, worse and unchanged stats.
## The panel decides what happens with the choice; this popup only reports which card was picked.

signal option_chosen(index: int)

const TEXT := preload("res://ui/localization/game_text.gd")
const ROW_SCENE: PackedScene = preload("res://gameplay/forge/tortuga_stat_row.tscn")
const OPTION_COUNT := 2
const OPTION_NAMES := ["Option I", "Option II"]
const BASE_MULTIPLIER := 1.0
const PERCENT_SCALE := 100.0
const PERCENT_FORMAT := "%.0f%%"
## Multipliers are shown as percentages of the unforged value.
const MULTIPLIER_FORMAT := "multiplier"
const CHANGE_FORMAT := "%+.0f%%"
const BETTER_HEADING := "▲ BETTER (%d)"
const WORSE_HEADING := "▼ WORSE (%d)"
const SAME_HEADING := "NO CHANGE"
const SECTION_FONT_SIZE := 15
## Icon of the Inventory weapon page each comparison line borrows; related stats share one.
const STAT_ICONS := {
	"Hit damage": InventoryWeaponsTab.Stat.DAMAGE,
	"Skill damage": InventoryWeaponsTab.Stat.DAMAGE,
	"Attack speed": InventoryWeaponsTab.Stat.ATTACK_SPEED,
	"Wind-up time": InventoryWeaponsTab.Stat.ATTACK_SPEED,
	"Recovery time": InventoryWeaponsTab.Stat.ATTACK_SPEED,
	"Shot speed": InventoryWeaponsTab.Stat.ATTACK_SPEED,
	"Crit chance": InventoryWeaponsTab.Stat.CRIT_RATE,
	"Crit damage": InventoryWeaponsTab.Stat.CRIT_DAMAGE,
	"Chaos gain": InventoryWeaponsTab.Stat.CHAOS_GAIN,
	"Stamina cost": InventoryWeaponsTab.Stat.CHAOS_GAIN,
	"Range": InventoryWeaponsTab.Stat.RANGE,
	"Hit area": InventoryWeaponsTab.Stat.RANGE,
	"Melee area": InventoryWeaponsTab.Stat.RANGE,
	"Knockback": InventoryWeaponsTab.Stat.KNOCKBACK,
	"Shot knockback": InventoryWeaponsTab.Stat.KNOCKBACK,
	"Stagger": InventoryWeaponsTab.Stat.STAGGER,
	"Stamina power": InventoryWeaponsTab.Stat.STAGGER,
}
const CARD_STAGGER_SECONDS := 0.08

@export var notice_color: Color = Color(0.95, 0.56, 0.5)
@export var subtitle_color: Color = Color(0.77, 0.61, 0.53)
@export var better_color: Color = Color(0.66, 0.85, 0.58)
@export var worse_color: Color = Color(0.95, 0.56, 0.5)

var _choosing: bool = false

@onready var _subtitle: Label = %Subtitle
@onready var _cards: Array[Control] = [%CardA, %CardB]


func _ready() -> void:
	var audio := get_node("/root/AudioManager")
	for index in range(_cards.size()):
		var button := _choose_button(_cards[index])
		button.pressed.connect(_on_choose.bind(index))
		audio.bind_menu_focus(button)
		InventoryHoverFeedback.attach(button)
	hide()


## `payment` describes what was already paid, so the player knows closing is not free.
func show_choices(weapon: WeaponInstance, choices: Array[WeaponForge], payment: String) -> void:
	if weapon == null or weapon.definition == null or choices.size() != OPTION_COUNT:
		return
	_subtitle.text = (
		(TEXT.text("GAME_TEXT_0585") % [payment, TEXT.text(weapon.forge.display_name)])
		if weapon.forge != null
		else TEXT.text("GAME_TEXT_0584") % payment
	)
	_subtitle.add_theme_color_override("font_color", subtitle_color)
	for index in range(OPTION_COUNT):
		_fill_card(_cards[index], index, weapon, choices[index])
		_choose_button(_cards[index]).disabled = false
	_choosing = true
	show()
	for index in range(_cards.size()):
		InventoryMenuFx.pop(
			_cards[index], InventoryMenuFx.STAGGER_FROM_SCALE, index * CARD_STAGGER_SECONDS
		)
		InventoryMenuFx.burst(_cards[index].get_node("Icon") as Control)
	_choose_button(_cards[0]).grab_focus.call_deferred()


## Explains why the popup cannot be dismissed yet (Esc, Back or a failed apply).
func show_notice(text: String) -> void:
	_subtitle.text = text
	_subtitle.add_theme_color_override("font_color", notice_color)
	InventoryMenuFx.shake(_subtitle)


func close() -> void:
	_choosing = false
	hide()


func _fill_card(card: Control, index: int, weapon: WeaponInstance, forge: WeaponForge) -> void:
	(card.get_node("Icon") as TextureRect).texture = weapon.definition.icon
	var title := card.get_node("Name") as Label
	title.text = TEXT.text(forge.display_name)
	title.tooltip_text = TEXT.text(forge.display_name)
	var current := TEXT.text(weapon.forge.display_name) if weapon.forge != null else ""
	(card.get_node("Kind") as Label).text = (
		(TEXT.text("GAME_TEXT_0027") % [TEXT.text(OPTION_NAMES[index]), current])
		if not current.is_empty()
		else (TEXT.text("GAME_TEXT_0026") % TEXT.text(OPTION_NAMES[index]))
	)
	var body := card.get_node("StatsScroll/Margin/Body") as Control
	var description := TEXT.text(forge.description).strip_edges()
	(body.get_node("Description") as Label).text = (
		description if not description.is_empty() else TEXT.text("GAME_TEXT_0536")
	)
	var rows := body.get_node("Rows") as VBoxContainer
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var better: Array[Dictionary] = []
	var worse: Array[Dictionary] = []
	var same: Array[Dictionary] = []
	for value: Dictionary in _comparison_rows(weapon, forge):
		if value.trend > 0:
			better.append(value)
		elif value.trend < 0:
			worse.append(value)
		else:
			same.append(value)
	_add_section(rows, TEXT.text(BETTER_HEADING) % better.size(), better_color, better)
	_add_section(rows, TEXT.text(WORSE_HEADING) % worse.size(), worse_color, worse)
	_add_section(rows, TEXT.text(SAME_HEADING), subtitle_color, same)
	(card.get_node("StatsScroll") as ScrollContainer).scroll_vertical = 0
	(card.get_node("Summary") as Label).text = (
		TEXT.text("GAME_TEXT_0022") % [better.size(), worse.size()]
		if better.size() + worse.size() > 0
		else TEXT.text("GAME_TEXT_0546")
	)


## One titled block of rows; empty blocks are left out entirely.
func _add_section(
	rows: VBoxContainer, heading: String, color: Color, values: Array[Dictionary]
) -> void:
	if values.is_empty():
		return
	var title := Label.new()
	title.theme_type_variation = &"BodyLabel"
	title.add_theme_font_size_override("font_size", SECTION_FONT_SIZE)
	title.add_theme_color_override("font_color", color)
	title.text = heading
	rows.add_child(title)
	for value: Dictionary in values:
		var row := ROW_SCENE.instantiate() as TortugaStatRow
		rows.add_child(row)
		row.set_comparison(
			TEXT.text(value.title), value.before, value.after, value.change, value.trend
		)
		row.set_icon(STAT_ICONS.get(TEXT.text(value.title), InventoryWeaponsTab.Stat.DAMAGE))


func _choose_button(card: Control) -> Button:
	return card.get_node("Choose") as Button


func _on_choose(index: int) -> void:
	if not _choosing:
		return
	# One choice per roll: lock both cards until the panel answers.
	_choosing = false
	for card: Control in _cards:
		_choose_button(card).disabled = true
	option_chosen.emit(index)


## Re-enables the cards when the panel could not apply the choice.
func allow_retry() -> void:
	_choosing = true
	for card: Control in _cards:
		_choose_button(card).disabled = false


func _comparison_rows(weapon: WeaponInstance, chosen: WeaponForge) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var data := weapon.definition
	var attack := data.normal_attack
	var old := weapon.forge
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0428"),
		_normal_damage(attack, old),
		_normal_damage(attack, chosen),
		"%.1f"
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0139"),
		data.get_normal_attacks_per_second(old),
		data.get_normal_attacks_per_second(chosen),
		"%.2f/s"
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0269"),
		clampf(data.critical_rate + _bonus(old, "critical_rate_bonus"), 0.0, 1.0) * PERCENT_SCALE,
		clampf(data.critical_rate + chosen.critical_rate_bonus, 0.0, 1.0) * PERCENT_SCALE,
		PERCENT_FORMAT
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0270"),
		maxf(
			1.0,
			(
				data.critical_damage_multiplier * _value(old, "critical_damage_multiplier")
				+ _bonus(old, "critical_damage_bonus")
			)
		),
		maxf(
			1.0,
			(
				data.critical_damage_multiplier * chosen.critical_damage_multiplier
				+ chosen.critical_damage_bonus
			)
		),
		MULTIPLIER_FORMAT
	)
	var old_range := attack.range_units * _value(old, "range_multiplier")
	var new_range := attack.range_units * chosen.range_multiplier
	if attack.delivery_type == AttackData.DeliveryType.PROJECTILE:
		old_range *= _value(old, "projectile_range_multiplier")
		new_range *= chosen.projectile_range_multiplier
	_add_metric(result, TEXT.text("GAME_TEXT_0639"), old_range, new_range, "%.2f")
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0766"),
		data.stagger_damage * attack.stagger_multiplier * _value(old, "stagger_multiplier"),
		data.stagger_damage * attack.stagger_multiplier * chosen.stagger_multiplier,
		"%.1f"
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0205"),
		data.chaos_per_hit * _value(old, "chaos_gain_multiplier"),
		data.chaos_per_hit * chosen.chaos_gain_multiplier,
		"%.1f"
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0455"),
		(
			_value(old, "knockback_multiplier")
			* (
				_value(old, "projectile_knockback_multiplier")
				if attack.delivery_type == AttackData.DeliveryType.PROJECTILE
				else 1.0
			)
		),
		(
			chosen.knockback_multiplier
			* (
				chosen.projectile_knockback_multiplier
				if attack.delivery_type == AttackData.DeliveryType.PROJECTILE
				else 1.0
			)
		),
		MULTIPLIER_FORMAT
	)
	if data.secondary_attack != null:
		_add_metric(
			result,
			TEXT.text("GAME_TEXT_0744"),
			_value(old, "skill_damage_multiplier"),
			chosen.skill_damage_multiplier,
			MULTIPLIER_FORMAT
		)
	elif chosen.skill_damage_multiplier != BASE_MULTIPLIER:
		_add_na(result, TEXT.text("GAME_TEXT_0744"))
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0926"),
		_value(old, "windup_multiplier"),
		chosen.windup_multiplier,
		MULTIPLIER_FORMAT,
		true
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0647"),
		_value(old, "recovery_multiplier"),
		chosen.recovery_multiplier,
		MULTIPLIER_FORMAT,
		true
	)
	_add_metric(
		result,
		TEXT.text("GAME_TEXT_0427"),
		_value(old, "hitbox_multiplier"),
		chosen.hitbox_multiplier,
		MULTIPLIER_FORMAT
	)
	if attack.delivery_type == AttackData.DeliveryType.MELEE:
		_add_metric(
			result,
			TEXT.text("GAME_TEXT_0496"),
			_value(old, "melee_hitbox_multiplier"),
			chosen.melee_hitbox_multiplier,
			MULTIPLIER_FORMAT
		)
	elif chosen.melee_hitbox_multiplier != BASE_MULTIPLIER:
		_add_na(result, TEXT.text("GAME_TEXT_0496"))
	if attack.delivery_type == AttackData.DeliveryType.PROJECTILE:
		_add_metric(
			result,
			TEXT.text("GAME_TEXT_0721"),
			_value(old, "projectile_speed_multiplier"),
			chosen.projectile_speed_multiplier,
			MULTIPLIER_FORMAT
		)
		_add_metric(
			result,
			TEXT.text("GAME_TEXT_0720"),
			_value(old, "projectile_knockback_multiplier"),
			chosen.projectile_knockback_multiplier,
			MULTIPLIER_FORMAT
		)
	elif chosen.projectile_speed_multiplier != BASE_MULTIPLIER:
		_add_na(result, TEXT.text("GAME_TEXT_0721"))
	if attack.stamina_cost > 0.0:
		_add_metric(
			result,
			TEXT.text("GAME_TEXT_0770"),
			attack.stamina_cost * _value(old, "stamina_cost_multiplier"),
			attack.stamina_cost * chosen.stamina_cost_multiplier,
			"%.1f",
			true
		)
		_add_metric(
			result,
			TEXT.text("GAME_TEXT_0771"),
			_value(old, "stamina_damage_multiplier"),
			chosen.stamina_damage_multiplier,
			MULTIPLIER_FORMAT
		)
	elif chosen.stamina_damage_multiplier != BASE_MULTIPLIER:
		_add_na(result, TEXT.text("GAME_TEXT_0771"))
	return result


func _normal_damage(attack: AttackData, forge: WeaponForge) -> float:
	if forge == null:
		return attack.damage_hp
	var multiplier := forge.damage_multiplier
	if attack.stamina_cost > 0.0 and forge.stamina_cost_multiplier > 0.0:
		multiplier *= forge.stamina_damage_multiplier
	return maxf(0.0, attack.damage_hp * multiplier + forge.flat_damage)


## Lower values are better for wind-up, recovery and Stamina cost. Percentages report how many
## points they move; plain numbers report their relative change.
func _add_metric(
	rows: Array[Dictionary],
	title: String,
	before: float,
	after: float,
	format: String,
	lower_is_better := false
) -> void:
	var is_percent := format == PERCENT_FORMAT
	if format == MULTIPLIER_FORMAT:
		format = PERCENT_FORMAT
		before *= PERCENT_SCALE
		after *= PERCENT_SCALE
		is_percent = true
	var before_text := format % before
	var after_text := format % after
	var trend := 0
	var change := ""
	# A difference too small to show is not worth calling better or worse.
	if before_text != after_text:
		trend = 1 if (after < before if lower_is_better else after > before) else -1
		if is_percent:
			change = CHANGE_FORMAT % (after - before)
		elif not is_zero_approx(before):
			change = CHANGE_FORMAT % ((after - before) / before * PERCENT_SCALE)
	(
		rows
		. append(
			{
				"title": title,
				"before": before_text,
				"after": after_text,
				"change": change,
				"trend": trend,
			}
		)
	)


func _add_na(rows: Array[Dictionary], title: String) -> void:
	rows.append({"title": title, "before": "-", "after": "-", "change": "", "trend": 0})


func _value(forge: WeaponForge, property: String) -> float:
	return float(forge.get(property)) if forge != null else BASE_MULTIPLIER


func _bonus(forge: WeaponForge, property: String) -> float:
	return float(forge.get(property)) if forge != null else 0.0
