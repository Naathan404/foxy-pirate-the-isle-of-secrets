class_name MistySporeSac
extends MistyRhythmZone
## A spore sac hanging from a mushroom stalk (Misty room 27). Any hit, from Foxy or an enemy,
## bursts it: a cloud covers the circle for `active_seconds`, and everyone who stands in it
## falls asleep once. Enemies stop for `sleep_seconds`; Foxy is too heavy-limbed to run or
## dash well for the same time. A burst sets off sacs within `chain_meters` a moment later.
## The sac grows back after `rest_seconds`. The first hit an enemy takes while asleep deals
## `sleep_damage_multiplier` times the damage.

const GROUP := &"misty_spore_sac"
const ASLEEP_META := &"misty_spore_asleep"
const HURT_BOX_HEIGHT_METERS := 2.4

@export_range(0.1, 10.0, 0.1, "suffix:s") var sleep_seconds: float = 2.0
@export_range(0.05, 1.0, 0.05) var player_drowsy_speed: float = 0.2
@export_range(0.0, 10.0, 0.1, "suffix:m") var chain_meters: float = 4.0
@export_range(0.0, 3.0, 0.05, "suffix:s") var chain_delay_seconds: float = 0.5
@export_range(1.0, 5.0, 0.1) var sleep_damage_multiplier: float = 2.0

## Art of the empty sac while it grows back. Same frame as the full sac on `Visual`.
@export var burst_texture: Texture2D

var _slept: Dictionary = {}
var _visual: Node3D
var _full_texture: Texture2D


func _ready() -> void:
	trigger = Trigger.MANUAL
	add_to_group(GROUP)
	_visual = get_node_or_null("Visual") as Node3D
	if _visual is Sprite3D:
		_full_texture = (_visual as Sprite3D).texture
	_build_hurt_box()
	super()


## Any hit bursts a grown sac. Returns 0: the sac takes no damage.
func receive_damage(_damage: DamageContext) -> float:
	trigger_now()
	return 0.0


func is_grown() -> bool:
	return phase == Phase.REST and _phase_left <= 0.0


func _on_phase(new_phase: MistyRhythmZone.Phase) -> void:
	_show_full(new_phase == Phase.WARNING or is_grown())
	if new_phase == Phase.WARNING:
		_reveal_cloud()
	if new_phase == Phase.ACTIVE:
		_slept.clear()
		_chain()


func _physics_process(delta: float) -> void:
	var was_grown := is_grown()
	super(delta)
	if not was_grown and is_grown():
		_show_full(true)


## An empty sac shows its burst art, or hides when there is none.
func _show_full(full: bool) -> void:
	if _visual == null:
		return
	if _visual is Sprite3D and burst_texture != null:
		(_visual as Sprite3D).texture = _full_texture if full else burst_texture
	else:
		_visual.visible = full


func _while_active(_delta: float) -> void:
	for body: Node3D in bodies_inside():
		var id := body.get_instance_id()
		if _slept.has(id):
			continue
		_slept[id] = true
		if body is Player:
			var player := body as Player
			player.apply_snare(sleep_seconds, player_drowsy_speed)
			player.apply_dizzy(sleep_seconds)
		elif body is EnemyBase:
			_put_to_sleep(body as EnemyBase)


## Stuns the enemy and multiplies the first hit it takes before it wakes.
func _put_to_sleep(enemy: EnemyBase) -> void:
	enemy.apply_charm_stun(sleep_seconds)
	if enemy.has_meta(ASLEEP_META):
		return
	enemy.set_meta(ASLEEP_META, true)
	enemy.damage_taken_multiplier *= sleep_damage_multiplier
	enemy.damaged.connect(_on_sleeper_hit.bind(enemy), CONNECT_ONE_SHOT)
	get_tree().create_timer(sleep_seconds).timeout.connect(_wake.bind(enemy))


func _on_sleeper_hit(_applied_hp: float, enemy: EnemyBase) -> void:
	_wake(enemy)


func _wake(enemy: EnemyBase) -> void:
	if not is_instance_valid(enemy) or not enemy.has_meta(ASLEEP_META):
		return
	enemy.remove_meta(ASLEEP_META)
	enemy.damage_taken_multiplier /= sleep_damage_multiplier
	var hit := Callable(self, &"_on_sleeper_hit")
	for connection: Dictionary in enemy.damaged.get_connections():
		var callable: Callable = connection.callable
		if callable.get_object() == self and callable.get_method() == hit.get_method():
			enemy.damaged.disconnect(callable)


func _chain() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var sac := node as MistySporeSac
		if sac == null or sac == self or not sac.is_grown():
			continue
		if sac.global_position.distance_to(global_position) > chain_meters:
			continue
		_show_chain_to(sac)
		get_tree().create_timer(chain_delay_seconds).timeout.connect(sac.trigger_now)


func _reveal_cloud() -> void:
	for node in get_tree().get_nodes_in_group(DenseFogZone.FOG_ZONE_GROUP):
		var zone := node as DenseFogZone
		if zone != null:
			zone.reveal_burst_at_world_point(global_position, radius_meters + 1.5)


func _show_chain_to(sac: MistySporeSac) -> void:
	var mote := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.17
	mesh.height = 0.34
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = mark_color.lightened(0.25)
	mesh.material = material
	mote.mesh = mesh
	add_child(mote)
	mote.position.y = 0.85
	var target := to_local(sac.global_position) + Vector3.UP * 0.85
	var drift := mote.create_tween()
	drift.tween_property(mote, "position", target, chain_delay_seconds)
	drift.tween_callback(mote.queue_free)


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
	box.size = Vector3(1.4, HURT_BOX_HEIGHT_METERS, 1.4)
	shape.shape = box
	shape.position.y = HURT_BOX_HEIGHT_METERS * 0.5
	hurt_box.add_child(shape)
	add_child(hurt_box)
