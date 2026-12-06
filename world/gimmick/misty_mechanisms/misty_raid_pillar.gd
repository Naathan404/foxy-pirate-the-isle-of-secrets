extends MistyGimmickProp
## Starts a scripted raid when hit by the player.

@export var stage: RaidStage

var _activated := false

@onready var _status: Label3D = $Status


func _ready() -> void:
	super()
	if stage == null:
		push_error("Misty raid pillar needs a raid stage.")
		return
	stage.wave_started.connect(_on_wave_started)
	stage.cleared.connect(_on_cleared)
	if stage.is_cleared():
		_on_cleared()
	else:
		_status.text = "Chém để gọi quái"


func receive_damage(damage: DamageContext) -> float:
	if stage == null or _activated or not _is_player_hit(damage):
		return 0.0

	_activated = true
	_set_art_active(true)
	stage.start_manually.call_deferred()
	return _confirm_gimmick_hit(damage)


func _on_wave_started(number: int) -> void:
	_status.text = "Đợt %d/%d" % [number, stage.waves.size()]


func _on_cleared() -> void:
	_activated = true
	_set_art_active(true)
	_status.text = "Đã hoàn thành"
