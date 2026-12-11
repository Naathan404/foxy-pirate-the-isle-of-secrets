# gdlint: disable=max-public-methods
# Presentation entrypoints that states and effects call on Foxy's art.
class_name PlayerVisual
extends Node3D

signal animation_finished(animation_name: StringName)

const ATTACK_RELEASE_POSE: float = 0.5
const ATTACK_RECOVERY_POSE: float = 0.75
const BOW_SHEET: Texture2D = preload("res://assets/sprites/foxy/weapon_casts/bow.png")
const HARPOON_SHEET: Texture2D = preload("res://assets/sprites/foxy/weapon_casts/harpoon.png")
const METEOR_SHEET: Texture2D = preload("res://assets/sprites/foxy/weapon_casts/meteor_staff.png")
const BOW_SKILL_SHEET: Texture2D = preload(
	"res://assets/sprites/foxy/weapon_casts/bow_stormstring.png"
)
const HARPOON_SKILL_SHEET: Texture2D = preload(
	"res://assets/sprites/foxy/weapon_casts/harpoon_lightning_pierce.png"
)
const METEOR_SKILL_SHEET: Texture2D = preload(
	"res://assets/sprites/foxy/weapon_casts/meteor_staff_skill.png"
)
const SHOTGUN_SHEET: Texture2D = preload("res://assets/sprites/foxy/weapon_casts/shotgun.png")
const SHOTGUN_SKILL_SHEET: Texture2D = preload(
	"res://assets/sprites/foxy/weapon_casts/shotgun_skill.png"
)
const WEAPON_BODY_HEIGHT_FRACTION: float = 0.52
const WEAPON_FOOT_ANCHOR: Vector2 = Vector2(0.5, 230.0 / 256.0)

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
var _bow_sheet_sprite: Sprite3D
var _attack_weapon_id: StringName = &""
var _attack_action: StringName = &"normal"
var _art_scales: Dictionary[Node3D, Vector3] = {}
var _art_height_projection := -1.0

@onready var _idle_preview: Node = get_node_or_null("SpineIdlePreview")


func _ready() -> void:
	_active_sprite = sprite
	_bow_sheet_sprite = Sprite3D.new()
	_bow_sheet_sprite.name = "BowSheetSprite"
	_bow_sheet_sprite.texture = BOW_SHEET
	_bow_sheet_sprite.hframes = 4
	_bow_sheet_sprite.vframes = 2
	_bow_sheet_sprite.shaded = false
	_bow_sheet_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bow_sheet_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_bow_sheet_sprite.hide()
	add_child(_bow_sheet_sprite)
	if is_instance_valid(charm_cast_animator):
		charm_cast_animator.finished.connect(_on_charm_cast_finished)
	if is_instance_valid(_idle_preview):
		_idle_preview.configure_reference(sprite, animation_player)
		_idle_preview.set_run_playback_speed(run_animation_speed)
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
	_update_bow_sheet()
	_apply_charm_cast_visibility()


func _update_bow_sheet() -> void:
	if not is_instance_valid(_bow_sheet_sprite):
		return
	var sheet: Texture2D
	var body_height := WEAPON_BODY_HEIGHT_FRACTION
	var foot_anchor := WEAPON_FOOT_ANCHOR
	var frame_progress := _get_animation_progress()
	if _held_progress >= 0.0:
		frame_progress = _held_progress
	if _attack_weapon_id == &"shotgun" and _action == &"attack_bow":
		sheet = SHOTGUN_SKILL_SHEET if _attack_action == &"secondary" else SHOTGUN_SHEET
	elif _action == &"attack_bow":
		sheet = BOW_SKILL_SHEET if _attack_action == &"secondary" else BOW_SHEET
	elif _action in [&"harpoon/thrust", &"harpoon/pierce"]:
		sheet = (
			HARPOON_SKILL_SHEET
			if _action == &"harpoon/pierce" and _attack_action == &"secondary"
			else HARPOON_SHEET
		)
	elif _attack_weapon_id == &"meteor_staff" and _action == &"attack_dagger":
		sheet = METEOR_SKILL_SHEET if _attack_action == &"secondary" else METEOR_SHEET
	if sheet == null or not is_instance_valid(animation_player):
		_bow_sheet_sprite.hide()
		return
	var metrics := Vector2(3.0, 0.0)
	if is_instance_valid(_idle_preview):
		metrics = _idle_preview.get_fitted_body_metrics()
	if metrics.x <= 0.0:
		_bow_sheet_sprite.hide()
		return
	_bow_sheet_sprite.texture = sheet
	var frame_size := Vector2(sheet.get_size()) / Vector2(4.0, 2.0)
	_bow_sheet_sprite.pixel_size = metrics.x / (frame_size.y * body_height)
	_bow_sheet_sprite.position.y = metrics.y + 0.02
	_bow_sheet_sprite.offset = Vector2(
		(0.5 - foot_anchor.x) * frame_size.x * (-1.0 if _last_facing_left else 1.0),
		(foot_anchor.y - 0.5) * frame_size.y
	)
	_bow_sheet_sprite.flip_h = _last_facing_left
	var progress := clampf(frame_progress, 0.0, 0.9999)
	if progress < ATTACK_RELEASE_POSE:
		_bow_sheet_sprite.frame = mini(2, floori(progress * 6.0))
	elif progress < ATTACK_RECOVERY_POSE:
		_bow_sheet_sprite.frame = 3 + floori((progress - ATTACK_RELEASE_POSE) * 8.0)
	else:
		_bow_sheet_sprite.frame = 5 + mini(2, floori((progress - ATTACK_RECOVERY_POSE) * 12.0))
	if is_instance_valid(_active_sprite):
		_active_sprite.hide()
	if is_instance_valid(_idle_preview):
		_idle_preview.hide()
	_bow_sheet_sprite.show()


## The node drawing Foxy right now, for recoil: the attack sheet while one shows, else the rig.
func get_art_node() -> Node3D:
	if is_instance_valid(_bow_sheet_sprite) and _bow_sheet_sprite.visible:
		return _bow_sheet_sprite
	return _idle_preview as Node3D if is_instance_valid(_idle_preview) else sprite


func set_attack_weapon_id(weapon_id: StringName, attack_action: StringName = &"normal") -> void:
	_attack_weapon_id = weapon_id
	_attack_action = attack_action
	_update_bow_sheet()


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
	if is_instance_valid(_idle_preview):
		var metrics: Vector2 = _idle_preview.get_reference_body_metrics()
		charm_cast_animator.body_height_units = metrics.x
		charm_cast_animator.position.y = metrics.y + 0.02
	if charm_cast_animator.play(charm_id, phase, direction, duration_seconds):
		_apply_charm_cast_visibility()


func stop_charm_cast(charm_id: StringName = &"") -> void:
	if is_instance_valid(charm_cast_animator):
		charm_cast_animator.stop(charm_id)


func _apply_charm_cast_visibility() -> void:
	if not is_instance_valid(charm_cast_animator) or not charm_cast_animator.is_playing():
		return
	sprite.hide()
	for action_sprite: Sprite3D in _action_sprites.values():
		action_sprite.hide()
	if is_instance_valid(_bow_sheet_sprite):
		_bow_sheet_sprite.hide()
	if is_instance_valid(_idle_preview):
		_idle_preview.hide()


func _on_charm_cast_finished() -> void:
	if is_instance_valid(_active_sprite):
		_active_sprite.show()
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
	if is_instance_valid(_bow_sheet_sprite):
		_face_art_node(_bow_sheet_sprite, art_basis)
	if is_instance_valid(_idle_preview):
		_idle_preview.face_camera_art(art_basis)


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
	# Phát theo tên cụ thể thì không tự đổi hướng nữa
	_action = &""
	_idle_after_up_run = false
	return _play(animation_name, restart)


func set_dagger_combo_index(index: int) -> void:
	if is_instance_valid(_idle_preview):
		_idle_preview.set_dagger_combo_index(index)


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
		_idle_preview.fit_dash_duration(duration)


## Hold a drawn pose while gameplay owns the charge timer; safe across direction changes.
func hold_animation_pose(progress: float) -> void:
	_held_progress = clampf(progress, 0.0, 1.0)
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
		_idle_preview.fit_dash_duration(0.0)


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
	var active_camera := _camera
	if not is_instance_valid(active_camera):
		active_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(active_camera):
		return _facing

	var camera_right := active_camera.global_basis.x
	var camera_back := active_camera.global_basis.z
	camera_right.y = 0.0
	camera_back.y = 0.0

	var screen_direction := Vector3.ZERO
	screen_direction.x = _facing.dot(camera_right.normalized())
	screen_direction.z = _facing.dot(camera_back.normalized())
	return screen_direction


func _play(animation_name: StringName, restart: bool) -> bool:
	if not is_instance_valid(animation_player):
		return false
	if not animation_player.has_animation(animation_name):
		return false
	_select_action_sprite(animation_name)
	if is_instance_valid(_idle_preview):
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
