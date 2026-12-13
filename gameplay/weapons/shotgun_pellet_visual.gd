class_name ShotgunPelletVisual
extends Node3D
## The look of one shotgun ball: a fat molten shot with an ink rim and a heat halo, dragging a
## ribbon from `assets/vfx/fire_trails`. Presentation only; the owning attack moves it every
## frame and calls `retire()` when the ball stops, which lets the flame fade out on its own.

const TRAIL_SCENE: PackedScene = preload("res://assets/vfx/fire_trails/Fire_Trail.tscn")
const FX_SHADER: Shader = preload("res://gameplay/weapons/shotgun_fx.gdshader")
## Only the flame body and its outline are kept: the asset's screen distortion and wide smoke
## ribbons cost too much with a dozen balls in the air on weak GPUs.
const OMITTED_LAYERS: PackedStringArray = ["Distortion", "Trail 02"]
## The asset's pale yellow rim vanishes on bright sand; shot trails burn a deeper orange.
const OUTLINE_LAYER := "Trail Outline"
const OUTLINE_COLOR := Color(0.93, 0.24, 0.02)
const OUTLINE_HOT_COLOR := Color(1.0, 0.5, 0.03)
const BALL_COLOR := Color(1.0, 0.5, 0.1)
const BALL_CORE := Color(1.0, 0.97, 0.8)
const HALO_COLOR := Color(1.0, 0.45, 0.08)
const HALO_SCALE := 2.0
const PULSE_RADIANS_PER_SECOND := 38.0
## A ball drawn from the barrel joins its real path over this distance.
const LEAD_FADE_UNITS := 2.5

static var _outline_material: ShaderMaterial
## Pellet materials are immutable: motion, size and pulse live on each node's transform.
static var _quad_materials: Dictionary[int, ShaderMaterial] = {}

var _size := 0.3
var _ball: MeshInstance3D
var _halo: MeshInstance3D
var _trail: ProjectileFireTrail
var _direction := Vector3.RIGHT
var _age := 0.0
var _start := Vector3.ZERO
var _lead := Vector3.ZERO


## `trail_width` and `trail_time` scale the fire trail scene's ribbons; 0 width means no trail.
## `lead` shifts the first drawn position from the simulated one, usually to the barrel.
static func create(
	parent: Node,
	at: Vector3,
	direction: Vector3,
	size: float,
	trail_width: float,
	trail_time: float,
	lead: Vector3 = Vector3.ZERO
) -> ShotgunPelletVisual:
	var visual := ShotgunPelletVisual.new()
	visual.name = "ShotgunPellet"
	# Placed every drawn frame by the owning attack.
	visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visual._size = size
	visual._start = at
	visual._lead = lead
	parent.add_child(visual)
	visual._halo = visual._make_quad(ShotgunFx.Shape.GLOW, ShotgunFx.Orient.BILLBOARD, HALO_COLOR)
	visual._ball = visual._make_quad(ShotgunFx.Shape.BALL, ShotgunFx.Orient.AXIS, BALL_COLOR)
	visual.place(at, direction)
	if trail_width > 0.0:
		visual._trail = make_trail(parent, at + lead, trail_width, trail_time)
	return visual


## A shotgun-coloured flame from the fire trail asset.
static func make_trail(
	parent: Node, at: Vector3, trail_width: float, trail_time: float
) -> ProjectileFireTrail:
	var trail := ProjectileFireTrail.new(
		TRAIL_SCENE, parent, at, trail_width, trail_time, OMITTED_LAYERS
	)
	if _outline_material == null:
		var source := trail.get_layer_material(OUTLINE_LAYER) as ShaderMaterial
		if source != null:
			_outline_material = source.duplicate() as ShaderMaterial
			_outline_material.set_shader_parameter("rim_color", OUTLINE_COLOR)
			_outline_material.set_shader_parameter("rim_color_hot", OUTLINE_HOT_COLOR)
	if _outline_material != null:
		trail.override_layer_material(OUTLINE_LAYER, _outline_material)
	return trail


func place(at: Vector3, direction: Vector3) -> void:
	var joined := smoothstep(0.0, LEAD_FADE_UNITS, _start.distance_to(at))
	global_position = at + _lead * (1.0 - joined)
	if not direction.is_zero_approx():
		_direction = direction.normalized()
	_apply_transforms()
	if _trail != null:
		_trail.follow(global_position)


func set_size(size: float) -> void:
	_size = size


func retire() -> void:
	if _trail != null:
		_trail.release(global_position)
		_trail = null
	queue_free()


func _process(delta: float) -> void:
	_age += delta
	_apply_transforms()


## Freed without `retire()` (scene change, cancelled attack): the trail must not linger.
func _exit_tree() -> void:
	if _trail != null:
		_trail.abandon()
		_trail = null


func _apply_transforms() -> void:
	var side := _direction.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(_direction).normalized()
	if is_instance_valid(_ball):
		_ball.global_transform = Transform3D(
			Basis(_direction * _size, up * _size, side), global_position
		)
	if is_instance_valid(_halo):
		var pulse := 1.0 + sin(_age * PULSE_RADIANS_PER_SECOND) * 0.12
		_halo.global_transform = Transform3D(
			Basis.from_scale(Vector3.ONE * _size * HALO_SCALE * pulse), global_position
		)


func _make_quad(shape: ShotgunFx.Shape, orient: ShotgunFx.Orient, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ShotgunFx.shared_quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _quad_materials.has(shape):
		var material := ShaderMaterial.new()
		material.shader = FX_SHADER
		material.set_shader_parameter("shape", shape)
		material.set_shader_parameter("orient", orient)
		material.set_shader_parameter("color", tint)
		material.set_shader_parameter("core_color", BALL_CORE)
		material.set_shader_parameter("brightness", 1.05)
		if shape == ShotgunFx.Shape.GLOW:
			material.set_shader_parameter("additive", 0.55)
			material.set_shader_parameter("opacity", 0.6)
		_quad_materials[shape] = material
	node.material_override = _quad_materials[shape]
	add_child(node)
	return node
