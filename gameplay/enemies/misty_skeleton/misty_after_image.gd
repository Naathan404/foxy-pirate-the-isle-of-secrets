class_name MistyAfterImage
extends Node3D
## One see-through copy of a Misty Skeleton, standing still in the pose its body had. Hangs in the
## world by itself, so it stays behind when the body moves on. Presentation only.

const GHOST_SHADER := preload("res://gameplay/enemies/misty_skeleton/misty_ghost.gdshader")
const LEFT_ALPHA := 0.7
const LEFT_SECONDS := 0.55
const LEFT_RISE_METERS := 0.55
const LEFT_STRETCH := Vector3(0.9, 1.18, 1.0)

static var _material: ShaderMaterial

var _spine: Node3D


## `spine` is a loose copy of the artwork; this node owns it from now on.
func _init(spine: Node3D) -> void:
	_spine = spine
	top_level = true
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_spine.position = Vector3.ZERO
	_spine.set("normal_material", get_material())
	_spine.set("shadow_casting", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_spine.set("time_scale", 0.0)
	add_child(_spine)


static func get_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = GHOST_SHADER
		_material.set_shader_parameter(&"least_ghost", 1.0)
	return _material


## Takes the pose `body` has right now.
func copy_pose(body: Node3D) -> void:
	var source = body.get_animation_state().get_track(0)
	if source == null or source.get_animation() == null:
		return
	var skeleton = _spine.get_skeleton()
	# Each view shows its own slots, so nothing of the previous one may remain.
	skeleton.set_to_setup_pose()
	var entry = _spine.get_animation_state().set_animation(
		source.get_animation().get_name(), source.get_loop(), 0
	)
	entry.set_mix_duration(0.0)
	entry.set_track_time(source.get_track_time())


func show_at(place: Transform3D, alpha: float) -> void:
	visible = alpha > 0.01
	if not visible:
		return
	global_transform = place
	_spine.get_skeleton().set_color(Color(1.0, 1.0, 1.0, alpha))


## Hangs in the air where the body was, rises and is gone.
func leave(place: Transform3D) -> void:
	show_at(place, LEFT_ALPHA)
	var end := Transform3D(
		place.basis * Basis.from_scale(LEFT_STRETCH), place.origin + Vector3.UP * LEFT_RISE_METERS
	)
	var fade := create_tween()
	fade.tween_method(
		func(share: float) -> void:
			show_at(place.interpolate_with(end, share), LEFT_ALPHA * (1.0 - share)),
		0.0,
		1.0,
		LEFT_SECONDS
	)
	fade.tween_callback(queue_free)
