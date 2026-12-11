class_name TrainingDummy
extends DestructibleProp
## A permanent target: every valid hit is reported without reducing its health.

signal damage_received(damage: DamageContext)

const DAMAGE_POPUP := preload("res://gameplay/combat/damage_popup_presenter.gd")
const STUN_RING_HEIGHT_UNITS := 2.4
const STUN_RING_RADIUS_UNITS := 0.7

@export_group("Training Feedback")
## Height above the dummy origin in local units, before the dummy's scale.
@export_range(0.0, 10.0, 0.1, "suffix:m") var damage_popup_height: float = 3.0

var _stun_ring: CharmVfx

@onready var _stun_timer: Timer = $StunTimer


static func from_movement_body(collider: Object) -> TrainingDummy:
	var body := collider as StaticBody3D
	return body.get_parent() as TrainingDummy if is_instance_valid(body) else null


func _ready() -> void:
	super()
	add_to_group(&"training_dummy")
	add_to_group(&"immovable")
	_stun_timer.timeout.connect(_clear_stun)


func receive_damage(damage: DamageContext) -> float:
	if (
		damage == null
		or damage.source_team != CombatTeams.PLAYER
		or not is_finite(damage.amount_hp)
		or damage.amount_hp <= 0.0
	):
		return 0.0
	var amount := damage.amount_hp
	if is_instance_valid(damage.source) and damage.source.has_signal("combat_activity"):
		damage.source.emit_signal("combat_activity")
	damaged.emit(amount)
	_play_material_sound(false)
	_play_hit_feedback()
	_spawn_smoke(hit_smoke_amount)
	DAMAGE_POPUP.show_damage(
		get_parent(), to_global(Vector3.UP * damage_popup_height), damage, amount
	)
	damage_received.emit(damage)
	return amount


func can_charm_shatter() -> bool:
	return false


func break_from_impact() -> void:
	pass


func get_facing_direction() -> Vector3:
	# The sprite billboards, but the front of the target follows the placed scene's +Z.
	return global_basis.z.normalized()


func apply_charm_stun(seconds: float) -> void:
	if seconds <= _stun_timer.time_left:
		return
	if not is_instance_valid(_stun_ring):
		_stun_ring = CharmVfx.spawn(
			self,
			to_global(Vector3.UP * STUN_RING_HEIGHT_UNITS),
			CharmVfx.GOLD,
			STUN_RING_RADIUS_UNITS,
			seconds,
			CharmVfx.Style.TARGET
		)
		_stun_ring.sustained = true
	_stun_timer.start(seconds)


func _clear_stun() -> void:
	if is_instance_valid(_stun_ring):
		_stun_ring.queue_free()
	_stun_ring = null
