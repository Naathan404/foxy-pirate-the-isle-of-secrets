class_name HawkEyesMark
extends CharmTargetMark
## Shows the time left to exploit the target's weak point.

const TEXT := preload("res://ui/localization/game_text.gd")
const TIME_LEFT_TEXT := "CHARM_HAWK_EYES_TIME_LEFT"

var _duration_seconds: float
var _displayed_seconds := -1


func _ready() -> void:
	super._ready()
	if _target is EnemyBase:
		(_target as EnemyBase).died.connect(clear)
	elif _target is BossBase:
		(_target as BossBase).fight_finished.connect(clear)
	elif _target is DestructibleProp:
		(_target as DestructibleProp).destroyed.connect(clear)
	_expiry.start(_duration_seconds)
	_update_countdown()
	_update_screen_position()
	_pop()


func _process(delta: float) -> void:
	super._process(delta)
	_update_countdown()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_displayed_seconds = -1
		_update_countdown()


func configure(duration_seconds: float) -> void:
	_duration_seconds = duration_seconds


func _get_world_anchor() -> Vector3:
	var anchor := super._get_world_anchor()
	if _target is BossBase:
		var hurtbox := (_target as BossBase).hurtbox
		if not is_instance_valid(hurtbox):
			return anchor
		for owner_id in hurtbox.get_shape_owners():
			var collider := hurtbox.shape_owner_get_owner(owner_id) as CollisionShape3D
			if is_instance_valid(collider) and not collider.disabled and collider.shape != null:
				var bounds := collider.global_transform * collider.shape.get_debug_mesh().get_aabb()
				anchor.y = maxf(anchor.y, bounds.end.y)
	elif _target is DestructibleProp:
		var sprite := (_target as DestructibleProp).visual_root as Sprite3D
		if is_instance_valid(sprite):
			var bounds := sprite.global_transform * sprite.get_aabb()
			anchor.y = maxf(anchor.y, bounds.end.y)
	return anchor


func _update_countdown() -> void:
	var seconds_left := ceili(_expiry.time_left)
	if seconds_left != _displayed_seconds:
		_displayed_seconds = seconds_left
		_count.text = TEXT.text(TIME_LEFT_TEXT) % seconds_left
