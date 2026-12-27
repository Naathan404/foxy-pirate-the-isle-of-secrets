class_name MistyDyeVat
extends MistyRhythmZone
## A dyer's vat (Misty room 20). Any hit splashes its dye over the circle: everyone inside is
## dyed for `dye_seconds`. A dyed enemy shows clearly through the grey and takes
## `dyed_damage_multiplier` times damage. Dyed Foxy is easy to spot: enemies within
## `spotted_meters` turn on her. The vat refills after `rest_seconds`.
## It also boils over on its own (MistyGimmickClock).
## Needs a MistyGreyVeil in the room, which fades undyed enemies and ends the dye.

const GROUP := &"misty_dye_vat"
const HURT_BOX_SIZE := Vector3(1.9, 2.1, 1.9)

@export var dye_color := Color(0.95, 0.45, 0.2, 1.0)
@export_range(1.0, 60.0, 0.5, "suffix:s") var dye_seconds: float = 12.0
@export_range(0.0, 20.0, 0.5, "suffix:m") var spotted_meters: float = 14.0

@onready var _cue := $Cue as GimmickCue


func _ready() -> void:
	trigger = Trigger.MANUAL
	add_to_group(GROUP)
	mark_color = dye_color
	_build_hurt_box()
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if phase == Phase.REST and _phase_left > 0.0:
		_cue.recover(1.0 - _phase_left / rest_seconds)
	elif phase == Phase.REST and _cue.ring != GimmickCue.Ring.STRIKE:
		_cue.reset()


func receive_damage(_damage: DamageContext) -> float:
	trigger_now()
	return 0.0


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	if new_phase == Phase.WARNING:
		_cue.finish()
		if not went_off_alone:
			_cue.count_use()
	if new_phase != Phase.ACTIVE:
		return
	var until := Time.get_ticks_msec() + int(dye_seconds * 1000.0)
	for body: Node3D in bodies_inside():
		MistyGreyVeil.dye(body, dye_color, until)
		if body is Player:
			_turn_enemies_on(body as Player)


func _turn_enemies_on(player: Player) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemy"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.dead:
			continue
		if enemy.global_position.distance_to(player.global_position) <= spotted_meters:
			enemy.set_target(player)


func _build_hurt_box() -> void:
	# Foxy's attacks look for enemy hurt boxes, enemies' attacks for hers: take both.
	var hurt_box := HurtBox.new()
	hurt_box.actor = self
	hurt_box.team = CombatTeams.NONE
	hurt_box.collision_layer = CombatLayers.PLAYER_HURTBOX | CombatLayers.ENEMY_HURTBOX
	hurt_box.collision_mask = 0
	hurt_box.monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = HURT_BOX_SIZE
	shape.shape = box
	shape.position.y = HURT_BOX_SIZE.y * 0.5
	hurt_box.add_child(shape)
	add_child(hurt_box)
