class_name WeaponAttack
extends Node3D

# interface chung cho các scene đòn đánh
@export var persist_after_release: bool = false
var context: AttackContext

var active: bool = false
var launched: bool = false


# Validate trước khi attack controller lưu
func validate() -> bool:
	return true


## Optional execution-owned telegraph during the controller's startup phase.
func begin_windup() -> void:
	pass


func tick_windup(_delta: float) -> void:
	pass


func is_invulnerable() -> bool:
	return false


## Movement attacks can end early at a wall and enter their normal recovery.
func has_finished_active() -> bool:
	return false


# hàm được gọi khi vừa bắt đầu tấn công
func activate() -> void:
	active = true
	launched = true


# xử lí liên tục trong lúc ra đòn đánh, cận chiến thì chắc hông cần
func tick_active(_delta: float) -> void:
	pass


## Optional presentation hook for an attack held before its windup/release.
func update_charge(_progress: float) -> void:
	pass


# hàm được gọi khi đòn tấn công vừa kết thúc
func deactivate() -> void:
	active = false


## Where charge and muzzle effects start: the business end of the weapon in Foxy's hands, or
## `fallback` while none is drawn. Damage never uses this point. `lift_units` brings it nearer
## the camera along the view ray, so a large glow is not cut by the weapon or the ground.
func get_held_weapon_tip(fallback: Vector3, lift_units: float = 0.0) -> Vector3:
	var tip := fallback
	var player := context.actor as Player
	if player != null and is_instance_valid(player.visual):
		var held: Variant = player.visual.get_weapon_tip_position()
		if held is Vector3:
			tip = held
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or lift_units <= 0.0:
		return tip
	return tip.move_toward(camera.global_position, lift_units)


# hủy đòn đánh
func cancel() -> void:
	if persist_after_release and launched:
		return
	deactivate()
	queue_free()


# Đòn đánh đã được triển khai xong
func release() -> void:
	if not persist_after_release:
		queue_free()
