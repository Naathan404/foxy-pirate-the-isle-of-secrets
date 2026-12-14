class_name EchoStepShade
extends Node3D
## The echo left by Echo Step: a see-through copy of Foxy's own rig. It idles where a dash began,
## then stands in for Foxy as the `actor` of one copy of her normal attack, so arrows and swings
## start from here.

const WAIT_COLOR := Color(0.78, 0.95, 1.0, 0.6)
const EXPIRING_ALPHA := 0.25
const FADE_SECONDS := 0.3
## Arrows and meteors keep reading their shooter after the swing, so it outlives its picture.
const LINGER_SECONDS := 6.0
const RING_COLOR := Color(0.55, 1.0, 0.88, 0.7)
const SWEEP_SOUND: AudioStream = preload("res://assets/audio/combat/dash.wav")
const SWEEP_VOLUME_DB := -16.0
const SWEEP_PITCH := 1.6

## Attack scenes ask their shooter whether it has died.
var dead := false
## A detached copy of Foxy's Visual, handed over before the echo enters the tree.
var visual: PlayerVisual
## How far the floor is below this node, which stands where Foxy's body origin was.
var foot_drop_units := 0.0
var _ring: MeshInstance3D
var _action: StringName = &"idle"
var _facing := Vector3.BACK
var _execution: WeaponAttack
var _active_remaining := 0.0
var _fired := false
## A strike held back for its delay.
var _pending := Callable()
var _delay_remaining := 0.0
var _age_after_strike := 0.0
var _pose_seconds := 0.0
var _alpha := WAIT_COLOR.a


func _ready() -> void:
	if visual != null:
		add_child(visual)
		visual.play_directional(_action, _facing)
	_build_ring()
	_apply_alpha()


func _process(_delta: float) -> void:
	# The rig loads on its first clip and changes skin with each attack, so keep it tinted.
	_apply_alpha()


func _physics_process(delta: float) -> void:
	if not _fired:
		return
	if get_node("/root/HitstopController").is_frozen(self):
		return
	if _pending.is_valid():
		_delay_remaining -= delta
		if _delay_remaining <= 0.0:
			var release := _pending
			_pending = Callable()
			release.call()
		return
	_age_after_strike += delta
	var fade := 1.0 - clampf((_age_after_strike - _pose_seconds) / FADE_SECONDS, 0.0, 1.0)
	_alpha = WAIT_COLOR.a * fade
	_ring.transparency = 1.0 - fade
	if fade <= 0.0 and visual != null:
		visual.hide()
	_tick_attack(delta)
	if _age_after_strike >= LINGER_SECONDS:
		queue_free()


## `remaining` runs from 1 (just formed) to 0 (gone).
func show_time_left(remaining: float) -> void:
	_alpha = lerpf(EXPIRING_ALPHA, WAIT_COLOR.a, clampf(remaining, 0.0, 1.0))


func face(direction: Vector3) -> void:
	if direction.is_zero_approx():
		return
	_facing = direction
	if visual != null and is_inside_tree():
		visual.play_directional(_action, _facing)


## Starts the same swing Foxy just started, with the same weapon in hand.
func mimic_attack(context: AttackContext, prefix: String, duration_seconds: float) -> void:
	if visual == null:
		return
	var attack := context.weapon.get_attack(context.action)
	_action = StringName(prefix)
	_alpha = WAIT_COLOR.a
	visual.set_attack_weapon_id(context.weapon.definition.weapon_id, context.action)
	visual.set_attack_spine_override(attack.spine_animation, attack.spine_skin)
	if prefix == "attack_dagger":
		visual.set_dagger_combo_index(context.combo_index)
	visual.play_directional(_action, _facing, null, true)
	visual.fit_animation_duration(duration_seconds)


## For aimed attacks, whose pose follows the controller's phases.
func mimic_pose(phase: StringName, progress: float) -> void:
	if visual != null:
		visual.pose_attack_phase(phase, progress)


## Releases `attack_scene` once with `context`, whose actor must be this node.
func strike(
	context: AttackContext, attack_scene: PackedScene, pose_seconds: float, delay_seconds := 0.0
) -> void:
	_fired = true
	_pose_seconds = maxf(0.0, pose_seconds - delay_seconds)
	if delay_seconds > 0.0:
		_delay_remaining = delay_seconds
		_pending = _release_attack.bind(context, attack_scene)
	else:
		_release_attack(context, attack_scene)


## Removes the echo together with anything it still has in flight.
func dismiss() -> void:
	_pending = Callable()
	if is_instance_valid(_execution) and not _execution.is_queued_for_deletion():
		_execution.queue_free()
	_execution = null
	queue_free()


func _release_attack(context: AttackContext, attack_scene: PackedScene) -> void:
	var execution := attack_scene.instantiate() as WeaponAttack
	if execution == null or not execution.validate():
		queue_free()
		return
	_execution = execution
	_active_remaining = context.active_seconds
	execution.context = context
	get_parent().add_child(execution)
	execution.global_position = context.origin
	face(context.direction)
	get_node("/root/AudioManager").play_sfx(SWEEP_SOUND, SWEEP_VOLUME_DB, SWEEP_PITCH)
	execution.activate()


func _tick_attack(delta: float) -> void:
	if not is_instance_valid(_execution) or _active_remaining <= 0.0:
		return
	_execution.tick_active(minf(delta, _active_remaining))
	_active_remaining -= delta
	if _active_remaining <= 0.0 or _execution.has_finished_active():
		_active_remaining = 0.0
		_execution.deactivate()
		_execution.release()


func _apply_alpha() -> void:
	if visual != null:
		visual.set_ghost_tint(Color(WAIT_COLOR, _alpha))


func _build_ring() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.32
	mesh.outer_radius = 0.38
	mesh.rings = 24
	mesh.ring_segments = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = RING_COLOR
	_ring = MeshInstance3D.new()
	_ring.mesh = mesh
	_ring.material_override = material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.scale.y = 0.15
	_ring.position.y = 0.05 - foot_drop_units
	if visual != null:
		# The drawn feet, which stand a little above the body's lowest point.
		_ring.position.y = to_local(visual.get_foot_world_position()).y
	add_child(_ring)
