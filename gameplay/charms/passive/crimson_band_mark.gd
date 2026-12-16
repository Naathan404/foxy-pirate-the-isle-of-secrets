class_name CrimsonBandMark
extends CharmTargetMark
## Shows the bleed time left. CrimsonBandEffect owns the bleed and clears the mark.

const TEXT := preload("res://ui/localization/game_text.gd")
const TIME_LEFT_TEXT := "CHARM_CRIMSON_BAND_TIME_LEFT"

var _seconds_left := 0


func _ready() -> void:
	super._ready()
	if _target is BossBase:
		(_target as BossBase).fight_finished.connect(clear)
	elif _target is EnemyBase:
		(_target as EnemyBase).died.connect(clear)
	_update_text()
	_update_screen_position()
	_pop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_text()


func show_time_left(seconds_left: int) -> void:
	_seconds_left = seconds_left
	if is_node_ready():
		_update_text()


func _update_text() -> void:
	_count.text = TEXT.text(TIME_LEFT_TEXT) % _seconds_left
