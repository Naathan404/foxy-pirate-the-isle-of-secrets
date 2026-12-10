class_name FireflySwarm
extends MultiMeshInstance3D
## Ambient fireflies hovering around this node that scatter outward while Foxy is close,
## then drift back once Foxy leaves.
##
## The whole cluster is one MultiMesh draw. It only updates while on screen, so idle clusters
## elsewhere in the room cost nothing.

const PLAYER_GROUP := &"player"
## Vertical wobble of each firefly while hovering.
const BOB_HEIGHT_METERS := 0.22
const BOB_SPEED_RADIANS_PER_SECOND := 1.3
## Fireflies keep a little motion while scattered so they do not freeze in place.
const SCATTER_WOBBLE_METERS := 0.35
const BLINK_MIN := 0.25
const SCATTER_BRIGHTNESS_BOOST := 0.4

@export_range(1, 32) var firefly_count: int = 12
@export_range(0.2, 4.0, 0.05, "suffix:m") var hover_radius_meters: float = 1.1
@export_range(0.0, 3.0, 0.05, "suffix:m") var hover_height_meters: float = 0.9
@export_range(0.0, 2.0, 0.05, "suffix:m") var hover_height_range_meters: float = 0.7
@export_range(0.5, 10.0, 0.1, "suffix:m") var trigger_radius_meters: float = 3.4
@export_range(0.5, 12.0, 0.1, "suffix:m") var scatter_radius_meters: float = 4.8
@export_range(0.0, 3.0, 0.05, "suffix:m") var scatter_rise_meters: float = 1.1
## How fast the cluster spreads out when Foxy arrives (share of the full spread per second).
@export_range(0.1, 10.0, 0.1, "suffix:1/s") var scatter_rate: float = 2.4
## How fast it gathers again after Foxy leaves.
@export_range(0.05, 5.0, 0.05, "suffix:1/s") var settle_rate: float = 0.35
@export_range(0.0, 3.0, 0.05, "suffix:rad/s") var drift_speed: float = 0.5
@export var glow_color := Color(1.5, 1.85, 0.7, 1.0)
@export var random_seed: int = 0

var _player: Node3D
var _scatter := 0.0
var _time := 0.0
var _phases := PackedFloat32Array()
var _speeds := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _radii := PackedFloat32Array()
var _directions := PackedVector3Array()

@onready var _visibility: VisibleOnScreenNotifier3D = $VisibilityNotifier


func _ready() -> void:
	_build_fireflies()
	var reach := scatter_radius_meters + SCATTER_WOBBLE_METERS
	var top := hover_height_meters + hover_height_range_meters + scatter_rise_meters + 0.5
	var bounds := AABB(Vector3(-reach, 0.0, -reach), Vector3(reach * 2.0, top, reach * 2.0))
	custom_aabb = bounds
	_visibility.aabb = bounds
	_visibility.screen_entered.connect(set_process.bind(true))
	_visibility.screen_exited.connect(set_process.bind(false))
	_update_instances()
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	var target := 1.0 if _is_player_near() else 0.0
	var rate := scatter_rate if target > _scatter else settle_rate
	_scatter = move_toward(_scatter, target, rate * delta)
	_update_instances()


func _build_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed if random_seed != 0 else hash(global_position)
	multimesh = multimesh.duplicate() as MultiMesh
	multimesh.instance_count = firefly_count
	for index in firefly_count:
		_phases.append(rng.randf() * TAU)
		_speeds.append(rng.randf_range(0.6, 1.4))
		_heights.append(rng.randf())
		_radii.append(rng.randf_range(0.35, 1.0))
		var angle := (float(index) + rng.randf() * 0.6) / float(firefly_count) * TAU
		_directions.append(Vector3(cos(angle), 0.0, sin(angle)))


func _is_player_near() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
		if _player == null:
			return false
	var offset := _player.global_position - global_position
	offset.y = 0.0
	return offset.length() <= trigger_radius_meters


func _update_instances() -> void:
	var spread := smoothstep(0.0, 1.0, _scatter)
	for index in firefly_count:
		var phase := _phases[index]
		var speed := _speeds[index]
		var drift := phase + _time * drift_speed * speed
		var radius := hover_radius_meters * _radii[index]
		var height := hover_height_meters + _heights[index] * hover_height_range_meters
		var bob := sin(_time * BOB_SPEED_RADIANS_PER_SECOND * speed + phase) * BOB_HEIGHT_METERS
		var hover := Vector3(cos(drift) * radius, height + bob, sin(drift * 1.3) * radius * 0.8)
		var wobble := Vector3(sin(drift * 2.1), 0.0, cos(drift * 1.7)) * SCATTER_WOBBLE_METERS
		var scattered := (
			_directions[index] * scatter_radius_meters * (0.55 + 0.45 * _radii[index])
			+ Vector3(0.0, height + scatter_rise_meters * _heights[index] + bob, 0.0)
			+ wobble
		)
		var position_local := hover.lerp(scattered, spread)
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, position_local))
		var pulse := 0.5 + 0.5 * sin(_time * (1.2 + speed) + phase * 2.0)
		var brightness := BLINK_MIN + (1.0 - BLINK_MIN) * pulse * pulse
		brightness *= 1.0 + SCATTER_BRIGHTNESS_BOOST * spread
		multimesh.set_instance_color(
			index,
			Color(
				glow_color.r * brightness, glow_color.g * brightness, glow_color.b * brightness, 1.0
			)
		)
