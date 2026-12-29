class_name EnemyVisual
extends Node3D

## Animation adapter for enemy scenes.
## Prefer directional clips named <action>_down, <action>_up, and <action>_side.
## Left/right clips are also supported as <action>_left and <action>_right.

signal animation_finished(animation_name: StringName)
signal death_feedback_finished

const HIT_FLASH_SHADER: Shader = preload("res://world/objects/destructible_hit_flash.gdshader")
## The body warning stays see-through so the artwork keeps reading under it.
const SPRITE_WARNING_SHARE := 0.8

@export var sprite: Sprite3D
@export var animation_player: AnimationPlayer
@export_group("Hit Feedback")
@export var hit_flash_color: Color = Color(1.0, 0.97, 0.9, 1.0)
@export_range(0.0, 1.0, 0.01) var hit_flash_hold_duration: float = 0.05
@export_range(0.01, 1.0, 0.01) var hit_flash_duration: float = 0.16
@export_range(1.0, 2.0, 0.01) var hit_pulse_scale: float = 1.18
@export_range(0.1, 1.0, 0.01) var hit_squash_scale: float = 0.78
@export_range(0.01, 1.0, 0.01) var hit_rebound_duration: float = 0.1
@export_range(0.01, 1.0, 0.01) var hit_settle_duration: float = 0.12
@export_group("Death Feedback")
@export_range(0.01, 2.0, 0.01) var death_fade_duration: float = 0.3

var _directional_action: StringName = &""
var _facing: Vector3 = Vector3.BACK
var _sprite_modulate: Color = Color.WHITE
var _sprite_scale: Vector3 = Vector3.ONE
var _sprite_shaded: bool = true
var _flash_material: ShaderMaterial
var _previous_overlay: Material
var _hit_flash_tween: Tween
var _hit_pose_tween: Tween
var _death_feedback_tween: Tween
var _warning_color: Color = Color.WHITE
var _warning_strength: float = 0.0
var _pose_size: Vector2 = Vector2.ONE
var _pose_lean: float = 0.0
var _sprite_posed: bool = false
var _posed_rest_scale: Vector3 = Vector3.ONE
var _posed_rest_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	if is_instance_valid(sprite):
		_sprite_modulate = sprite.modulate
		_sprite_scale = sprite.scale
		_sprite_shaded = sprite.shaded
	if is_instance_valid(animation_player):
		animation_player.animation_finished.connect(_on_animation_finished)


func _process(_delta: float) -> void:
	if (
		_flash_material != null
		and is_instance_valid(sprite)
		and sprite.material_overlay == _flash_material
	):
		_flash_material.set_shader_parameter("sprite_texture", sprite.texture)
	if not _directional_action.is_empty():
		_play_directional()
	# Re-applied every frame: animations and visual scripts rewrite the sprite.
	if _sprite_posed:
		_apply_sprite_pose()
	if _warning_strength > 0.0:
		_apply_sprite_warning()


func set_facing(direction: Vector3) -> void:
	var horizontal := Vector3(direction.x, 0.0, direction.z)
	if not horizontal.is_zero_approx():
		_facing = horizontal.normalized()


## Plays an exact clip name, for example "spawn" or "explode".
func play_animation(animation_name: StringName, restart: bool = false) -> bool:
	_directional_action = &""
	return _play(animation_name, restart)


## Plays the direction-specific variant, or falls back to an exact action clip.
func play_directional(action: StringName, direction: Vector3, restart: bool = false) -> bool:
	_directional_action = action
	set_facing(direction)
	return _play_directional(restart)


func has_animation(animation_name: StringName) -> bool:
	return is_instance_valid(animation_player) and animation_player.has_animation(animation_name)


## Colour multiplied into the whole enemy (elite charge glow, anger tint).
func set_tint(color: Color) -> void:
	if is_instance_valid(sprite):
		sprite.modulate = color


func get_tint() -> Color:
	return sprite.modulate if is_instance_valid(sprite) else Color.WHITE


## Extra wind-up warning on the artwork, 0 to 1, with its size pulse. The sprite sheet is
## brightened by `EliteFeedback` itself, so only renderers that hide the sprite use this.
func set_telegraph_pulse(_strength: float, _size_scale: float = 1.0) -> void:
	pass


## Tint over the whole body while an attack winds up; strength 0 removes it.
func set_warning(color: Color, strength: float) -> void:
	_warning_color = color
	_warning_strength = clampf(strength, 0.0, 1.0)
	_apply_sprite_warning()


## Squash and stretch of the body around its feet (width, height) and, where the renderer can
## roll the artwork, its lean: positive leans away from the facing side.
func set_pose(size: Vector2, lean_radians: float) -> void:
	_pose_size = size
	_pose_lean = lean_radians
	_apply_sprite_pose()


## World height of the top of the artwork, or NAN when it is unknown.
## Top-center of the visible artwork, including the tilt of a billboard towards the camera.
func get_top_position() -> Vector3:
	if not is_instance_valid(sprite) or sprite.texture == null:
		return Vector3(NAN, NAN, NAN)
	var bounds := sprite.get_aabb()
	var camera := get_viewport().get_camera_3d()
	if sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED and camera != null:
		return (
			sprite.global_position
			+ camera.global_basis.y.normalized() * bounds.end.y * sprite.global_basis.y.length()
		)
	return sprite.to_global(Vector3(0.0, bounds.end.y, 0.0))


func get_top_y() -> float:
	if not is_instance_valid(sprite) or sprite.texture == null:
		return NAN
	var bounds := sprite.get_aabb()
	return sprite.to_global(Vector3(0.0, bounds.end.y, 0.0)).y


## Middle of the visible body, where a hit lands. Spine enemies hide `sprite`, so this follows
## the artwork's top rather than the sprite's bounds.
func get_center_position() -> Vector3:
	var top := get_top_position()
	if not top.is_finite():
		return global_position + Vector3.UP
	return global_position.lerp(top, 0.5)


## The node that draws the enemy, for hit recoil.
func get_art_node() -> Node3D:
	return sprite


## World position of a named point of the artwork (a Spine bone) in the current pose, or null
## when the artwork has no such point.
func get_bone_position(_bone_name: String) -> Variant:
	return null


func play_hit_feedback() -> void:
	if not is_instance_valid(sprite):
		return
	if _hit_flash_tween != null:
		_hit_flash_tween.kill()
	if _hit_pose_tween != null:
		_hit_pose_tween.kill()
	_ensure_flash_material()
	if sprite.material_overlay != _flash_material:
		_previous_overlay = sprite.material_overlay
	sprite.material_overlay = _flash_material
	_flash_material.set_shader_parameter("sprite_texture", sprite.texture)
	_flash_material.set_shader_parameter("flash_color", hit_flash_color)
	_flash_material.set_shader_parameter("strength", 1.0)
	sprite.scale = _sprite_scale * Vector3(hit_pulse_scale, hit_squash_scale, 1.0)
	_hit_flash_tween = create_tween().set_ignore_time_scale(true)
	_hit_flash_tween.tween_interval(hit_flash_hold_duration)
	_hit_flash_tween.tween_property(
		_flash_material, "shader_parameter/strength", 0.0, hit_flash_duration
	)
	_hit_flash_tween.tween_callback(_restore_hit_flash)
	_hit_pose_tween = create_tween().set_ignore_time_scale(true)
	_hit_pose_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hit_pose_tween.tween_property(
		sprite,
		"scale",
		_sprite_scale * Vector3(hit_squash_scale, hit_pulse_scale, 1.0),
		hit_rebound_duration
	)
	_hit_pose_tween.tween_property(sprite, "scale", _sprite_scale, hit_settle_duration)


func play_death_feedback() -> bool:
	if not is_instance_valid(sprite):
		return false
	if _hit_flash_tween != null:
		_hit_flash_tween.kill()
	if _hit_pose_tween != null:
		_hit_pose_tween.kill()
	_restore_hit_flash()
	set_warning(_warning_color, 0.0)
	set_pose(Vector2.ONE, 0.0)
	if _death_feedback_tween != null:
		_death_feedback_tween.kill()
	sprite.modulate = _sprite_modulate
	sprite.scale = _sprite_scale
	_restore_sprite_shading()
	_death_feedback_tween = create_tween().set_parallel()
	_death_feedback_tween.tween_property(sprite, "modulate:a", 0.0, death_fade_duration)
	_death_feedback_tween.tween_property(sprite, "scale", _sprite_scale * 0.25, death_fade_duration)
	_death_feedback_tween.finished.connect(_on_death_feedback_finished, CONNECT_ONE_SHOT)
	return true


## Sprite enemies squash through the sprite itself; the offset keeps the feet on the ground.
func _apply_sprite_pose() -> void:
	if not is_instance_valid(sprite) or not sprite.visible:
		return
	if _hit_pose_tween != null and _hit_pose_tween.is_running():
		return
	var size := _pose_size
	if size.is_equal_approx(Vector2.ONE):
		if _sprite_posed:
			_sprite_posed = false
			sprite.scale = _posed_rest_scale
			sprite.offset = _posed_rest_offset
		return
	if not _sprite_posed:
		_sprite_posed = true
		_posed_rest_scale = _sprite_scale
		_posed_rest_offset = sprite.offset
	sprite.scale = _posed_rest_scale * Vector3(size.x, size.y, size.x)
	if sprite.centered and sprite.texture != null:
		var half := sprite.texture.get_height() * 0.5 / maxi(1, sprite.vframes)
		sprite.offset.y = (_posed_rest_offset.y - half) / size.y + half


## Shares the hit flash material; a running hit flash keeps priority.
func _apply_sprite_warning() -> void:
	if not is_instance_valid(sprite) or not sprite.visible:
		return
	if _hit_flash_tween != null and _hit_flash_tween.is_running():
		return
	if _warning_strength <= 0.0:
		_restore_hit_flash()
		return
	_ensure_flash_material()
	if sprite.material_overlay != _flash_material:
		_previous_overlay = sprite.material_overlay
		sprite.material_overlay = _flash_material
		_flash_material.set_shader_parameter("sprite_texture", sprite.texture)
	_flash_material.set_shader_parameter("flash_color", _warning_color)
	_flash_material.set_shader_parameter("strength", _warning_strength * SPRITE_WARNING_SHARE)


func _ensure_flash_material() -> void:
	if _flash_material != null:
		return
	_flash_material = ShaderMaterial.new()
	_flash_material.shader = HIT_FLASH_SHADER
	_flash_material.render_priority = 2


func _play_directional(restart: bool = false) -> bool:
	var animation_name := _get_directional_animation_name(_directional_action)
	if animation_name.is_empty():
		return _play(_directional_action, restart)
	return _play(animation_name, restart)


func _get_directional_animation_name(action: StringName) -> StringName:
	if not is_instance_valid(animation_player):
		return &""
	var screen_direction := _get_screen_direction()
	var suffix := "down"
	var flip_side := false
	if absf(screen_direction.x) > absf(screen_direction.z):
		var horizontal_suffix := "right" if screen_direction.x > 0.0 else "left"
		var horizontal_name := StringName(String(action) + "_" + horizontal_suffix)
		if animation_player.has_animation(horizontal_name):
			# Horizontal clips own Sprite3D.flip_h in their Animation tracks.
			# Do not reset it here: this method runs every frame and would overwrite
			# the left clip's flip_h=true after AnimationPlayer applies the track.
			return horizontal_name
		suffix = "side"
		flip_side = screen_direction.x < 0.0
	elif screen_direction.z < 0.0:
		suffix = "up"

	if is_instance_valid(sprite):
		sprite.flip_h = flip_side
	var animation_name := StringName(String(action) + "_" + suffix)
	if animation_player.has_animation(animation_name):
		return animation_name
	return &""


## Chọn clip theo hướng trên màn hình, độc lập với hướng vật lý của enemy.
func _get_screen_direction() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return _facing
	var camera_right: Vector3 = camera.global_basis.x
	var camera_back: Vector3 = camera.global_basis.z
	camera_right.y = 0.0
	camera_back.y = 0.0
	return Vector3(
		_facing.dot(camera_right.normalized()), 0.0, _facing.dot(camera_back.normalized())
	)


func _play(animation_name: StringName, restart: bool) -> bool:
	if not has_animation(animation_name):
		return false
	if animation_player.assigned_animation == animation_name and not restart:
		return true
	if restart:
		# Keep the pose: rewinding the old clip would show its frame on a sheet already swapped.
		animation_player.stop(true)
	animation_player.play(animation_name)
	return true


func _on_animation_finished(animation_name: StringName) -> void:
	animation_finished.emit(animation_name)


func _on_death_feedback_finished() -> void:
	death_feedback_finished.emit()


func _restore_sprite_shading() -> void:
	if is_instance_valid(sprite):
		sprite.shaded = _sprite_shaded


func _restore_hit_flash() -> void:
	if is_instance_valid(sprite) and sprite.material_overlay == _flash_material:
		sprite.material_overlay = _previous_overlay
	_previous_overlay = null


func _exit_tree() -> void:
	_restore_hit_flash()
