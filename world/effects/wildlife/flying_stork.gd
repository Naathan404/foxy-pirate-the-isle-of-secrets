class_name FlyingStork
extends Node3D
## One stork crossing the sky in a straight line, with a soft shadow on the ground below so its
## height reads under the tilted camera. Frees itself at the end of its path.

const FLY_CLIP := "fly"
const FLAP_TIME_SCALE := Vector2(0.85, 1.1)
const BOB_METERS := 0.18
const BOB_RADIANS_PER_SECOND := 2.4
## Middle of the artwork relative to the skeleton root, in Spine units.
const ART_CENTER := Vector2(-275.0, -110.0)
const SHADOW_SIZE_METERS := Vector2(1.7, 0.7)
const SHADOW_OPACITY := 0.22
const SHADOW_LIFT_METERS := 0.04

static var _shadow_mesh: QuadMesh

var _spine: Node3D
var _shadow: MeshInstance3D
var _velocity := Vector3.ZERO
var _travel_left := 0.0
var _altitude := 0.0
var _floor_y := 0.0
var _bob_phase := 0.0
var _size := 1.0
var _facing_left := true
var _pixel_size := 0.0


## Flies from the node's position along `velocity` until it has covered `distance_meters`.
func setup(
	skeleton_data: Resource,
	pixel_size: float,
	size: float,
	velocity: Vector3,
	distance_meters: float,
	floor_y: float
) -> void:
	_pixel_size = pixel_size
	_size = size
	_velocity = velocity
	_travel_left = distance_meters
	_floor_y = floor_y
	_altitude = position.y
	_bob_phase = randf() * TAU
	var camera := get_viewport().get_camera_3d()
	# The artwork is drawn facing left.
	_facing_left = camera == null or velocity.dot(camera.global_basis.x) < 0.0

	_spine = ClassDB.instantiate("SpineSprite3D") as Node3D
	_spine.set("skeleton_data_res", skeleton_data)
	_spine.set("pixel_size", pixel_size)
	_spine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spine)
	var entry: Variant = _spine.get_animation_state().set_animation(FLY_CLIP, true, 0)
	entry.set_time_scale(randf_range(FLAP_TIME_SCALE.x, FLAP_TIME_SCALE.y))
	entry.set_track_time(randf())

	_shadow = MeshInstance3D.new()
	_shadow.mesh = _get_shadow_mesh()
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.top_level = true
	_shadow.scale = Vector3.ONE * size
	_shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_shadow)
	_place()


## A still stork and its shadow, for the loading screen to draw once so the skeleton, its
## textures and the shadow material are ready before the first flock crosses the sky.
static func build_warmup_visuals(skeleton_data: Resource, pixel_size: float) -> Node3D:
	var root := Node3D.new()
	var spine := ClassDB.instantiate("SpineSprite3D") as Node3D
	spine.set("skeleton_data_res", skeleton_data)
	spine.set("pixel_size", pixel_size)
	root.add_child(spine)
	var shadow := MeshInstance3D.new()
	shadow.mesh = _get_shadow_mesh()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shadow)
	return root


func _process(delta: float) -> void:
	position += _velocity * delta
	_travel_left -= _velocity.length() * delta
	_bob_phase += BOB_RADIANS_PER_SECOND * delta
	position.y = _altitude + sin(_bob_phase) * BOB_METERS
	_place()
	if _travel_left <= 0.0:
		queue_free()


func _place() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var facing := camera.global_basis.orthonormalized()
		var mirror := 1.0 if _facing_left else -1.0
		var basis_now := facing * Basis.from_scale(Vector3(mirror * _size, _size, _size))
		var center := Vector3(ART_CENTER.x, -ART_CENTER.y, 0.0) * _pixel_size
		_spine.global_transform = Transform3D(basis_now, global_position - basis_now * center)
	_shadow.global_position = Vector3(
		global_position.x, _floor_y + SHADOW_LIFT_METERS, global_position.z
	)


static func _get_shadow_mesh() -> QuadMesh:
	if _shadow_mesh != null:
		return _shadow_mesh
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, SHADOW_OPACITY))
	gradient.set_color(1, Color(0, 0, 0, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	_shadow_mesh = QuadMesh.new()
	_shadow_mesh.size = SHADOW_SIZE_METERS
	_shadow_mesh.orientation = PlaneMesh.FACE_Y
	_shadow_mesh.material = material
	return _shadow_mesh
