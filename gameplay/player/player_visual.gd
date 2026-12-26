# gdlint: disable=max-public-methods
# Presentation entrypoints that states and effects call on Foxy's art.
class_name PlayerVisual
extends Node3D

signal animation_finished(animation_name: StringName)
## A performance played to its end or was cut short by another action.
signal performance_ended

## Foxy lifts her cupped hands until light bursts from them, 2.07 s in.
const RECEIVE_CLIPS: Array[StringName] = [&"G1_Pickup"]
const ATTACK_RELEASE_POSE: float = 0.5
const ATTACK_RECOVERY_POSE: float = 0.75
## Gameplay clips during which Foxy holds the equipped weapon.
const HELD_WEAPON_ACTIONS: Array[StringName] = [
	&"attack_bow",
	&"harpoon/thrust",
	&"harpoon/pierce",
]
## The staff shares the dagger's gameplay clip.
const STAFF_ACTION: StringName = &"attack_dagger"
const STAFF_WEAPON_ID: StringName = &"meteor_staff"

@export var sprite: Sprite3D
@export var animation_player: AnimationPlayer
@export var charm_cast_animator: CharmCastAnimator
@export_range(0.25, 3.0, 0.05) var run_animation_speed: float = 1.2
## Optional sprites for actions that use another sheet/layout, keyed by animation prefix.
@export var action_sprite_paths: Dictionary[StringName, NodePath] = {}

var _action: StringName = &""
var _facing: Vector3 = Vector3.BACK
var _last_facing_left: bool = true
var _idle_after_up_run: bool = false
var _screen_facing: Vector3 = Vector3.BACK
var _camera: Camera3D
# Lưu tốc độ ban đầu để trả lại sau khi đánh
var _base_animation_speed: float = 1.0
# Bằng 0 thì animation chạy với tốc độ bình thường
var _fitted_duration: float = 0.0
var _held_progress: float = -1.0
var _active_sprite: Sprite3D
var _action_sprites: Dictionary[StringName, Sprite3D] = {}
var _attack_weapon_id: StringName = &""
var _attack_action: StringName = &"normal"
var _art_scales: Dictionary[Node3D, Vector3] = {}
var _art_height_projection := -1.0

@onready var _idle_preview: Node = get_node_or_null("SpineIdlePreview")


func _ready() -> void:
	_active_sprite = sprite
	if is_instance_valid(charm_cast_animator):
		charm_cast_animator.finished.connect(_on_charm_cast_finished)
	if is_instance_valid(_idle_preview):
		_idle_preview.configure_reference(sprite, animation_player)
		_idle_preview.cast_animator = charm_cast_animator
		_idle_preview.set_run_playback_speed(run_animation_speed)
		_idle_preview.performance_finished.connect(_on_performance_finished)
	for prefix: StringName in action_sprite_paths:
		var action_sprite := get_node_or_null(action_sprite_paths[prefix]) as Sprite3D
		if action_sprite == null:
			push_error("PlayerVisual: missing sprite for action " + String(prefix))
			continue
		action_sprite.visible = false
		_action_sprites[prefix] = action_sprite
	if is_instance_valid(animation_player):
		_base_animation_speed = animation_player.speed_scale
		animation_player.animation_finished.connect(_on_animation_finished)


func _process(_delta: float) -> void:
	_face_sprites_to_camera()
	if get_node("/root/HitstopController").is_frozen(get_parent()):
		return
	# Camera đổi góc thì sprite cũng đổi hướng theo
	if not _action.is_empty():
		_update_directional_animation()
	_update_charm_cast()


## A detached copy of Foxy's art and animations, as authored: no cast art, no runtime effects,
## and none of the bending this one has picked up from the camera.
func duplicate_art() -> PlayerVisual:
	var copy := duplicate(DUPLICATE_SCRIPTS | DUPLICATE_GROUPS) as PlayerVisual
	copy.transform = Transform3D.IDENTITY
	copy.visible = true
	copy.charm_cast_animator = null
	var kept: Array[NodePath] = [NodePath("SpineIdlePreview"), get_path_to(sprite)]
	kept.append(get_path_to(animation_player))
	kept.append_array(action_sprite_paths.values())
	for child: Node in copy.get_children():
		if not NodePath(child.name) in kept:
			copy.remove_child(child)
			child.free()
	for path: NodePath in kept:
		var art := get_node_or_null(path) as Node3D
		if art != null and _art_scales.has(art):
			var twin := copy.get_node(path) as Node3D
			twin.basis = Basis.from_scale(_art_scales[art])
	var preview := copy.get_node_or_null("SpineIdlePreview") as Node3D
	if preview != null:
		# The Spine node and weapon art were built at run time; the copy builds its own.
		for child: Node in preview.get_children():
			preview.remove_child(child)
			child.free()
		preview.transform = _idle_preview.authored_transform
	return copy


func set_ghost_tint(color: Color) -> void:
	if is_instance_valid(_idle_preview):
		_idle_preview.set_ghost_tint(color)
	elif is_instance_valid(sprite):
		sprite.modulate = color


## The node drawing Foxy, for recoil.
func get_art_node() -> Node3D:
	return _idle_preview as Node3D if is_instance_valid(_idle_preview) else sprite


func set_attack_weapon_id(weapon_id: StringName, attack_action: StringName = &"normal") -> void:
	_attack_weapon_id = weapon_id
	_attack_action = attack_action


## World position of the held weapon's business end; null while Foxy holds none.
func get_weapon_tip_position() -> Variant:
	if not is_instance_valid(_idle_preview):
		return null
	return _idle_preview.get_weapon_tip_position()


## Afterimage of the held weapon for dashing attacks, or null while none is drawn.
func create_weapon_ghost(tint: Color) -> Sprite3D:
	if not is_instance_valid(_idle_preview):
		return null
	return _idle_preview.create_weapon_ghost(tint)


## Turns Foxy during an attack that travels, without restarting its animation.
func turn_attack_to(direction: Vector3) -> void:
	if not direction.is_zero_approx():
		_facing = direction


func play_charm_cast(
	charm_id: StringName,
	phase: StringName,
	direction: Vector3,
	duration_seconds: float = 0.0,
	continue_only: bool = false
) -> void:
	if not is_instance_valid(charm_cast_animator):
		return
	if continue_only and not charm_cast_animator.is_playing_charm(charm_id):
		return
	if charm_cast_animator.play(charm_id, phase, direction, duration_seconds):
		stop_performance()
		_update_charm_cast()


func stop_charm_cast(charm_id: StringName = &"") -> void:
	if is_instance_valid(charm_cast_animator):
		charm_cast_animator.stop(charm_id)


## Acts out Spine clips on top of the idle action. Any other action, a cast or `stop_performance`
## ends it. `loop_from` repeats the list from that index; `hold_last` freezes on its last frame.
func play_performance(
	clips: Array[StringName], loop_from: int = -1, hold_last: bool = false
) -> bool:
	if not is_instance_valid(_idle_preview):
		return false
	stop_charm_cast()
	stop_performance()
	return _idle_preview.start_performance(clips, loop_from, hold_last, sprite, _active_sprite)


## For the reveal of a found treasure; keeps time while the reveal pauses the game.
func play_receive(delay_seconds: float = 0.0) -> void:
	if delay_seconds > 0.0:
		await get_tree().create_timer(delay_seconds, true, false, true).timeout
	play_performance(RECEIVE_CLIPS)


func stop_performance() -> void:
	if not is_performing():
		return
	_idle_preview.stop_performance()
	performance_ended.emit()


func is_performing() -> bool:
	return is_instance_valid(_idle_preview) and _idle_preview.performing


## False in builds without the Spine runtime, which keep the sprite sheet.
func can_perform() -> bool:
	return is_instance_valid(_idle_preview) and _idle_preview.playable


func fit_hit_duration(duration: float) -> void:
	if is_instance_valid(_idle_preview):
		_idle_preview.hit_duration = duration


func _on_performance_finished() -> void:
	performance_ended.emit()
	if not _action.is_empty():
		_update_directional_animation()


## A cast owns Foxy's art: idle and run keep their gameplay clips going underneath it.
func _update_charm_cast() -> bool:
	if not is_instance_valid(charm_cast_animator) or not charm_cast_animator.is_playing():
		return false
	if not is_instance_valid(_idle_preview):
		return false
	var screen_direction := _to_screen_direction(charm_cast_animator.direction)
	return _idle_preview.sync_cast(sprite, _active_sprite, screen_direction)


func _on_charm_cast_finished() -> void:
	if not _action.is_empty():
		_update_directional_animation()


func _face_sprites_to_camera() -> void:
	var active_camera := _camera
	if not is_instance_valid(active_camera):
		active_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(active_camera):
		return
	var art_basis := get_camera_art_basis(active_camera)
	if is_instance_valid(sprite):
		_face_art_node(sprite, art_basis)
	for action_sprite: Sprite3D in _action_sprites.values():
		if is_instance_valid(action_sprite):
			_face_art_node(action_sprite, art_basis)
	if is_instance_valid(_idle_preview):
		_idle_preview.face_camera_art(art_basis, active_camera)


## Screen-parallel artwork keeps its shape at camera bounds. Work in actor space
## so Visual's hit recoil, squash and dizzy tilt still affect the artwork.
func get_camera_art_basis(active_camera: Camera3D) -> Basis:
	var actor := get_parent() as Node3D
	var camera_basis := actor.global_basis.orthonormalized().inverse() * active_camera.global_basis
	if _art_height_projection < 0.0:
		# Keep the original upright art's central projected height, without edge shear.
		_art_height_projection = absf(camera_basis.y.normalized().dot(Vector3.UP))
	return (
		camera_basis.orthonormalized() * Basis.from_scale(Vector3(1.0, _art_height_projection, 1.0))
	)


## Stable artwork foot anchor, shared by scenery probes and ground contact effects.
func get_foot_world_position() -> Vector3:
	var foot_height := 0.0
	if is_instance_valid(_idle_preview):
		foot_height = _idle_preview.get_reference_body_metrics().y
	return global_transform * Vector3(0.0, foot_height, 0.0)


## Stable upper-body samples; low grass over the feet does not fade whole scenery.
func get_occlusion_probes(active_camera: Camera3D) -> PackedVector3Array:
	var metrics := Vector2(2.0, 0.0)
	if is_instance_valid(_idle_preview):
		metrics = _idle_preview.get_reference_body_metrics()
	var foot := get_foot_world_position()
	var art_basis := global_basis * get_camera_art_basis(active_camera)
	var height := art_basis.y * metrics.x
	var shoulder := art_basis.x * metrics.x * 0.18
	return PackedVector3Array(
		[
			foot + height * 0.85,
			foot + height * 0.55,
			foot + height * 0.65 - shoulder,
			foot + height * 0.65 + shoulder,
		]
	)


func _face_art_node(art: Node3D, art_basis: Basis) -> void:
	if not _art_scales.has(art):
		_art_scales[art] = art.scale
	art.basis = art_basis * Basis.from_scale(_art_scales[art])


# Mỗi hành động cần đủ 3 animation: down, up và side
func has_directional_animation(action: StringName) -> bool:
	if not is_instance_valid(animation_player):
		return false
	for suffix in ["down", "up", "side"]:
		if not animation_player.has_animation(String(action) + "_" + suffix):
			return false
	return true


func has_attack_animation(action: StringName) -> bool:
	if not has_directional_animation(action) or animation_player.speed_scale <= 0.0:
		return false
	for suffix in ["down", "up", "side"]:
		var animation := animation_player.get_animation(String(action) + "_" + suffix)
		# Đòn đánh phải có nội dung và không được lặp
		if animation.loop_mode != Animation.LOOP_NONE:
			return false
		if animation.length <= 0.0:
			return false
		if animation.get_track_count() == 0:
			return false
	return true


func play_animation(animation_name: StringName, restart: bool = false) -> bool:
	stop_charm_cast()
	stop_performance()
	# Phát theo tên cụ thể thì không tự đổi hướng nữa
	_action = &""
	_idle_after_up_run = false
	return _play(animation_name, restart)


func set_dagger_combo_index(index: int) -> void:
	if is_instance_valid(_idle_preview):
		_idle_preview.set_dagger_combo_index(index)


## The harpoon plays a different clip for each kind of strike. `reach_scale` is the forged reach
## against the weapon's own.
func set_combo_step(step: MeleeComboStep, reach_scale: float = 1.0) -> void:
	if is_instance_valid(_idle_preview):
		_idle_preview.set_combo_step(step, reach_scale)


func set_attack_spine_override(animation_name: String, skin_name: String = "") -> void:
	if is_instance_valid(_idle_preview):
		_idle_preview.set_attack_spine_override(animation_name, skin_name)


## A paused cinematic can keep only the visual animation running independently.
func play_cinematic_idle_down(camera: Camera3D) -> void:
	stop_charm_cast()
	reset_animation_speed()
	_idle_after_up_run = false
	play_directional(&"idle", Vector3.BACK, camera, true)


func play_directional(
	action: StringName, facing: Vector3, camera: Camera3D = null, restart: bool = false
) -> bool:
	# A newly requested combat action wins; idle/run continue underneath a short cast.
	if action not in [&"idle", &"run"] and (action != _action or restart):
		stop_charm_cast()
	elif action == &"run" and is_instance_valid(charm_cast_animator):
		if charm_cast_animator.can_yield_to_movement():
			stop_charm_cast()
	if action != _action or restart:
		stop_performance()
	_action = action
	if action != &"run" and action != &"idle":
		_idle_after_up_run = false
	# Đứng yên thì giữ hướng nhìn cũ
	if not facing.is_zero_approx():
		_facing = facing
	_camera = camera
	return _update_directional_animation(restart)


# Cho animation chạy vừa thời gian đòn đánh sau khi tính tốc độ vũ khí
func fit_animation_duration(duration: float) -> bool:
	if not is_instance_valid(animation_player):
		return false
	if not is_finite(duration) or duration <= 0.0:
		return false
	var animation_name := animation_player.assigned_animation
	if not animation_player.has_animation(animation_name):
		return false
	var animation := animation_player.get_animation(animation_name)
	if animation.length <= 0.0:
		return false
	_fitted_duration = duration
	_update_animation_speed()
	if is_instance_valid(_idle_preview):
		_idle_preview.fit_attack_duration(duration)
	return true


func fit_dash_duration(duration: float) -> void:
	if not is_finite(duration) or duration <= 0.0:
		return
	_fitted_duration = duration
	_update_animation_speed()
	if is_instance_valid(_idle_preview):
		_idle_preview.dash_duration = duration


## Hold a drawn pose while gameplay owns the charge timer; safe across direction changes.
func hold_animation_pose(progress: float) -> void:
	_held_progress = clampf(progress, 0.0, 1.0)
	if is_instance_valid(_idle_preview):
		_idle_preview.set_weapon_attack_progress(_held_progress)
	var animation := animation_player.get_animation(animation_player.assigned_animation)
	animation_player.seek(animation.length * _held_progress, true)
	animation_player.pause()


## Phase-driven projectile animation keeps release/recovery aligned with forged timings.
func pose_attack_phase(phase: StringName, progress: float) -> void:
	var fraction := clampf(progress, 0.0, 1.0)
	var pose: float
	match phase:
		&"aim":
			# Stop just before the release frame while the input is still held.
			pose = lerpf(0.0, ATTACK_RELEASE_POSE - 0.0001, fraction)
		&"windup":
			pose = lerpf(0.0, ATTACK_RELEASE_POSE, fraction)
		&"active":
			pose = lerpf(ATTACK_RELEASE_POSE, ATTACK_RECOVERY_POSE, fraction)
		&"recovery":
			pose = lerpf(ATTACK_RECOVERY_POSE, 0.9999, fraction)
		_:
			return
	hold_animation_pose(pose)


## Play just the release/recovery portion without changing shared animation resources.
func play_animation_from(progress: float, remaining_seconds: float) -> bool:
	_held_progress = -1.0
	var start := clampf(progress, 0.0, 0.99)
	if not fit_animation_duration(remaining_seconds / (1.0 - start)):
		return false
	var animation := animation_player.get_animation(animation_player.assigned_animation)
	animation_player.seek(animation.length * start, true)
	return true


# Trả tốc độ cũ để idle, run không bị ảnh hưởng bởi tốc độ đánh
func reset_animation_speed() -> void:
	_fitted_duration = 0.0
	_held_progress = -1.0
	if is_instance_valid(animation_player):
		_update_animation_speed()
	if is_instance_valid(_idle_preview):
		_idle_preview.reset_attack_speed()
		_idle_preview.dash_duration = 0.0


## Full duration at the current playback speed; zero when no clip is assigned.
func get_current_animation_duration() -> float:
	if not is_instance_valid(animation_player):
		return 0.0
	var animation_name := animation_player.assigned_animation
	if not animation_player.has_animation(animation_name):
		return 0.0
	var animation := animation_player.get_animation(animation_name)
	return animation.length / maxf(absf(animation_player.speed_scale), 0.01)


func _update_directional_animation(restart: bool = false) -> bool:
	var screen_direction := _get_screen_direction()
	_screen_facing = screen_direction
	if absf(screen_direction.x) > 0.01:
		_last_facing_left = screen_direction.x < 0.0
	var suffix := "down"
	if absf(screen_direction.x) > absf(screen_direction.z):
		suffix = "side"
	elif screen_direction.z < 0.0:
		suffix = "up"
	if _action == &"attack_dagger" or _action == &"attack_bow":
		# Attack aim stays in world space; only the character pose faces sideways.
		suffix = "side"
	if _action == &"run":
		_idle_after_up_run = suffix == "up"
	elif _action == &"idle":
		# Only an upward run leaves Foxy facing away when stopping.
		suffix = "up" if _idle_after_up_run else "down"

	var animation_name := String(_action) + "_" + suffix
	if not _play(animation_name, restart):
		return false

	# The baked body shares the Spine rig's facing, including its three-quarter idle.
	if is_instance_valid(_active_sprite):
		_active_sprite.flip_h = _last_facing_left and (_active_sprite == sprite or suffix == "side")
	return true


# Đổi hướng thế giới sang hướng nhìn trên màn hình
func _get_screen_direction() -> Vector3:
	return _to_screen_direction(_facing)


func _to_screen_direction(world_direction: Vector3) -> Vector3:
	var active_camera := _camera
	if not is_instance_valid(active_camera):
		active_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(active_camera):
		return world_direction

	var camera_right := active_camera.global_basis.x
	var camera_back := active_camera.global_basis.z
	camera_right.y = 0.0
	camera_back.y = 0.0

	var screen_direction := Vector3.ZERO
	screen_direction.x = world_direction.dot(camera_right.normalized())
	screen_direction.z = world_direction.dot(camera_back.normalized())
	return screen_direction


func _play(animation_name: StringName, restart: bool) -> bool:
	if not is_instance_valid(animation_player):
		return false
	if not animation_player.has_animation(animation_name):
		return false
	_select_action_sprite(animation_name)
	if is_instance_valid(_idle_preview) and not is_performing() and not _update_charm_cast():
		_idle_preview.set_weapon_attack(
			_attack_weapon_id, _attack_action == &"secondary", _holds_weapon(), restart, _facing
		)
		_idle_preview.sync_animation(
			animation_name,
			sprite,
			_active_sprite,
			_camera,
			_last_facing_left,
			_screen_facing,
			restart
		)

	# Không phát lại cùng animation mỗi frame, kể cả khi nó đã chạy xong
	if animation_player.assigned_animation == animation_name and not restart:
		return true

	var was_playing := animation_player.is_playing()
	var progress: float = -1.0
	if not restart and _fitted_duration > 0.0:
		progress = _get_animation_progress()

	if restart:
		animation_player.stop()
	animation_player.play(animation_name)
	_update_animation_speed()
	if _held_progress >= 0.0:
		var held_animation := animation_player.get_animation(animation_name)
		animation_player.seek(held_animation.length * _held_progress, true)
		animation_player.pause()
		return true

	# Đổi hướng giữa đòn thì tiếp tục ở cùng phần trăm thời gian
	if progress >= 0.0:
		var animation := animation_player.get_animation(animation_name)
		animation_player.seek(animation.length * progress, true)
		if not was_playing:
			animation_player.pause()
	return true


func _holds_weapon() -> bool:
	if _action == STAFF_ACTION:
		return _attack_weapon_id == STAFF_WEAPON_ID
	return _action in HELD_WEAPON_ACTIONS


func _select_action_sprite(animation_name: StringName) -> void:
	var selected := sprite
	for prefix: StringName in _action_sprites:
		if String(animation_name).begins_with(String(prefix) + "_"):
			if is_instance_valid(_action_sprites[prefix]):
				selected = _action_sprites[prefix]
			break
	if _active_sprite == selected:
		return
	if is_instance_valid(sprite):
		sprite.visible = sprite == selected
	for candidate: Sprite3D in _action_sprites.values():
		if is_instance_valid(candidate):
			candidate.visible = candidate == selected
	_active_sprite = selected


# Trả tiến độ từ 0 đến 1, hoặc -1 nếu chưa có animation hợp lệ
func _get_animation_progress() -> float:
	var animation_name := animation_player.assigned_animation
	if not animation_player.has_animation(animation_name):
		return -1.0
	var animation := animation_player.get_animation(animation_name)
	if animation.length <= 0.0:
		return -1.0

	var elapsed := animation_player.current_animation_position
	return clampf(elapsed / animation.length, 0.0, 1.0)


func _update_animation_speed() -> void:
	if _fitted_duration <= 0.0:
		animation_player.speed_scale = (
			_base_animation_speed * run_animation_speed
			if String(animation_player.assigned_animation).begins_with("run_")
			else _base_animation_speed
		)
		return
	var animation := animation_player.get_animation(animation_player.assigned_animation)
	animation_player.speed_scale = animation.length / _fitted_duration


func _on_animation_finished(animation_name: StringName) -> void:
	animation_finished.emit(animation_name)
