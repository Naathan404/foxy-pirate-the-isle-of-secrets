class_name BlubberbeardLightningWheel
extends Node3D
## The Thunder Spiral: an anchor driven into the sand throws out three arms of lightning that
## sweep round it, stop, and sweep back, while the anchor itself bursts on a beat. It runs on its
## own, so the captain keeps fighting around it. Foxy dashes through an arm, or hacks the anchor
## loose to end it.

## Emitted once, when the anchor is hacked loose.
signal broken
## Emitted when the wheel is leaving the arena, however that happens.
signal ended

const ARM_SHADER := preload("res://gameplay/bosses/blubberbeard/lightning_arm.gdshader")
const BOLT_SHADER := preload("res://world/gimmick/storm/storm_bolt.gdshader")
const THUNDER_SOUND := preload("res://assets/audio/world/thunder_crack.wav")

const ARMS := 3
const ARM_LENGTH_METERS := 11.5
## Inside this the arms do not reach: room to swing at the anchor, between its bursts.
const ARM_INNER_METERS := 1.5
const ARM_HALF_WIDTH_METERS := 0.65
const PLAYER_RADIUS_METERS := 0.25
const ARM_LIFT_METERS := 0.08
## The lane quad is wider than the hit lane so its glow is not clipped.
const LANE_WIDTH_SCALE := 1.9
const BOLT_HEIGHT_METERS := 0.6
const BOLT_WIDTH_METERS := 4.2
const BOLTS_PER_ARM := 2
const CRACKLE_SECONDS := 0.07
const TURN_RADIANS_PER_SECOND := 1.05
const WARNING_SECONDS := 1.0
## The sweep turns slowly while warning, so the direction can be read.
const WARNING_TURN_SCALE := 0.25
const ACTIVE_SECONDS := 7.0
const REVERSE_AT_SECONDS := 3.4
const REVERSE_STALL_SECONDS := 0.6
const FADE_SECONDS := 0.3
const REHIT_SECONDS := 0.7
const KNOCKBACK := 0.9
const PULSE_SECONDS := 2.3
const PULSE_WARNING_SECONDS := 0.9
const PULSE_RADIUS_METERS := 2.6
const PULSE_BOLT_METERS := Vector2(5.0, 16.0)
const PULSE_FLASH_SECONDS := 0.3
const DAMAGE_TAG := &"boss_thunder_ring"
const CORE_COLOR := Color(0.97, 0.92, 1.0)
const GLOW_COLOR := Color(0.68, 0.3, 1.0)
const LIGHT_HEIGHT_METERS := 2.6
const LIGHT_ENERGY := 5.0
const LIGHT_RANGE_METERS := 13.0
const SHAKE_PIXELS := 9.0
const SHAKE_SECONDS := 0.25

var damage_hp := 2.0
## Set for the prewarm copy, which must hurt nobody.
var harmless := false

var _boss: BlubberbeardBoss
var _pivot: Node3D
var _lanes: Array[ShaderMaterial] = []
var _bolts: Array[ShaderMaterial] = []
var _bolt_meshes: Array[MeshInstance3D] = []
var _anchor: BlubberbeardPlantedAnchor
var _pulse_warning: BlubberbeardAttackWarning
var _pulse_bolt: MeshInstance3D
var _light: OmniLight3D
var _elapsed := 0.0
var _turn := 1.0
var _rehit_left := 0.0
var _crackle_left := 0.0
var _pulse_elapsed := 0.0
var _pulse_flash_left := 0.0


func setup(boss: BlubberbeardBoss) -> void:
	_boss = boss


func remaining_seconds() -> float:
	return maxf(0.0, WARNING_SECONDS + ACTIVE_SECONDS + FADE_SECONDS - _elapsed)


func get_anchor() -> BlubberbeardPlantedAnchor:
	return _anchor


func _ready() -> void:
	_turn = 1.0 if randf() < 0.5 else -1.0
	_pivot = Node3D.new()
	_pivot.rotation.y = randf() * TAU
	add_child(_pivot)
	for index: int in ARMS:
		_build_arm(TAU * float(index) / float(ARMS))
	_pulse_warning = BlubberbeardAttackWarning.new(PULSE_RADIUS_METERS)
	_pulse_warning.position.y = ARM_LIFT_METERS * 2.0
	_pulse_warning.visible = false
	add_child(_pulse_warning)
	_pulse_bolt = _bolt_mesh(PULSE_BOLT_METERS.x, PULSE_BOLT_METERS.y, _bolt_material())
	_pulse_bolt.visible = false
	add_child(_pulse_bolt)
	_light = OmniLight3D.new()
	_light.light_color = GLOW_COLOR
	_light.light_energy = 0.0
	_light.omni_range = LIGHT_RANGE_METERS
	_light.position.y = LIGHT_HEIGHT_METERS
	add_child(_light)
	_anchor = BlubberbeardPlantedAnchor.new()
	_anchor.broken.connect(_on_anchor_broken)
	add_child(_anchor)


func _physics_process(delta: float) -> void:
	var hitstop := get_node_or_null("/root/HitstopController")
	if hitstop != null and _boss != null and hitstop.is_frozen(_boss):
		return
	var before := _elapsed
	_elapsed += delta
	var live := _elapsed >= WARNING_SECONDS
	if live and before < WARNING_SECONDS:
		_cue(1.1)
	_turn_arms(delta, live)
	_update_looks(delta, live)
	if _elapsed >= WARNING_SECONDS + ACTIVE_SECONDS:
		if before < WARNING_SECONDS + ACTIVE_SECONDS:
			_pulse_warning.visible = false
		if _elapsed >= WARNING_SECONDS + ACTIVE_SECONDS + FADE_SECONDS:
			dismiss()
		return
	if live:
		_update_pulse(delta)
		_sweep_player(delta)


## Takes the wheel off the arena at once.
func dismiss() -> void:
	if is_queued_for_deletion():
		return
	set_physics_process(false)
	ended.emit()
	queue_free()


func _turn_arms(delta: float, live: bool) -> void:
	var speed := TURN_RADIANS_PER_SECOND * (1.0 if live else WARNING_TURN_SCALE)
	var into := _elapsed - WARNING_SECONDS - REVERSE_AT_SECONDS
	if into >= 0.0 and into < REVERSE_STALL_SECONDS:
		if into < delta:
			_turn = -_turn
			_cue(0.7)
		return
	_pivot.rotation.y += speed * _turn * delta


func _update_looks(delta: float, live: bool) -> void:
	var left := WARNING_SECONDS + ACTIVE_SECONDS + FADE_SECONDS - _elapsed
	var fade := clampf(left / FADE_SECONDS, 0.0, 1.0)
	var stalled := absf(_elapsed - WARNING_SECONDS - REVERSE_AT_SECONDS - 0.3) < 0.3
	for lane: ShaderMaterial in _lanes:
		lane.set_shader_parameter("power", 1.0 if live and not stalled else 0.0)
		lane.set_shader_parameter("fade", fade)
		lane.set_shader_parameter("turn", -_turn)
	_crackle_left -= delta
	if _crackle_left <= 0.0:
		_crackle_left = CRACKLE_SECONDS
		for bolt: ShaderMaterial in _bolts:
			bolt.set_shader_parameter("seed", randf() * 100.0)
			bolt.set_shader_parameter("fade", fade)
	for mesh: MeshInstance3D in _bolt_meshes:
		mesh.visible = live and not stalled
	_light.light_energy = LIGHT_ENERGY * fade * (randf_range(0.7, 1.0) if live else 0.3)


func _update_pulse(delta: float) -> void:
	_pulse_flash_left = maxf(0.0, _pulse_flash_left - delta)
	_pulse_bolt.visible = _pulse_flash_left > 0.0
	_pulse_elapsed += delta
	var warned := _pulse_elapsed - (PULSE_SECONDS - PULSE_WARNING_SECONDS)
	_pulse_warning.visible = warned >= 0.0
	_pulse_warning.progress = warned / PULSE_WARNING_SECONDS
	if _pulse_elapsed < PULSE_SECONDS:
		return
	_pulse_elapsed = 0.0
	_pulse_warning.visible = false
	_pulse_flash_left = PULSE_FLASH_SECONDS
	_pulse_bolt.visible = true
	_cue(0.85)
	var player := _living_player()
	if player != null and _flat_offset(player).length() <= PULSE_RADIUS_METERS:
		_hurt(player, global_position)


func _sweep_player(delta: float) -> void:
	_rehit_left = maxf(0.0, _rehit_left - delta)
	var into := _elapsed - WARNING_SECONDS - REVERSE_AT_SECONDS
	if into >= 0.0 and into < REVERSE_STALL_SECONDS:
		return
	var player := _living_player()
	if player == null or _rehit_left > 0.0 or _is_dashing(player):
		return
	var offset := _flat_offset(player)
	for index: int in ARMS:
		var angle := _pivot.rotation.y + TAU * float(index) / float(ARMS)
		var direction := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var along := offset.dot(direction)
		if along < ARM_INNER_METERS or along > ARM_LENGTH_METERS:
			continue
		if (offset - direction * along).length() > ARM_HALF_WIDTH_METERS + PLAYER_RADIUS_METERS:
			continue
		# Recoil goes the way the arm is sweeping.
		var tangent := Vector3.UP.cross(direction) * _turn
		_hurt(player, player.global_position - tangent)
		return


func _living_player() -> Player:
	if harmless or _boss == null:
		return null
	var player := _boss.target as Player
	return player if player != null and not player.dead else null


func _is_dashing(player: Player) -> bool:
	return player.fsm.current_state == player.fsm.states.get("dash")


func _flat_offset(player: Player) -> Vector3:
	var offset := player.global_position - global_position
	offset.y = 0.0
	return offset


func _hurt(player: Player, from: Vector3) -> void:
	_rehit_left = REHIT_SECONDS
	var damage := DamageContext.new()
	damage.source = _boss
	damage.source_team = CombatTeams.ENEMY
	damage.base_amount_hp = damage_hp
	damage.amount_hp = damage_hp
	damage.tag = DAMAGE_TAG
	damage.origin = from
	damage.knockback_multiplier = KNOCKBACK
	if player.receive_damage(damage) > 0.0:
		_boss.feedback.aoe_hit(player)


func _cue(pitch: float) -> void:
	if harmless:
		return
	CharmFeel.shake(self, SHAKE_PIXELS, SHAKE_SECONDS)
	CharmFeel.sound(self, THUNDER_SOUND, global_position, -4.0, pitch)


func _build_arm(angle: float) -> void:
	var arm := Node3D.new()
	arm.rotation.y = angle
	_pivot.add_child(arm)
	var width := ARM_HALF_WIDTH_METERS * 2.0 * LANE_WIDTH_SCALE
	var quad := PlaneMesh.new()
	quad.size = Vector2(ARM_LENGTH_METERS, width)
	var material := ShaderMaterial.new()
	material.shader = ARM_SHADER
	material.set_shader_parameter("hit_ratio", 1.0 / LANE_WIDTH_SCALE)
	material.set_shader_parameter("length_meters", ARM_LENGTH_METERS)
	material.set_shader_parameter("seed", randf() * 100.0)
	_lanes.append(material)
	var lane := MeshInstance3D.new()
	lane.mesh = quad
	lane.material_override = material
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lane.position = Vector3(ARM_LENGTH_METERS * 0.5, ARM_LIFT_METERS, 0.0)
	arm.add_child(lane)
	var reach := ARM_LENGTH_METERS - ARM_INNER_METERS * 0.5
	for index: int in BOLTS_PER_ARM:
		var bolt_material := _bolt_material()
		_bolts.append(bolt_material)
		var bolt := _bolt_mesh(BOLT_WIDTH_METERS, reach, bolt_material)
		# The bolt shader billboards around the node's up axis, so point that axis along the arm.
		bolt.basis = Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
		var height := BOLT_HEIGHT_METERS * (1.0 + 0.5 * float(index))
		bolt.position = Vector3(ARM_INNER_METERS * 0.5, height, 0.0)
		arm.add_child(bolt)
		_bolt_meshes.append(bolt)


func _bolt_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BOLT_SHADER
	material.set_shader_parameter("core_color", CORE_COLOR)
	material.set_shader_parameter("glow_color", GLOW_COLOR)
	material.set_shader_parameter("seed", randf() * 100.0)
	return material


func _bolt_mesh(width: float, height: float, material: ShaderMaterial) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.center_offset = Vector3(0.0, height * 0.5, 0.0)
	var bolt := MeshInstance3D.new()
	bolt.mesh = quad
	bolt.material_override = material
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bolt


func _on_anchor_broken() -> void:
	broken.emit()
	dismiss()
