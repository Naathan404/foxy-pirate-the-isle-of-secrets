class_name MistyGimmickProp
extends DestructibleProp
## Shared hit feedback and stationary-base artwork for swamp mechanisms.

const RESTING_FRAME := 0
const ACTIVE_FRAME := 1
const COMPLETION_GLOW := preload("res://world/gimmick/misty_mechanisms/pillar_completion_glow.tres")
const COMPLETION_FLASH_SECONDS := 0.42
const COMPLETION_GLOW_SIZE_METERS := 2.3
const COMPLETION_GLOW_CENTER_OFFSET := Vector3(0, 0.4, 0)
const COMPLETION_GLOW_START_SCALE := Vector3.ONE * 0.3

@onready var _sprite := visual_root as Sprite3D
## Ring and card that tell the player what a hit does here.
@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	super()
	add_to_group(GimmickHurtBox.GROUP)


## A mechanism answers to a hit; scenery-clearing Charms strike it instead of breaking it.
func can_charm_shatter() -> bool:
	return false


func break_from_impact() -> void:
	pass


func _is_player_hit(damage: DamageContext) -> bool:
	return (
		damage != null
		and damage.source_team == CombatTeams.PLAYER
		and is_finite(damage.amount_hp)
		and damage.amount_hp > 0.0
	)


func _confirm_gimmick_hit(damage: DamageContext) -> float:
	_play_hit_feedback()
	return damage.amount_hp


func _set_art_active(active: bool) -> void:
	_sprite.frame = ACTIVE_FRAME if active else RESTING_FRAME


func _show_completion(color: Color, flash: bool = true) -> void:
	_set_art_active(true)
	if not flash:
		return

	var glow := Sprite3D.new()
	glow.texture = COMPLETION_GLOW
	glow.pixel_size = COMPLETION_GLOW_SIZE_METERS / float(COMPLETION_GLOW.get_width())
	glow.billboard = _sprite.billboard
	glow.render_priority = _sprite.render_priority + 1
	glow.modulate = color
	glow.position = _sprite.position + COMPLETION_GLOW_CENTER_OFFSET
	glow.scale = COMPLETION_GLOW_START_SCALE
	_sprite.get_parent().add_child(glow)

	var pulse := glow.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	pulse.tween_property(glow, "scale", Vector3.ONE, COMPLETION_FLASH_SECONDS)
	pulse.tween_property(glow, "modulate:a", 0.0, COMPLETION_FLASH_SECONDS).set_ease(Tween.EASE_IN)
	pulse.chain().tween_callback(glow.queue_free)


func _spawn_reward(scene: PackedScene, marker: Marker3D) -> Node3D:
	if scene == null or not is_instance_valid(marker):
		return null
	var reward := scene.instantiate() as Node3D
	if reward == null:
		return null
	reward.name = "%sReward" % name
	var container := get_parent() as Node3D
	reward.transform = container.global_transform.affine_inverse() * marker.global_transform
	container.add_child(reward)
	var ancestor: Node = container
	while ancestor != null and not ancestor is BaseRoom:
		ancestor = ancestor.get_parent()
	if ancestor is BaseRoom:
		(ancestor as BaseRoom).track_object(reward)
	return reward
