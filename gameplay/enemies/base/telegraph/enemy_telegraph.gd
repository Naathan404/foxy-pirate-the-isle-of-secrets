class_name EnemyTelegraph
extends Node3D
## The one warning every enemy attack uses: ground zones fill up while the body coils, a
## sparkle and a ping say the hit is next, then the body springs out. Presentation only; the
## state that attacks keeps its own timing. Meshes and materials are shared, and the zone and
## sparkle nodes are reused between attacks.

enum Phase { IDLE, WINDUP, STRIKE, CANCEL }
## Matches the `shape` values of the zone shader.
enum Shape { LANE, CIRCLE, SWIPE }

const ZONE_SHADER: Shader = preload("res://gameplay/enemies/base/telegraph/telegraph_zone.gdshader")
const GLINT_SHADER: Shader = preload(
	"res://gameplay/enemies/base/telegraph/telegraph_glint.gdshader"
)
const CUE: AudioStream = preload("res://assets/audio/enemies/attack_glint.wav")
const CUE_VOLUME_DB := -14.0
## How long before the hit the sparkle shows; short wind-ups give it at most half their time.
const FLASH_LEAD_SECONDS := 0.2
const FLASH_LEAD_MAX_SHARE := 0.5
const STRIKE_SECONDS := 0.28
## Index returned for a zone that was skipped; every setter ignores it.
const SKIPPED := -1
## Aimed zones stay hidden until this long before the hit, then show the final, fixed aim.
const AIM_LOCK_SECONDS := 0.45
const AIM_LOCK_MAX_SHARE := 0.6
const CANCEL_SECONDS := 0.1
const COIL_SIZE := Vector2(1.13, 0.86)
const COIL_LEAN_RADIANS := 0.11
const STRIKE_SIZE := Vector2(0.88, 1.15)
const STRIKE_LEAN_RADIANS := -0.15
const WARNING_COLOR := Color(1.0, 0.24, 0.1)
const FLASH_COLOR := Color(1.0, 0.86, 0.55)
const WARNING_MIN_STRENGTH := 0.08
const WARNING_MAX_STRENGTH := 0.42
const FLASH_STRENGTH := 0.58
const GROUND_LIFT_METERS := 0.06
## Strips and swipes past this many live zones are skipped, so a crowd stays cheap to draw.
## Circles mark where a hit lands from afar, so they are always drawn.
const MAX_LIVE_ZONES := 8
const GLINT_SIZE_METERS := 1.25
## The sparkle sits this far up from the feet towards the top of the artwork.
const GLINT_HEIGHT_SHARE := 0.85
const FALLBACK_GLINT_HEIGHT_METERS := 1.6

static var _zone_mesh: PlaneMesh
static var _live_zones: int = 0
static var _glint_mesh: QuadMesh

var _enemy: EnemyBase
## The body that glows, coils and sparkles.
var _art: EnemyVisual
var _state: FsmState
var _phase: Phase = Phase.IDLE
var _duration: float = 0.0
var _elapsed: float = 0.0
var _lead: float = 0.0
var _flashed: bool = false
var _posed: bool = false
var _pose_size: Vector2 = Vector2.ONE
var _pose_lean: float = 0.0
var _zones: Array[MeshInstance3D] = []
## Offset from the enemy for zones that follow it, null for zones fixed on the ground.
var _zone_offsets: Array = []
var _zone_aimed: Array[bool] = []
var _zone_hidden: Array[bool] = []
var _zone_count: int = 0
var _glint: MeshInstance3D


## Starts the warning of a hit that lands in `seconds`. Add zones right after. `pose` is off
## for attacks whose state already animates the body's size. `art` is the body that warns when it
## is not the enemy's own, such as a mirage that strikes for it.
func begin(
	enemy: EnemyBase, seconds: float, pose: bool = true, art: EnemyVisual = null
) -> void:
	reset()
	_enemy = enemy
	_art = art if art != null else enemy.visual
	_state = enemy.fsm.current_state
	_duration = maxf(0.05, seconds)
	_lead = minf(FLASH_LEAD_SECONDS, _duration * FLASH_LEAD_MAX_SHARE)
	_posed = pose
	_phase = Phase.WINDUP


func is_winding_up() -> bool:
	return _phase == Phase.WINDUP


## Whether the sparkle has shown: an attack that aims should stop turning now.
## True from shortly before the hit: aimed zones show and an aiming attack stops turning.
func is_aim_locked() -> bool:
	var lock_seconds := minf(AIM_LOCK_SECONDS, _duration * AIM_LOCK_MAX_SHARE)
	return _phase == Phase.WINDUP and _duration - _elapsed <= lock_seconds


func is_committed() -> bool:
	return _phase == Phase.WINDUP and _flashed


## `aimed` zones appear only once the aim is locked, see `is_aim_locked`.
func add_circle(
	center: Vector3, radius: float, follow: bool = true, aimed: bool = false
) -> int:
	var index := _take_zone()
	_zone_aimed[index] = aimed
	_place_zone(index, center, 0.0, Vector2.ONE * radius * 2.0, Shape.CIRCLE, follow)
	return index


func set_circle(index: int, center: Vector3, radius: float, follow: bool = true) -> void:
	if index == SKIPPED:
		return
	_place_zone(index, center, 0.0, Vector2.ONE * radius * 2.0, Shape.CIRCLE, follow)


## Hides a zone which a re-planned attack no longer needs, until it is set again.
func set_zone_shown(index: int, shown: bool) -> void:
	if index == SKIPPED:
		return
	_zone_hidden[index] = not shown
	if not _zone_aimed[index] or is_aim_locked():
		_zones[index].visible = shown


## Width of the first box of a damage shape, for the lane of a body that rams.
static func get_body_width(hitbox: Area3D, fallback: float) -> float:
	for child: Node in hitbox.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node != null and shape_node.shape is BoxShape3D:
			return (shape_node.shape as BoxShape3D).size.x * shape_node.global_basis.x.length()
	return fallback


## A strip from `from` to `to`, for charges and straight shots.
func add_lane(
	from: Vector3, to: Vector3, width: float, follow: bool = true, aimed: bool = false
) -> int:
	if _live_zones >= MAX_LIVE_ZONES:
		return SKIPPED
	var index := _take_zone()
	_zone_aimed[index] = aimed
	set_lane(index, from, to, width, follow)
	return index


func set_lane(index: int, from: Vector3, to: Vector3, width: float, follow: bool = true) -> void:
	if index == SKIPPED:
		return
	var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var length := maxf(0.1, along.length())
	var center := from + along * 0.5
	center.y = from.y
	var yaw := atan2(-along.z, along.x)
	_place_zone(index, center, yaw, Vector2(length, width), Shape.LANE, follow)


## The ground under a damage shape (box, sphere, cylinder or capsule), where it is now.
func add_hitbox(hitbox: Area3D) -> void:
	if not is_instance_valid(hitbox) or _live_zones >= MAX_LIVE_ZONES:
		return
	for child: Node in hitbox.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node == null or shape_node.shape == null:
			continue
		var center := shape_node.global_position
		center.y = _enemy.global_position.y
		var box := shape_node.shape as BoxShape3D
		if box == null:
			var bounds := shape_node.shape.get_debug_mesh().get_aabb().size
			add_circle(center, maxf(bounds.x, bounds.z) * 0.5)
			continue
		var index := _take_zone()
		var basis := shape_node.global_basis
		# The zone's length runs along the box's forward axis, where the swipe is drawn.
		var size := Vector2(box.size.z * basis.z.length(), box.size.x * basis.x.length())
		_place_zone(index, center, atan2(-basis.z.z, basis.z.x), size, Shape.SWIPE, true)


## Drops the warning because the attack was interrupted; the body eases back.
func cancel() -> void:
	if _phase != Phase.WINDUP:
		return
	_hide_parts()
	_set_warning(WARNING_COLOR, 0.0)
	_phase = Phase.CANCEL
	_elapsed = 0.0


## Clears everything at once, for death or stun.
func reset() -> void:
	if _phase == Phase.IDLE:
		return
	_phase = Phase.IDLE
	_elapsed = 0.0
	_flashed = false
	_hide_parts()
	_set_warning(WARNING_COLOR, 0.0)
	_set_pose(Vector2.ONE, 0.0)


## The attack goes on without the body, which may leave its state: only the zones stay.
func release_body() -> void:
	if _phase != Phase.WINDUP:
		return
	_set_warning(WARNING_COLOR, 0.0)
	_set_pose(Vector2.ONE, 0.0)
	_art = null
	_state = null


func get_remaining_seconds() -> float:
	return maxf(0.0, _duration - _elapsed) if _phase == Phase.WINDUP else 0.0


func advance(delta: float) -> void:
	if _phase == Phase.IDLE:
		return
	_elapsed += maxf(0.0, delta)
	match _phase:
		Phase.WINDUP:
			_advance_windup()
		Phase.STRIKE:
			_advance_strike()
		Phase.CANCEL:
			var share := clampf(_elapsed / CANCEL_SECONDS, 0.0, 1.0)
			_set_pose(_pose_size.lerp(Vector2.ONE, share), lerpf(_pose_lean, 0.0, share))
			if share >= 1.0:
				reset()


func _exit_tree() -> void:
	_hide_parts()


## Detached parts for the loading screen, so the shaders compile before the first fight.
static func build_warmup_visuals() -> Array[Node]:
	var nodes: Array[Node] = [_make_part(_get_zone_mesh()), _make_part(_get_glint_mesh())]
	return nodes


func _advance_windup() -> void:
	if _state != null and _enemy.fsm.current_state != _state:
		cancel()
		return
	var progress := clampf(_elapsed / _duration, 0.0, 1.0)
	var remaining := _duration - _elapsed
	if not _flashed and remaining <= _lead:
		_flash()
	var flash := 0.0
	if _flashed:
		flash = clampf(remaining / _lead, 0.0, 1.0)
		var warning := lerpf(WARNING_MAX_STRENGTH, FLASH_STRENGTH, flash)
		_set_warning(WARNING_COLOR.lerp(FLASH_COLOR, flash), warning)
		_update_glint(1.0 - flash)
	else:
		_set_warning(WARNING_COLOR, lerpf(WARNING_MIN_STRENGTH, WARNING_MAX_STRENGTH, progress))
	# Coil quickly, then hold: a held pose is easier to read than a slow drift.
	var coil := 1.0 - pow(1.0 - clampf(progress * 1.5, 0.0, 1.0), 3.0)
	_set_pose(Vector2.ONE.lerp(COIL_SIZE, coil), COIL_LEAN_RADIANS * coil)
	var locked := is_aim_locked()
	for index in _zone_count:
		var zone := _zones[index]
		if _zone_aimed[index]:
			zone.visible = locked and not _zone_hidden[index]
		if _zone_offsets[index] != null:
			zone.global_position = _enemy.global_position + (_zone_offsets[index] as Vector3)
		zone.set_instance_shader_parameter(&"progress", progress)
		zone.set_instance_shader_parameter(&"flash", flash * flash)
	if _elapsed >= _duration:
		_phase = Phase.STRIKE
		_elapsed = 0.0
		_hide_parts()


func _advance_strike() -> void:
	var share := clampf(_elapsed / STRIKE_SECONDS, 0.0, 1.0)
	# A damped bounce from the stretched pose back to rest.
	var amount := pow(1.0 - share, 2.0) * cos(share * PI * 1.5)
	_set_pose(Vector2.ONE + (STRIKE_SIZE - Vector2.ONE) * amount, STRIKE_LEAN_RADIANS * amount)
	_set_warning(FLASH_COLOR, maxf(0.0, 0.35 - share * 1.4))
	if share >= 1.0:
		reset()


func _flash() -> void:
	_flashed = true
	if not is_instance_valid(_art):
		return
	get_node("/root/AudioManager").play_sfx_3d(
		CUE, _art.global_position, CUE_VOLUME_DB, randf_range(0.97, 1.03)
	)
	if _glint == null:
		_glint = _make_part(_get_glint_mesh())
		add_child(_glint)
		_glint.top_level = true
	var height := FALLBACK_GLINT_HEIGHT_METERS
	var feet := (_art.get_parent() as Node3D).global_position
	var top := _art.get_top_position()
	if top.is_finite():
		height = maxf(0.8, (top.y - feet.y) * GLINT_HEIGHT_SHARE)
	_glint.global_position = feet + Vector3.UP * height
	_update_glint(0.0)
	_glint.reset_physics_interpolation()
	_glint.visible = true


func _update_glint(share: float) -> void:
	if _glint == null:
		return
	# Pops past its size at once, then tightens: the eye catches the sudden change.
	var size := GLINT_SIZE_METERS * (1.35 - 0.6 * share)
	_glint.scale = Vector3(size, size, size)


func _take_zone() -> int:
	var index := _zone_count
	_zone_count += 1
	_live_zones += 1
	if index == _zones.size():
		var zone := _make_part(_get_zone_mesh())
		add_child(zone)
		zone.top_level = true
		_zones.append(zone)
		_zone_offsets.append(null)
		_zone_aimed.append(false)
		_zone_hidden.append(false)
	_zone_hidden[index] = false
	return index


func _place_zone(
	index: int,
	center: Vector3,
	yaw_radians: float,
	size: Vector2,
	shape: Shape,
	follow: bool
) -> void:
	var zone := _zones[index]
	var spot := Vector3(center.x, _enemy.global_position.y + GROUND_LIFT_METERS, center.z)
	var fresh := not zone.visible
	zone.global_transform = Transform3D(
		Basis(Vector3.UP, yaw_radians) * Basis.from_scale(Vector3(size.x, 1.0, size.y)), spot
	)
	_zone_offsets[index] = spot - _enemy.global_position if follow else null
	zone.set_instance_shader_parameter(&"size_meters", size)
	zone.set_instance_shader_parameter(&"shape", float(shape))
	if fresh:
		zone.set_instance_shader_parameter(&"progress", 0.0)
		zone.set_instance_shader_parameter(&"flash", 0.0)
		zone.reset_physics_interpolation()
		zone.visible = not _zone_aimed[index]


func _hide_parts() -> void:
	_live_zones = maxi(0, _live_zones - _zone_count)
	for index in _zone_count:
		_zones[index].visible = false
	_zone_count = 0
	if _glint != null:
		_glint.visible = false


func _set_warning(color: Color, strength: float) -> void:
	if is_instance_valid(_art):
		_art.set_warning(color, strength)


func _set_pose(size: Vector2, lean: float) -> void:
	if not _posed:
		return
	# A cancel eases from the last pose, so keep what was applied.
	if _phase != Phase.CANCEL:
		_pose_size = size
		_pose_lean = lean
	if is_instance_valid(_art):
		_art.set_pose(size, lean)


static func _make_part(mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


static func _get_zone_mesh() -> PlaneMesh:
	if _zone_mesh == null:
		var material := ShaderMaterial.new()
		material.shader = ZONE_SHADER
		_zone_mesh = PlaneMesh.new()
		_zone_mesh.size = Vector2.ONE
		_zone_mesh.material = material
	return _zone_mesh


static func _get_glint_mesh() -> QuadMesh:
	if _glint_mesh == null:
		var material := ShaderMaterial.new()
		material.shader = GLINT_SHADER
		material.render_priority = 10
		_glint_mesh = QuadMesh.new()
		_glint_mesh.size = Vector2.ONE
		_glint_mesh.material = material
	return _glint_mesh
