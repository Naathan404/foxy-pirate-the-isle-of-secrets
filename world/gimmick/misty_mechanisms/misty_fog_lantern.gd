class_name MistyFogLantern
extends MistyGimmickProp

@export_range(0.5, 20.0, 0.25, "suffix:m") var light_radius_meters: float = 5.0

var _lit: bool = false

@onready var _light: OmniLight3D = $LanternLight


func receive_damage(damage: DamageContext) -> float:
	if not _is_player_hit(damage):
		return 0.0
	if not _lit:
		_lit = true
		_set_art_active(true)
		$Ember.hide()
		_light.omni_range = light_radius_meters
		_light.show()
		for node: Node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
			var zone := node as DenseFogZone
			if zone != null:
				zone.set_fixed_reveal(self, light_radius_meters)
	return _confirm_gimmick_hit(damage)
