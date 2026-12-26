class_name MistyGreyVeil
extends Node3D
## Misty room 20 (Xóm phai màu): enemies fade into the grey and only show clearly within
## `clear_meters` of Foxy, unless a dye vat has dyed them. Also ends each dye when it runs out.
## One per room.

const DYED_UNTIL := &"misty_dyed_until"
const DYED_COLOR := &"misty_dyed_color"
const TINT_BEFORE := &"misty_tint_before"

@export_range(1.0, 20.0, 0.5, "suffix:m") var clear_meters: float = 4.0
@export_range(1.0, 30.0, 0.5, "suffix:m") var hidden_meters: float = 8.0
## How see-through an undyed enemy is at `hidden_meters` and beyond (1 = invisible).
@export_range(0.0, 1.0, 0.01) var hidden_transparency: float = 0.85
@export_range(1.0, 3.0, 0.05) var dyed_damage_multiplier: float = 1.2


## Marks `body` as dyed with `color` until `until_msec`. Foxy keeps no visible change for now.
static func dye(body: Node3D, color: Color, until_msec: int) -> void:
	body.set_meta(DYED_UNTIL, until_msec)
	body.set_meta(DYED_COLOR, color)


static func is_dyed(body: Node) -> bool:
	return body.has_meta(DYED_UNTIL) and int(body.get_meta(DYED_UNTIL)) > Time.get_ticks_msec()


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy == null or not is_instance_valid(enemy.visual):
			continue
		var sprite := enemy.visual.sprite
		if not is_instance_valid(sprite):
			continue
		if is_dyed(enemy):
			_show_dyed(enemy, sprite)
			continue
		_clear_dye(enemy)
		if enemy.dead or player == null:
			sprite.transparency = 0.0
			continue
		var distance := enemy.global_position.distance_to(player.global_position)
		var fade := inverse_lerp(clear_meters, hidden_meters, distance)
		sprite.transparency = clampf(fade, 0.0, 1.0) * hidden_transparency


func _show_dyed(enemy: EnemyBase, sprite: Sprite3D) -> void:
	sprite.transparency = 0.0
	enemy.damage_taken_multiplier = dyed_damage_multiplier
	if not enemy.has_meta(TINT_BEFORE):
		enemy.set_meta(TINT_BEFORE, enemy.visual.get_tint())
		enemy.visual.set_tint(enemy.get_meta(DYED_COLOR))


func _clear_dye(enemy: EnemyBase) -> void:
	if not enemy.has_meta(TINT_BEFORE):
		return
	enemy.visual.set_tint(enemy.get_meta(TINT_BEFORE))
	enemy.remove_meta(TINT_BEFORE)
	enemy.damage_taken_multiplier = 1.0
