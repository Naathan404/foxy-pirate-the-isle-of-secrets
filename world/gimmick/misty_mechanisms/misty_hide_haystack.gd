class_name MistyHideHaystack
extends Node3D
## A wet haystack Foxy can step into (Misty room 31). After `hide_seconds` inside, enemies lose
## her: any enemy hunting her drops its target, and none can pick her up while she stays in.
## When she steps out, every enemy that is not chasing anyone is caught unaware: its next hit
## taken does double damage. An enemy that spots her again is no longer unaware.

const RUSTLE_SECONDS := 0.3
const RUSTLE_SCALE := 1.08
const UNAWARE_MULTIPLIER := 2.0
## Enemies look around again this long after she leaves, so she has time to strike first.
const REACQUIRE_SECONDS := 1.5
const HINT_RANGE_METERS := 6.0
const HIDDEN_COLOR := Color(0.55, 1.0, 0.72)

@export_range(0.5, 3.0, 0.1, "suffix:m") var hide_radius: float = 1.1
@export_range(0.0, 5.0, 0.1, "suffix:s") var hide_seconds: float = 1.0

var _inside := 0.0
var _hidden := false
var _visual: Sprite3D
var _status_key: StringName
@onready var _status := $Status as Label3D


func _ready() -> void:
	_visual = get_node_or_null("Visual") as Sprite3D


func is_hiding() -> bool:
	return _hidden


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		_status.hide()
		return
	var offset := player.global_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	var inside := distance <= hide_radius
	if inside:
		if _inside == 0.0:
			_rustle()
		_inside += delta
		if not _hidden and _inside >= hide_seconds:
			_hide(player)
	elif _inside > 0.0:
		_inside = 0.0
		_rustle()
		if _hidden:
			_reveal(player)
	_update_status(distance)


func _update_status(distance: float) -> void:
	_status.visible = distance <= HINT_RANGE_METERS
	var key := &"MISTY_31_HIDE_ENTER"
	var color := Color.WHITE
	if _hidden:
		key = &"MISTY_31_HIDE_HIDDEN"
		color = HIDDEN_COLOR
	elif _inside > 0.0:
		key = &"MISTY_31_HIDE_WAIT"
	if key == _status_key:
		return
	_status_key = key
	_status.text = key
	_status.modulate = color


func _hide(player: Node3D) -> void:
	_hidden = true
	player.set_meta(EnemyBase.HIDDEN_META, true)
	for enemy: EnemyBase in _enemies():
		if enemy.target == player:
			enemy.set_target(null)


func _reveal(player: Node3D) -> void:
	_hidden = false
	player.remove_meta(EnemyBase.HIDDEN_META)
	for enemy: EnemyBase in _enemies():
		if is_instance_valid(enemy.target) or enemy.has_meta(&"misty_unaware"):
			continue
		enemy.set_meta(&"misty_unaware", enemy.damage_taken_multiplier)
		enemy.damage_taken_multiplier *= UNAWARE_MULTIPLIER
		enemy.damaged.connect(_on_unaware_hit.bind(enemy), CONNECT_ONE_SHOT)
		enemy.target_changed.connect(_on_unaware_spotted.bind(enemy))
	await get_tree().create_timer(REACQUIRE_SECONDS).timeout
	for enemy: EnemyBase in _enemies():
		# A rescan over bodies already inside the detector: it fires no new entry for her.
		enemy.call("_refresh_target")


func _on_unaware_hit(_applied_hp: float, enemy: EnemyBase) -> void:
	_end_unaware(enemy)


func _on_unaware_spotted(target: Node3D, enemy: EnemyBase) -> void:
	if is_instance_valid(target):
		_end_unaware.call_deferred(enemy)


func _end_unaware(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy) or not enemy.has_meta(&"misty_unaware"):
		return
	enemy.damage_taken_multiplier = enemy.get_meta(&"misty_unaware")
	enemy.remove_meta(&"misty_unaware")
	for hook: Signal in [enemy.target_changed, enemy.damaged]:
		for connection: Dictionary in hook.get_connections():
			var callable: Callable = connection.callable
			if callable.get_object() == self:
				hook.disconnect(callable)


func _enemies() -> Array[EnemyBase]:
	var found: Array[EnemyBase] = []
	for node in get_tree().current_scene.find_children("*", "EnemyBase", true, false):
		var enemy := node as EnemyBase
		if not enemy.dead:
			found.append(enemy)
	return found


func _rustle() -> void:
	if _visual == null:
		return
	var rustle := create_tween()
	var squash := Vector3(RUSTLE_SCALE, 1.0 / RUSTLE_SCALE, 1.0)
	rustle.tween_property(_visual, "scale", squash, RUSTLE_SECONDS * 0.5)
	rustle.tween_property(_visual, "scale", Vector3.ONE, RUSTLE_SECONDS * 0.5)
