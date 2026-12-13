extends WeaponAttack
## The cast releases the first meteor at the end of windup; the volley continues independently.

const TARGET_PREVIEW: Script = preload("res://gameplay/weapons/point_attack_preview.gd")
## The release burst is drawn this much nearer the camera, so the ground does not cut it.
const BURST_LIFT_UNITS := 0.8
## The same while charging, per metre the staff head hangs below the usual charge height.
## With the staff raised there is none, and the fire stays behind Foxy's head.
const LOW_STAFF_LIFT := 1.5

@export var meteor_scene: PackedScene
@export var charge_vfx_scene: PackedScene
@export_range(0.0, 3.0, 0.05, "suffix:m") var charge_vfx_height: float = 1.0
@export_range(1, 20, 1) var minimum_meteors: int = 1
@export_range(1, 20, 1) var maximum_meteors: int = 1
@export_range(0.0, 10.0, 0.1, "suffix:m") var spread_radius: float = 0.0
@export_range(0.01, 2.0, 0.01, "suffix:s") var meteor_interval: float = 0.18

var _remaining_meteors: int = 0
var _time_until_next: float = 0.0
var _random := RandomNumberGenerator.new()
var _charge_vfx: Node3D
var _windup_elapsed: float = 0.0
var _windup_duration: float = 1.0
var _target_preview: Node3D


func _exit_tree() -> void:
	_finish_target_preview()


func validate() -> bool:
	return (
		meteor_scene != null
		and charge_vfx_scene != null
		and minimum_meteors > 0
		and maximum_meteors >= minimum_meteors
		and is_finite(meteor_interval)
		and meteor_interval > 0.0
		and is_finite(spread_radius)
		and spread_radius >= 0.0
	)


func begin_windup() -> void:
	if context == null or not is_instance_valid(context.actor):
		return
	_windup_elapsed = 0.0
	var player := context.actor as Player
	if player != null and is_instance_valid(player.weapon_controller):
		_windup_duration = maxf(0.01, player.weapon_controller.get_attack_windup_duration())
	_charge_vfx = charge_vfx_scene.instantiate() as Node3D
	# Follows the staff head by hand; interpolation would leave the fire behind the swing.
	_charge_vfx.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().add_child(_charge_vfx)
	_sync_charge_vfx()
	_show_target_preview()


func tick_windup(delta: float) -> void:
	_windup_elapsed = minf(_windup_duration, _windup_elapsed + maxf(delta, 0.0))
	_sync_charge_vfx()
	_sync_target()
	if is_instance_valid(_target_preview):
		_target_preview.update_target(context.actor.global_position, context.target_position)
	if is_instance_valid(_charge_vfx):
		_charge_vfx.call("set_progress", _windup_elapsed / _windup_duration)


func _sync_charge_vfx() -> void:
	if not is_instance_valid(_charge_vfx) or not is_instance_valid(context.actor):
		return
	# The fire gathers at the head of the staff while Foxy swings it up.
	var usual := context.actor.global_position + Vector3.UP * charge_vfx_height
	var sunk := maxf(0.0, usual.y - get_held_weapon_tip(usual).y)
	_charge_vfx.global_position = get_held_weapon_tip(usual, sunk * LOW_STAFF_LIFT)


func activate() -> void:
	_finish_target_preview()
	if is_instance_valid(_charge_vfx):
		_charge_vfx.global_position = get_held_weapon_tip(
			_charge_vfx.global_position, BURST_LIFT_UNITS
		)
		_charge_vfx.call("burst", 1.0)
		_charge_vfx = null
	if context == null or not is_instance_valid(context.actor) or not context.has_target:
		return
	_sync_target()
	super.activate()
	_random.randomize()
	_remaining_meteors = _random.randi_range(minimum_meteors, maximum_meteors)
	_spawn_meteor(true)
	_time_until_next = meteor_interval
	set_physics_process(_remaining_meteors > 0)


func _sync_target() -> void:
	var player := context.actor as Player
	if player != null:
		context.origin = player.global_position
		var cursor := player.build_attack_context()
		if cursor.has_target:
			var offset := cursor.target_position - context.origin
			offset.y = 0.0
			var attack: AttackData = context.weapon.get_attack(context.action)
			if not attack.target_cursor_without_range_limit:
				offset = offset.limit_length(context.range_units)
			context.target_position = context.origin + offset
			if not offset.is_zero_approx():
				context.direction = offset.normalized()


func _physics_process(delta: float) -> void:
	if not launched or _remaining_meteors <= 0:
		set_physics_process(false)
		return
	_time_until_next -= maxf(delta, 0.0)
	while _remaining_meteors > 0 and _time_until_next <= 0.0:
		_spawn_meteor(false)
		_time_until_next += meteor_interval
	if _remaining_meteors <= 0:
		set_physics_process(false)
		if not active:
			queue_free()


func _spawn_meteor(first: bool) -> void:
	if not is_instance_valid(get_parent()):
		_remaining_meteors = 0
		return
	var impact_position := context.target_position
	if not first and spread_radius > 0.0:
		var angle := _random.randf_range(0.0, TAU)
		var radius := sqrt(_random.randf()) * spread_radius
		impact_position += Vector3(cos(angle), 0.0, sin(angle)) * radius
	var meteor = meteor_scene.instantiate()
	get_parent().add_child(meteor)
	meteor.global_position = impact_position
	meteor.launch(context)
	_remaining_meteors -= 1


func deactivate() -> void:
	super.deactivate()
	if _remaining_meteors <= 0:
		set_physics_process(false)


func release() -> void:
	if _remaining_meteors <= 0:
		queue_free()


func cancel() -> void:
	_finish_target_preview()
	if is_instance_valid(_charge_vfx):
		_charge_vfx.queue_free()
		_charge_vfx = null
	if launched:
		deactivate()
		if _remaining_meteors <= 0:
			queue_free()
	else:
		super.cancel()


func _show_target_preview() -> void:
	if not context.has_target:
		return
	# Read the actual impact shape so forge hitbox scaling is reflected in the preview.
	var impact := meteor_scene.instantiate()
	var collider := impact.get_node("HitBox/CollisionShape3D") as CollisionShape3D
	var radius := (collider.shape as SphereShape3D).radius * context.hitbox_multiplier
	impact.free()
	_target_preview = TARGET_PREVIEW.new()
	get_parent().add_child(_target_preview)
	var range_meters := context.range_units
	if context.weapon != null:
		var attack := context.weapon.get_attack(context.action)
		if attack.target_cursor_without_range_limit:
			range_meters = 0.0
	_target_preview.setup(range_meters, radius, spread_radius)
	_sync_target()
	_target_preview.update_target(context.actor.global_position, context.target_position)


func _finish_target_preview() -> void:
	if is_instance_valid(_target_preview):
		_target_preview.finish()
	_target_preview = null
