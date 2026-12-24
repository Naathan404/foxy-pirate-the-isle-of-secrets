class_name MistyFogLantern
extends MistyGimmickProp

@export_range(0.5, 20.0, 0.25, "suffix:m") var light_radius_meters: float = 5.0
@export var starts_lit := false

var _lit: bool = false

@onready var _light: OmniLight3D = $LanternLight
@onready var _ember: Sprite3D = $Ember


func _ready() -> void:
	super()
	if starts_lit:
		_set_lit.call_deferred(true)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or not is_finite(damage.amount_hp) or damage.amount_hp <= 0.0:
		return 0.0
	if damage.source_team != CombatTeams.PLAYER and (
		damage.source_team != CombatTeams.ENEMY or not _lit
	):
		return 0.0
	_set_lit(not _lit)
	if _lit:
		_cue.count_use()
	return _confirm_gimmick_hit(damage)


func _set_lit(lit: bool) -> void:
	_lit = lit
	_set_art_active(lit)
	_ember.visible = not lit
	if lit:
		_cue.finish()
	else:
		_cue.reset()
	_light.omni_range = light_radius_meters
	_light.visible = lit
	for node: Node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if zone == null:
			continue
		if lit:
			zone.set_fixed_reveal(self, light_radius_meters)
		else:
			zone.clear_fixed_reveal(self)
