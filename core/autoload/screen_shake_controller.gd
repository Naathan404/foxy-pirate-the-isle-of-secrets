extends Node

## Rung Camera3D theo thời gian thực, độc lập với hitstop và chuyển động của nhân vật.
@export_range(0.0, 20.0, 0.5) var maximum_pixels: float = 14.0
@export_range(0.01, 1.0, 0.01) var maximum_duration: float = 0.3
@export_range(1.0, 60.0, 1.0) var frequency: float = 35.0
## Nhân biên độ rung hiển thị của mọi yêu cầu. Rung mạnh mỗi đòn (dao 9,5 px) làm khung hình
## trông như giật; giá trị yêu cầu giữ nguyên để các hệ thống vẫn so sánh lực rung như cũ.
@export_range(0.0, 2.0, 0.05) var intensity_scale: float = 0.6
## Dùng khi camera không có cha Node3D làm mốc quy đổi pixel sang khoảng cách thế giới.
@export_range(0.1, 100.0, 0.1) var fallback_depth: float = 28.0
## Share of a directed request spent kicking along the hit; the rest stays random jitter.
@export_range(0.0, 1.0, 0.05) var kick_share: float = 0.7
## Back-and-forth swings per second of a directed kick.
@export_range(1.0, 30.0, 0.5, "suffix:Hz") var kick_frequency: float = 11.0

var _camera: Camera3D
var _base_offset: Vector2
var _strength: float = 0.0
var _duration: float = 0.0
var _end_at_usec: int = 0
## Screen-plane direction of the current kick; zero shakes randomly.
var _kick := Vector2.ZERO
var _kick_started_usec: int = 0
var _noise := FastNoiseLite.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_noise.frequency = 1.0
	_noise.seed = randi()
	set_process(false)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var active_camera := get_viewport().get_camera_3d()
	if get_tree().paused or now >= _end_at_usec or not is_instance_valid(active_camera):
		cancel()
		return
	_bind_camera(active_camera)
	_apply_shake(now)


func _apply_shake(now: int) -> void:
	var phase := float(now) / 1000000.0 * frequency
	var jitter := Vector2(_noise.get_noise_2d(phase, 17.0), _noise.get_noise_2d(53.0, phase))
	# Noise chooses direction; the envelope sets the requested pixel amplitude.
	# Raw simplex magnitudes made small melee requests nearly invisible.
	jitter = jitter.normalized() if not jitter.is_zero_approx() else Vector2.RIGHT
	if not _kick.is_zero_approx():
		var swing := float(now - _kick_started_usec) / 1000000.0 * kick_frequency * TAU
		jitter = jitter * (1.0 - kick_share) + _kick * cos(swing) * kick_share
	var displacement := jitter * _current_strength(now) * intensity_scale * _world_units_per_pixel()
	displacement *= float(get_node("/root/GameSettings").camera_shake_scale)
	# Chỉ đổi offset dựng hình; camera vẫn theo cha Foxy, HUD CanvasLayer không bị rung.
	_camera.h_offset = _base_offset.x + displacement.x
	_camera.v_offset = _base_offset.y + displacement.y


func _exit_tree() -> void:
	cancel()


## A world `direction` makes the camera punch that way first.
func request(
	pixels: float = 3.0, duration: float = 0.14, direction: Vector3 = Vector3.ZERO
) -> void:
	if pixels <= 0.0 or duration <= 0.0 or get_tree().paused:
		return
	var active_camera := get_viewport().get_camera_3d()
	if not is_instance_valid(active_camera):
		return
	_bind_camera(active_camera)
	var now := Time.get_ticks_usec()
	var remaining := maxf(float(_end_at_usec - now) / 1000000.0, 0.0)
	# Lấy lực mạnh hơn thay vì cộng dồn để nhiều mục tiêu không làm rung quá mức.
	_strength = minf(maxf(_current_strength(now), pixels), maximum_pixels)
	_duration = maxf(remaining, minf(duration, maximum_duration))
	_end_at_usec = now + int(_duration * 1000000.0)
	var view := active_camera.global_basis
	_kick = Vector2(direction.dot(view.x), direction.dot(view.y)).normalized()
	_kick_started_usec = now
	# Apply on impact rather than waiting for the next idle frame.
	_apply_shake(now)
	set_process(true)


func cancel() -> void:
	_restore_camera()
	_camera = null
	_strength = 0.0
	_duration = 0.0
	_end_at_usec = 0
	_kick = Vector2.ZERO
	set_process(false)


func _current_strength(now: int) -> float:
	if _duration <= 0.0:
		return 0.0
	var remaining := float(_end_at_usec - now) / 1000000.0
	var weight := clampf(remaining / _duration, 0.0, 1.0)
	return _strength * weight * weight


func _bind_camera(camera: Camera3D) -> void:
	if camera == _camera:
		return
	# Đổi scene/camera giữa lúc rung phải trả offset của camera cũ về đúng giá trị gốc.
	_restore_camera()
	_camera = camera
	_base_offset = Vector2(camera.h_offset, camera.v_offset)


func _restore_camera() -> void:
	if is_instance_valid(_camera):
		_camera.h_offset = _base_offset.x
		_camera.v_offset = _base_offset.y


func _world_units_per_pixel() -> float:
	var depth := fallback_depth
	var anchor := _camera.get_parent() as Node3D
	if is_instance_valid(anchor):
		depth = maxf(-_camera.to_local(anchor.global_position).z, _camera.near + 0.01)
	var center := _camera.get_viewport().get_visible_rect().size * 0.5
	# project_position hỗ trợ cả camera perspective và orthogonal.
	var origin := _camera.project_position(center, depth)
	return origin.distance_to(_camera.project_position(center + Vector2.DOWN, depth))
