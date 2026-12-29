class_name MistyFogLantern
extends MistyGimmickProp

## The unlit ember breathes, so it stands out from the fog and from still red lights.
const EMBER_DIM_ALPHA := 0.45
const EMBER_BREATH_SECONDS := 0.9

@export_range(0.5, 20.0, 0.25, "suffix:m") var light_radius_meters: float = 5.0
@export var starts_lit := false

var _lit: bool = false
var _ember_breath: Tween

@onready var _light: OmniLight3D = $LanternLight
@onready var _ember: Sprite3D = $Ember


func _ready() -> void:
	super()
	_ember_breath = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_ember_breath.tween_property(_ember, "modulate:a", EMBER_DIM_ALPHA, EMBER_BREATH_SECONDS)
	_ember_breath.tween_property(_ember, "modulate:a", 1.0, EMBER_BREATH_SECONDS)
	if starts_lit:
		_set_lit.call_deferred(true)


func receive_damage(damage: DamageContext) -> float:
	if damage == null or not is_finite(damage.amount_hp) or damage.amount_hp <= 0.0:
		return 0.0
	var by_foxy := damage.source_team == CombatTeams.PLAYER
	if not by_foxy and (damage.source_team != CombatTeams.ENEMY or not _lit):
		return 0.0
	# Foxy only lights lanterns: a swing at an enemy must not put out her own light.
	if by_foxy and not _lit:
		_cue.count_use()
	if by_foxy != _lit:
		_set_lit(by_foxy)
	return _confirm_gimmick_hit(damage)


func _set_lit(lit: bool) -> void:
	_lit = lit
	_set_art_active(lit)
	_ember.visible = not lit
	if lit:
		_ember_breath.pause()
	else:
		_ember_breath.play()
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
