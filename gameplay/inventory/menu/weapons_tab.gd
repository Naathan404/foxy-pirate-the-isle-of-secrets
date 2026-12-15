class_name InventoryWeaponsTab
extends Control
## Weapon page. Left: the selected weapon's picture, name and description. Middle: owned weapon
## instances and the weapon skill. Right: live stats, compared with the equipped weapon, and the
## Forge. Ownership, forging and equip validation remain in WeaponController.

enum Stat { DAMAGE, ATTACK_SPEED, CRIT_RATE, CRIT_DAMAGE, CHAOS_GAIN, RANGE, KNOCKBACK, STAGGER }

const TEXT := preload("res://ui/localization/game_text.gd")
const UI_ICONS := preload("res://ui/shared/ui_icons.gd")
const SLOT_SCENE: PackedScene = preload("res://gameplay/inventory/menu/catalog_slot.tscn")
const BLUEPRINT_MATERIALS := preload("res://gameplay/inventory/menu/blueprint_materials.gd")
const EQUIP_SOUND: AudioStream = preload("res://assets/audio/ui/weapon_equip.wav")
const EQUIP_VOLUME_DB := -12.0
const GRID_COLUMNS := 4
## Two rows hold the whole collection today and leave the skill panel room for its text.
const MIN_VISIBLE_ROWS := 2
const PERCENT_SCALE := 100.0
const BASE_MULTIPLIER := 1.0
const NO_VALUE := "--"
## Differences smaller than the two shown decimals do not count as a change.
const STAT_EQUAL_EPSILON := 0.005
const GAIN_MARK := "▲"
const LOSS_MARK := "▼"
## Icon rows and the ruled line inside WeaponStat.png (source pixels).
const STAT_ICON_REGIONS := {
	Stat.DAMAGE: Rect2(0, 0, 72, 48),
	Stat.ATTACK_SPEED: Rect2(0, 54, 72, 38),
	Stat.CRIT_RATE: Rect2(0, 94, 72, 44),
	Stat.CRIT_DAMAGE: Rect2(0, 140, 72, 48),
	Stat.CHAOS_GAIN: Rect2(0, 188, 72, 40),
	Stat.RANGE: Rect2(0, 228, 72, 45),
	Stat.KNOCKBACK: Rect2(0, 273, 72, 45),
	Stat.STAGGER: Rect2(0, 322, 72, 52),
}
const STAT_LINE_REGION := Rect2(90, 41, 481, 9)
const STAT_NAMES := {
	Stat.DAMAGE: "Damage",
	Stat.ATTACK_SPEED: "Attack Speed",
	Stat.CRIT_RATE: "Crit Rate",
	Stat.CRIT_DAMAGE: "Crit Damage",
	Stat.CHAOS_GAIN: "Chaos Gain",
	Stat.RANGE: "Range",
	Stat.KNOCKBACK: "Knockback",
	Stat.STAGGER: "Stagger",
}
const STAT_TOOLTIPS := {
	Stat.DAMAGE: "Normal attack damage with forge applied. Combo steps and charms apply on hit.",
	Stat.ATTACK_SPEED:
	(
		"Normal attacks per second. Higher is faster.\n"
		+ "Averaged over the full combo, including its finisher.\n"
		+ "Includes forge bonuses; excludes hitstop and pauses between attacks."
	),
	Stat.CRIT_RATE: "Chance for a critical hit, forge included.",
	Stat.CRIT_DAMAGE: "Critical hit multiplier, forge included.",
	Stat.CHAOS_GAIN: "Chaos points gained per confirmed enemy hit.",
	Stat.RANGE: "Normal attack reach in world units, forge included.",
	Stat.KNOCKBACK: "Forge knockback multiplier.",
	Stat.STAGGER: "Base stagger with forge applied; combo steps can scale it.",
}
const FORGE_FIELDS := {
	"damage_multiplier": "Damage",
	"flat_damage": "Flat Damage",
	"attack_speed_multiplier": "Attack Speed",
	"critical_rate_bonus": "Crit Rate",
	"critical_damage_multiplier": "Crit Damage",
	"critical_damage_bonus": "Crit Damage",
	"stagger_multiplier": "Stagger",
	"chaos_gain_multiplier": "Chaos Gain",
	"skill_damage_multiplier": "Skill Damage",
	"knockback_multiplier": "Knockback",
	"projectile_knockback_multiplier": "Projectile Knockback",
	"windup_multiplier": "Startup",
	"recovery_multiplier": "Recovery",
	"range_multiplier": "Attack Range",
	"melee_hitbox_multiplier": "Melee Hitbox",
	"projectile_range_multiplier": "Projectile Range",
	"projectile_speed_multiplier": "Projectile Speed",
	"stamina_cost_multiplier": "SP Cost",
	"stamina_damage_multiplier": "SP Attack Damage",
	"hitbox_multiplier": "Hitbox",
}
const CATEGORY_NAMES := {
	WeaponData.WeaponCategory.MELEE: "WEAPON_CATEGORY_MELEE",
	WeaponData.WeaponCategory.RANGED: "WEAPON_CATEGORY_RANGED",
	WeaponData.WeaponCategory.STAFF: "WEAPON_CATEGORY_STAFF",
}
const ADDITIVE_FORGE_FIELDS := ["flat_damage", "critical_rate_bonus", "critical_damage_bonus"]
## Lower is better for these multipliers.
const COST_FORGE_FIELDS := ["windup_multiplier", "recovery_multiplier", "stamina_cost_multiplier"]

@export_range(0, 40, 1) var stat_icon_gap: int = 8
@export var skill_action: StringName = &"secondary_attack"
## Gains and losses, used by Forge lines and by the comparison with the equipped weapon.
@export var positive_forge_color: Color = Color(0.66, 0.85, 0.58)
@export var negative_forge_color: Color = Color(0.95, 0.56, 0.5)
@export_range(12, 30, 1) var stat_font_size: int = 22
@export_range(10, 24, 1) var stat_name_font_size: int = 16
@export_range(10, 24, 1) var stat_delta_font_size: int = 16
@export_range(16, 40, 1) var stat_icon_size: int = 28
@export_range(12, 30, 1) var forge_font_size: int = 18
@export_range(1.0, 1.3, 0.01) var equip_feedback_scale: float = 1.1
@export_range(0.05, 0.5, 0.01, "suffix:s") var equip_feedback_seconds: float = 0.2

var weapons: WeaponController

var _selection: WeaponInstance
var _owned: Array[WeaponInstance] = []
var _slots: Array[InventoryCatalogSlot] = []
var _stat_values: Dictionary[Stat, Label] = {}
var _stat_deltas: Dictionary[Stat, Label] = {}
var _stat_cells: Dictionary[Stat, Control] = {}
var _dirty: bool = true
var _feedback_tween: Tween
var _show_blueprints := false
var _blueprint_materials: VBoxContainer

@onready var _audio := get_node("/root/AudioManager")
@onready var _grid: GridContainer = %Grid
@onready var _counter_label: Label = %CounterLabel
@onready var _showcase: Control = %Showcase
@onready var _showcase_icon: TextureRect = %ShowcaseIcon
@onready var _weapon_name: Label = %WeaponName
@onready var _weapon_kind: Label = %WeaponKind
@onready var _description_scroll: ScrollContainer = %DescriptionScroll
@onready var _description: Label = %Description
@onready var _details_scroll: ScrollContainer = %DetailsScroll
@onready var _stats_grid: GridContainer = %StatsGrid
@onready var _forge_heading: Label = %ForgeHeading
@onready var _forge_rows: HFlowContainer = %ForgeRows
@onready var _skill_icon: TextureRect = %SkillIcon
@onready var _skill_name: Label = %SkillName
@onready var _skill_meta: Label = %SkillMeta
@onready var _skill_scroll: ScrollContainer = %SkillScroll
@onready var _skill_description: Label = %SkillDescription
@onready var _action_hint: Label = %ActionHint
@onready var _equip_button: Button = %EquipButton
@onready var _weapons_filter: InventoryFilterChip = %FilterWeapons
@onready var _blueprints_filter: InventoryFilterChip = %FilterBlueprints


func _ready() -> void:
	_build_stat_cells()
	_blueprint_materials = BLUEPRINT_MATERIALS.new()
	_blueprint_materials.add_theme_constant_override("separation", 8)
	_forge_rows.get_parent().add_child(_blueprint_materials)
	_weapons_filter.pressed.connect(_set_blueprint_mode.bind(false))
	_blueprints_filter.pressed.connect(_set_blueprint_mode.bind(true))
	_equip_button.pressed.connect(_on_equip_pressed)
	visibility_changed.connect(_on_visibility_changed)
	InventoryHoverFeedback.attach(_equip_button)


func setup(controller: WeaponController) -> void:
	if is_instance_valid(weapons):
		return
	weapons = controller
	if is_instance_valid(weapons):
		weapons.weapon_changed.connect(_on_weapon_changed)
		weapons.collection_changed.connect(_request_refresh)
	var manager := get_node("/root/GameManager")
	if is_instance_valid(manager.inventory):
		manager.inventory.changed.connect(_request_refresh)
	manager.story_flag_set.connect(_request_refresh.unbind(1))
	_request_refresh()


func refresh() -> void:
	_dirty = false
	_owned = weapons.get_owned_weapons() if is_instance_valid(weapons) else []
	if _show_blueprints:
		var selected_id := _selection.definition.weapon_id if _selection != null else &""
		_owned.clear()
		for recipe: TortugaRecipe in BLUEPRINT_MATERIALS.get_catalog().recipes:
			if (
				not is_instance_valid(weapons)
				or not weapons.is_blueprint_unlocked(recipe.weapon.weapon_id)
			):
				continue
			var preview := WeaponInstance.new()
			preview.definition = recipe.weapon
			_owned.append(preview)
			if recipe.weapon.weapon_id == selected_id:
				_selection = preview
	if not _show_blueprints:
		_prioritize_favorites()
	if not _owned.has(_selection):
		_selection = null
		if is_instance_valid(weapons) and _owned.has(weapons.equipped):
			_selection = weapons.equipped
		elif not _owned.is_empty():
			_selection = _owned[0]
	_refresh_grid()
	_refresh_details()


func _prioritize_favorites() -> void:
	var bag := get_node("/root/GameManager").inventory as Inventory
	if not is_instance_valid(bag):
		return
	var ordered: Array[WeaponInstance] = []
	for favorite: bool in [true, false]:
		for weapon: WeaponInstance in _owned:
			if bag.is_favorite("weapon:" + String(weapon.definition.weapon_id)) == favorite:
				ordered.append(weapon)
	_owned = ordered


func _set_blueprint_mode(enabled: bool) -> void:
	if _show_blueprints == enabled:
		return
	_show_blueprints = enabled
	_selection = null
	refresh()
	InventoryMenuFx.stagger_in(_slots)


## Entrance animation played by the menu when this page appears.
func play_intro() -> void:
	InventoryMenuFx.stagger_in(_slots)
	InventoryMenuFx.pop(_showcase_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func focus_default() -> void:
	if _owned.is_empty():
		var chip := _blueprints_filter if _show_blueprints else _weapons_filter
		chip.grab_focus.call_deferred()
		return
	var index := _owned.find(_selection)
	_slots[maxi(index, 0)].grab_focus.call_deferred()


func is_showing_blueprints() -> bool:
	return _show_blueprints


func get_selected_weapon() -> WeaponData:
	return _selection.definition if _selection != null else null


## The grid cell of an owned weapon, or null when it is not listed.
func get_weapon_slot(definition: WeaponData) -> Control:
	for index in range(mini(_owned.size(), _slots.size())):
		if _owned[index].definition == definition:
			return _slots[index]
	return null


func get_weapons_filter() -> Control:
	return _weapons_filter


func get_equip_button() -> Control:
	return _equip_button


func _request_refresh() -> void:
	if is_visible_in_tree():
		refresh()
	else:
		_dirty = true


func _on_visibility_changed() -> void:
	if is_visible_in_tree() and _dirty:
		refresh()


func _on_weapon_changed(_weapon: WeaponInstance) -> void:
	_request_refresh()


func _refresh_grid() -> void:
	var rows: int = maxi(MIN_VISIBLE_ROWS, ceili(float(_owned.size()) / GRID_COLUMNS))
	var cell_count: int = rows * GRID_COLUMNS
	while _slots.size() < cell_count:
		var slot := SLOT_SCENE.instantiate() as InventoryCatalogSlot
		_grid.add_child(slot)
		slot.pressed.connect(_audio.play_bag_selection)
		slot.pressed.connect(_select_index.bind(_slots.size()))
		_slots.append(slot)
	for index in range(_slots.size()):
		var slot := _slots[index]
		slot.visible = index < cell_count
		if index >= _owned.size():
			slot.present_placeholder()
			continue
		var weapon := _owned[index]
		var equipped := not _show_blueprints and _is_equipped(weapon)
		var crafted := _show_blueprints and weapons.is_weapon_owned(weapon.definition.weapon_id)
		var badge: Texture2D = UI_ICONS.EQUIPPED_BADGE if equipped else null
		if crafted:
			badge = UI_ICONS.CRAFTED_BADGE
		slot.present(_icon(weapon), true, false, badge)
		slot.set_selected(weapon == _selection)
		slot.tooltip_text = (_name(weapon) + (TEXT.text("GAME_TEXT_0009") if equipped else ""))
		if crafted:
			slot.tooltip_text += "\n" + TEXT.text("GAME_TEXT_0256")
		InventoryFavoriteBadge.present(
			slot,
			get_node("/root/GameManager").inventory,
			"weapon:" + String(weapon.definition.weapon_id) if not _show_blueprints else ""
		)

	var collection_size: int = 0
	if is_instance_valid(weapons):
		for entry: WeaponCollectionEntry in weapons.collection:
			if entry != null and entry.definition != null:
				collection_size += 1
	_counter_label.text = "%d/%d" % [_owned.size(), maxi(collection_size, _owned.size())]
	if _show_blueprints:
		_counter_label.text = (
			"%d/%d" % [_owned.size(), BLUEPRINT_MATERIALS.get_catalog().recipes.size()]
		)
	_counter_label.get_parent().tooltip_text = (
		TEXT.text("INVENTORY_BLUEPRINT_COUNT")
		if _show_blueprints
		else TEXT.text("Weapons owned / weapons in the collection")
	)


func _select_index(index: int) -> void:
	if index < _owned.size():
		var changed := _owned[index] != _selection
		_selection = _owned[index]
		refresh()
		if changed:
			InventoryMenuFx.pop(_showcase_icon, InventoryMenuFx.ICON_POP_FROM_SCALE)


func _refresh_details() -> void:
	_weapons_filter.set_active(not _show_blueprints)
	_blueprints_filter.set_active(_show_blueprints)
	_blueprint_materials.visible = _show_blueprints
	_stats_grid.visible = not _show_blueprints
	_forge_heading.visible = not _show_blueprints
	_forge_rows.visible = not _show_blueprints
	_equip_button.visible = not _show_blueprints
	_action_hint.text = ""
	_details_scroll.scroll_vertical = 0
	_description_scroll.scroll_vertical = 0
	_skill_scroll.scroll_vertical = 0
	_clear_forge_rows()
	if _selection == null or _selection.definition == null:
		_show_empty_details()
		if _show_blueprints:
			_weapon_name.text = TEXT.text("INVENTORY_SHOW_BLUEPRINTS")
			_description.text = TEXT.text("INVENTORY_BLUEPRINT_EMPTY")
			_blueprint_materials.show_weapon(null, null, null)
		return

	var data := _selection.definition
	var equipped := _is_equipped(_selection)
	_showcase_icon.texture = _icon(_selection)
	_weapon_name.text = _name(_selection)
	_weapon_name.tooltip_text = _weapon_name.text
	_weapon_kind.text = (
		TEXT.text(CATEGORY_NAMES[data.category]) + (TEXT.text("  ·  equipped") if equipped else "")
	)
	_description.text = (
		TEXT.text(data.description).strip_edges()
		if not TEXT.text(data.description).strip_edges().is_empty()
		else TEXT.text("GAME_TEXT_0535")
	)
	_show_stats(_selection, weapons.equipped if not equipped else null)
	_show_forge(_selection.forge)
	_show_skill(data.secondary_attack)
	if _show_blueprints:
		_weapon_kind.text = TEXT.text("INVENTORY_SHOW_BLUEPRINTS")
		var manager := get_node("/root/GameManager")
		_blueprint_materials.show_weapon(
			data, manager.inventory, manager, weapons.is_weapon_owned(data.weapon_id)
		)
		return

	_equip_button.text = (TEXT.text("GAME_TEXT_0343") if equipped else TEXT.text("GAME_TEXT_0337"))
	_equip_button.disabled = equipped or not _can_switch_weapons()
	if equipped:
		_action_hint.text = TEXT.text("GAME_TEXT_0829")
	elif not _can_switch_weapons():
		_action_hint.text = _switch_block_reason()


func _show_empty_details() -> void:
	_showcase_icon.texture = null
	_weapon_name.text = TEXT.text("GAME_TEXT_0548")
	_weapon_name.tooltip_text = ""
	_weapon_kind.text = ""
	_description.text = TEXT.text("GAME_TEXT_0924")
	_show_stats(null, null)
	_forge_heading.text = TEXT.text("GAME_TEXT_0380")
	_show_skill(null)
	_equip_button.text = TEXT.text("GAME_TEXT_0337")
	_equip_button.disabled = true


## Shows `weapon`'s stats. With `compare_to`, each stat also shows its gain or loss against it.
func _show_stats(weapon: WeaponInstance, compare_to: WeaponInstance) -> void:
	var values := _stat_numbers(weapon)
	var reference := _stat_numbers(compare_to)
	for stat: Stat in _stat_values:
		var delta_label := _stat_deltas[stat]
		delta_label.hide()
		_stat_cells[stat].tooltip_text = TEXT.text(STAT_TOOLTIPS[stat])
		if not values.has(stat):
			_stat_values[stat].text = NO_VALUE
			continue
		_stat_values[stat].text = _format_stat(stat, values[stat])
		if not reference.has(stat):
			continue
		var difference: float = values[stat] - reference[stat]
		if absf(difference) < STAT_EQUAL_EPSILON:
			continue
		# Every listed stat is better when higher, so the sign alone tells gain from loss.
		var gain := difference > 0.0
		delta_label.text = (
			(GAIN_MARK if gain else LOSS_MARK) + InventoryMenuFormat.number(absf(difference))
		)
		delta_label.add_theme_color_override(
			"font_color", positive_forge_color if gain else negative_forge_color
		)
		delta_label.show()
		_stat_cells[stat].tooltip_text += (
			TEXT.text("GAME_TEXT_0000")
			% [
				GAIN_MARK if gain else LOSS_MARK,
				InventoryMenuFormat.number(absf(difference)),
				_name(compare_to),
			]
		)


## Stat values as shown (crit rate in percent), forge included. Empty without a normal attack.
func _stat_numbers(weapon: WeaponInstance) -> Dictionary[Stat, float]:
	var result: Dictionary[Stat, float] = {}
	if weapon == null or weapon.definition == null or weapon.definition.normal_attack == null:
		return result
	var data := weapon.definition
	var attack := data.normal_attack
	var forge := weapon.forge
	var damage := attack.damage_hp
	var crit_rate := data.critical_rate
	var crit_damage := data.critical_damage_multiplier
	var knockback := BASE_MULTIPLIER
	var stagger := data.stagger_damage * attack.stagger_multiplier
	var reach := attack.range_units
	if forge != null:
		var multiplier := forge.damage_multiplier
		if attack.stamina_cost > 0.0 and forge.stamina_cost_multiplier > 0.0:
			multiplier *= forge.stamina_damage_multiplier
		damage = maxf(0.0, damage * multiplier + forge.flat_damage)
		crit_rate += forge.critical_rate_bonus
		crit_damage = maxf(
			1.0, crit_damage * forge.critical_damage_multiplier + forge.critical_damage_bonus
		)
		knockback = forge.knockback_multiplier
		stagger *= forge.stagger_multiplier
		reach *= forge.range_multiplier
		if attack.delivery_type == AttackData.DeliveryType.PROJECTILE:
			reach *= forge.projectile_range_multiplier
			knockback *= forge.projectile_knockback_multiplier
	# Spread shots list the damage of every pellet connecting at point-blank range.
	damage *= attack.pellet_count
	result[Stat.DAMAGE] = damage
	result[Stat.ATTACK_SPEED] = data.get_normal_attacks_per_second(forge)
	result[Stat.CRIT_RATE] = clampf(crit_rate, 0.0, 1.0) * PERCENT_SCALE
	result[Stat.CRIT_DAMAGE] = crit_damage
	result[Stat.CHAOS_GAIN] = weapon.get_chaos_gain()
	result[Stat.RANGE] = reach
	result[Stat.KNOCKBACK] = knockback
	result[Stat.STAGGER] = stagger
	return result


func _format_stat(stat: Stat, value: float) -> String:
	var text := InventoryMenuFormat.number(value)
	match stat:
		Stat.ATTACK_SPEED:
			return text + TEXT.text("GAME_TEXT_0014")
		Stat.CRIT_RATE:
			return text + "%"
		Stat.CRIT_DAMAGE, Stat.KNOCKBACK:
			return "x" + text
		Stat.CHAOS_GAIN:
			return text + TEXT.text("GAME_TEXT_0013")
	return text


func _show_forge(forge: WeaponForge) -> void:
	if forge == null:
		_forge_heading.text = TEXT.text("GAME_TEXT_0380")
		_add_forge_row(TEXT.text("GAME_TEXT_0539"), 0.0)
		return
	_forge_heading.text = (TEXT.text("GAME_TEXT_0381") + TEXT.text(forge.display_name))
	_forge_heading.tooltip_text = TEXT.text(forge.description)
	var count: int = 0
	for field: String in FORGE_FIELDS:
		var value := float(forge.get(field))
		var additive: bool = field in ADDITIVE_FORGE_FIELDS
		var neutral := 0.0 if additive else BASE_MULTIPLIER
		if is_equal_approx(value, neutral):
			continue
		var effect := (
			InventoryMenuFormat.signed(value)
			if field == "flat_damage"
			else (InventoryMenuFormat.signed((value - neutral) * PERCENT_SCALE) + "%")
		)
		var benefit := value - neutral
		if field in COST_FORGE_FIELDS:
			benefit = -benefit
		_add_forge_row("%s %s" % [effect, TEXT.text(FORGE_FIELDS[field])], benefit)
		count += 1
	if count == 0:
		_add_forge_row(TEXT.text("GAME_TEXT_0547"), 0.0)


func _show_skill(skill: AttackData) -> void:
	if skill == null:
		_skill_icon.texture = null
		_skill_name.text = TEXT.text("GAME_TEXT_0550")
		_skill_meta.text = ""
		_skill_description.text = ""
		return
	_skill_icon.texture = skill.skill_icon
	_skill_name.text = (
		TEXT.text(skill.display_name)
		if not TEXT.text(skill.display_name).is_empty()
		else TEXT.text("GAME_TEXT_0919")
	)
	_skill_name.tooltip_text = _skill_name.text
	var parts: PackedStringArray = [
		TEXT.text("GAME_TEXT_0909") % InventoryMenuFormat.action_key(skill_action)
	]
	if skill.hold_to_charge:
		parts.append(TEXT.text("GAME_TEXT_0431") % InventoryMenuFormat.number(skill.charge_seconds))
	if skill.cooldown_seconds > 0.0:
		parts.append(
			TEXT.text("GAME_TEXT_0184") % InventoryMenuFormat.number(skill.cooldown_seconds)
		)
	if skill.stamina_cost > 0.0:
		parts.append(TEXT.text("GAME_TEXT_0033") % InventoryMenuFormat.number(skill.stamina_cost))
	if skill.ammo_cost > 0 and not skill.ammo_id.is_empty():
		parts.append(
			"%d %s" % [skill.ammo_cost, InventoryMenuFormat.humanize_id(String(skill.ammo_id))]
		)
	_skill_meta.text = "  ·  ".join(parts)
	_skill_description.text = TEXT.text(skill.description).strip_edges()


func _on_equip_pressed() -> void:
	if (
		_show_blueprints
		or _selection == null
		or not is_instance_valid(weapons)
		or _is_equipped(_selection)
	):
		return
	var equipped := weapons.equip(_selection)
	refresh()
	if equipped:
		_audio.play_ui(EQUIP_SOUND, EQUIP_VOLUME_DB)
		_action_hint.text = TEXT.text("GAME_TEXT_0037") % _name(_selection)
		_play_equip_feedback()
	else:
		_action_hint.text = (
			_switch_block_reason() if not _can_switch_weapons() else TEXT.text("GAME_TEXT_0828")
		)
		InventoryMenuFx.shake(_equip_button)


func _can_switch_weapons() -> bool:
	if not is_instance_valid(weapons) or weapons.busy:
		return false
	var actor := weapons.actor
	if is_instance_valid(actor) and actor.has_method("can_equip_weapon"):
		return bool(actor.call("can_equip_weapon"))
	return true


func _switch_block_reason() -> String:
	if not is_instance_valid(weapons):
		return TEXT.text("GAME_TEXT_0921")
	if weapons.busy:
		return TEXT.text("GAME_TEXT_0363")
	return TEXT.text("GAME_TEXT_0791")


func _play_equip_feedback() -> void:
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_showcase_icon.pivot_offset = _showcase_icon.size * InventoryMenuFx.CENTER_RATIO
	_showcase_icon.scale = Vector2.ONE * equip_feedback_scale
	_feedback_tween = create_tween()
	_feedback_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_feedback_tween.tween_property(_showcase_icon, "scale", Vector2.ONE, equip_feedback_seconds)
	InventoryMenuFx.burst(_showcase)
	var index := _owned.find(_selection)
	if index >= 0:
		InventoryMenuFx.burst(_slots[index])


## Two columns of icon, name, value and the comparison mark, so all stats fit without scrolling.
func _build_stat_cells() -> void:
	for stat: Stat in STAT_ICON_REGIONS:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", stat_icon_gap)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.tooltip_text = TEXT.text(STAT_TOOLTIPS[stat])
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var icon := TextureRect.new()
		var region := AtlasTexture.new()
		region.atlas = UI_ICONS.WEAPON_STAT_SHEET
		region.region = STAT_ICON_REGIONS[stat]
		icon.texture = region
		icon.custom_minimum_size = Vector2.ONE * stat_icon_size
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 0)
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(texts)
		var name_label := Label.new()
		name_label.text = TEXT.text(STAT_NAMES[stat])
		name_label.theme_type_variation = &"MutedLabel"
		name_label.add_theme_font_size_override("font_size", stat_name_font_size)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		texts.add_child(name_label)
		var value_row := HBoxContainer.new()
		value_row.add_theme_constant_override("separation", stat_icon_gap)
		value_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(value_row)
		var value_label := Label.new()
		value_label.text = NO_VALUE
		value_label.theme_type_variation = &"BodyLabel"
		value_label.add_theme_font_size_override("font_size", stat_font_size)
		value_row.add_child(value_label)
		var delta_label := Label.new()
		delta_label.add_theme_font_size_override("font_size", stat_delta_font_size)
		delta_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		delta_label.hide()
		value_row.add_child(delta_label)
		_stats_grid.add_child(cell)
		_stat_values[stat] = value_label
		_stat_deltas[stat] = delta_label
		_stat_cells[stat] = cell


func _add_forge_row(text: String, benefit: float) -> void:
	var label := Label.new()
	# A leading sign keeps gains and penalties distinct without relying on color.
	label.text = ("▲ " if benefit > 0.0 else "▼ " if benefit < 0.0 else "• ") + text
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_font_size_override("font_size", forge_font_size)
	if benefit > 0.0:
		label.add_theme_color_override("font_color", positive_forge_color)
	elif benefit < 0.0:
		label.add_theme_color_override("font_color", negative_forge_color)
	_forge_rows.add_child(label)


func _clear_forge_rows() -> void:
	_forge_heading.tooltip_text = ""
	for child in _forge_rows.get_children():
		_forge_rows.remove_child(child)
		child.queue_free()


func _is_equipped(weapon: WeaponInstance) -> bool:
	return weapon != null and is_instance_valid(weapons) and weapons.equipped == weapon


func _icon(weapon: WeaponInstance) -> Texture2D:
	if weapon == null or weapon.definition == null:
		return null
	return weapon.definition.blueprint_icon if _show_blueprints else weapon.definition.icon


func _name(weapon: WeaponInstance) -> String:
	if weapon == null or weapon.definition == null:
		return TEXT.text("GAME_TEXT_0875")
	return TEXT.text(weapon.definition.display_name)
