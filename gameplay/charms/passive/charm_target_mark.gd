class_name CharmTargetMark
extends Panel
## Projects a timed Charm mark next to its target at a fixed UI size.
## Each mark owns a full scene: with scene inheritance, exported builds move the child
## Controls to (0, 0).

const MIN_ANCHOR_HEIGHT_METERS := 1.5
const POP_SCALE := Vector2(1.15, 1.15)
const POP_SECONDS := 0.18

@export var screen_offset_pixels := Vector2(32.0, -44.0)

var _target: Node3D
var _pop_tween: Tween

@onready var _count: Label = $Count
@onready var _expiry: Timer = $Expiry


func _ready() -> void:
	_target = get_parent() as Node3D
	_expiry.timeout.connect(clear)
	pivot_offset = size * 0.5


func _process(_delta: float) -> void:
	_update_screen_position()


func clear() -> void:
	hide()
	set_process(false)
	queue_free()


func _pop() -> void:
	if _pop_tween != null:
		_pop_tween.kill()
	scale = POP_SCALE
	_pop_tween = create_tween().set_ignore_time_scale(true)
	(
		_pop_tween
		. tween_property(self, "scale", Vector2.ONE, POP_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


func _get_world_anchor() -> Vector3:
	var anchor := _target.global_position + Vector3.UP * MIN_ANCHOR_HEIGHT_METERS
	var enemy := _target as EnemyBase
	if enemy != null and is_instance_valid(enemy.visual):
		var top := enemy.visual.get_top_y()
		if is_finite(top):
			anchor.y = maxf(anchor.y, top)
	var boss := _target as BossBase
	if boss != null and is_instance_valid(boss.hurtbox):
		for owner_id in boss.hurtbox.get_shape_owners():
			var collider := boss.hurtbox.shape_owner_get_owner(owner_id) as CollisionShape3D
			if is_instance_valid(collider) and not collider.disabled and collider.shape != null:
				var bounds := collider.global_transform * collider.shape.get_debug_mesh().get_aabb()
				anchor.y = maxf(anchor.y, bounds.end.y)
	return anchor


func _update_screen_position() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _target.is_visible_in_tree():
		hide()
		return
	var anchor := _get_world_anchor()
	if camera.is_position_behind(anchor):
		hide()
		return
	position = camera.unproject_position(anchor) + screen_offset_pixels
	visible = get_viewport_rect().intersects(Rect2(position, size))
