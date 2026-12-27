class_name MistyGimmickClock
extends Node
## Sets the room's gimmicks off on its own, one at a time, the way the storm and the tide do in
## Coral Valley: wind spins a scarecrow, a ripe spore sac bursts, a dye vat boils over. Foxy can
## still set each one off with a hit; the clock only passes over those that are not ready.
## It counts only while a living enemy is in the room, so a cleared room is calm.
##
## Every gimmick needs `set_off() -> bool`: warn, then act. False when it cannot right now.

const ENEMY_GROUP := &"enemy"
const SET_OFF := &"set_off"

@export var gimmicks: Array[Node3D] = []
@export_range(0.0, 60.0, 0.5, "suffix:s") var first_delay_seconds: float = 6.0
@export_range(1.0, 60.0, 0.5, "suffix:s") var interval_seconds: float = 9.0

var _left := 0.0
var _next := 0


func _ready() -> void:
	_left = first_delay_seconds
	for gimmick in gimmicks:
		if gimmick == null or not gimmick.has_method(SET_OFF):
			push_error("MistyGimmickClock: every gimmick needs a set_off() method.")
			set_physics_process(false)
			return


func _physics_process(delta: float) -> void:
	if not _has_living_enemy():
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = interval_seconds
	for _step in gimmicks.size():
		var gimmick := gimmicks[_next]
		_next = (_next + 1) % gimmicks.size()
		if is_instance_valid(gimmick) and gimmick.call(SET_OFF):
			return


func _has_living_enemy() -> bool:
	for node: Node in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var enemy := node as EnemyBase
		if enemy != null and not enemy.dead:
			return true
	return false
