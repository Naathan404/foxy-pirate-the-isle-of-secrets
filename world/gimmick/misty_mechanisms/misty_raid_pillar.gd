extends MistyGimmickProp
## Starts a scripted raid when hit by the player.

@export var stage: RaidStage
@export var show_chest_goal := false
## Clears dense fog around the pillar so it can be found. Zero leaves the fog alone.
@export_range(0.0, 10.0, 0.25, "suffix:m") var fog_reveal_radius_meters: float = 0.0

var _activated := false

@onready var _status: Label3D = $Status


func _ready() -> void:
	super()
	if fog_reveal_radius_meters > 0.0:
		# Fog zones join their group in _ready(), which may run after this one.
		_reveal_through_fog.call_deferred()
	if stage == null:
		push_error("Misty raid pillar needs a raid stage.")
		return
	stage.wave_started.connect(_on_wave_started)
	stage.cleared.connect(_on_cleared)
	if stage.is_cleared():
		_on_cleared()
	else:
		_status.text = &"MISTY_RAID_START" if show_chest_goal else "Strike to call enemies"


func receive_damage(damage: DamageContext) -> float:
	if stage == null or _activated or not _is_player_hit(damage):
		return 0.0

	_activated = true
	_set_art_active(true)
	stage.start_manually.call_deferred()
	return _confirm_gimmick_hit(damage)


func _reveal_through_fog() -> void:
	for node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if zone != null:
			zone.set_fixed_reveal(self, fog_reveal_radius_meters)


func _on_wave_started(number: int) -> void:
	_status.text = tr("Wave %d/%d") % [number, stage.waves.size()]


func _on_cleared() -> void:
	_activated = true
	_set_art_active(true)
	_status.text = &"MISTY_RAID_CLEARED" if show_chest_goal else "Completed"
