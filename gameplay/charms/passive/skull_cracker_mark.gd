class_name SkullCrackerMark
extends CharmTargetMark
## Tracks hits and refreshes the mark when Foxy damages this target.

const TEXT := preload("res://ui/localization/game_text.gd")
const PROGRESS_TEXT := "CHARM_SKULL_CRACKER_PROGRESS"

var _source: Node
var _hit_threshold: int
var _stack_timeout_seconds: float
var _hits := 0


func _ready() -> void:
	super._ready()
	_target.connect(&"damage_received", _on_damage_received)
	var enemy := _target as EnemyBase
	if enemy != null:
		enemy.died.connect(clear)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_count()


func configure(source: Node, hit_threshold: int, timeout_seconds: float) -> void:
	_source = source
	_hit_threshold = hit_threshold
	_stack_timeout_seconds = timeout_seconds


## Returns true when the hit consumes the mark and triggers the stun.
func record_hit() -> bool:
	_hits += 1
	if _hits >= _hit_threshold:
		clear()
		return true
	_expiry.start(_stack_timeout_seconds)
	_update_count()
	_update_screen_position()
	_pop()
	return false


func _on_damage_received(damage: DamageContext) -> void:
	if (
		damage.source == _source
		and damage.tag != DamageContext.ECHO_TAG
		and not is_queued_for_deletion()
	):
		_expiry.start(_stack_timeout_seconds)


func _update_count() -> void:
	_count.text = TEXT.text(PROGRESS_TEXT) % [_hits, _hit_threshold]
