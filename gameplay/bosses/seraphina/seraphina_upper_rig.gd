@tool
class_name SeraphinaUpperRig
extends Node3D
## Poses the upper body around a fixed waist. Only the tail chain moves the waist in world space.

enum Motion {
	COILED,
	SLITHER,
	WINDUP,
	STRIKE,
	DASH,
	REBOUND,
	LOWER,
	FLIGHT,
	LAND,
	VENOM_READY,
	SPIT,
	WHIP,
	GUARD,
	STAGGER,
	GAZE,
	ERUPT,
	FALL,
}

enum Face { WATCH, BLINK, WORRIED, HISS, AIM, HURT, PROTECT }

const INK_SHADER := preload("res://gameplay/bosses/seraphina/seraphina_venom_veins.gdshader")
const ART := "res://assets/sprites/bosses/seraphina_v2/rig/"
const POSE_RESPONSE_PER_SECOND := 20.0
const SPIT_RECOIL_SECONDS := 0.26
const STAGGER_SETTLE_SECONDS := 0.48
## When the reaching hand drops in her last pose.
const LET_GO_SECONDS := 1.25
const LAST_REACH_SECONDS := 0.35
const FALL_LIMP_SECONDS := 0.45
const BLINK_INTERVAL_SECONDS := 3.9
const BLINK_SECONDS := 0.13
const HEAD_PIVOT := Vector2(113.0, 181.0)
const HEAD_JOINT := Vector3(-5.0, 214.0, 0.0)
const MOUTH_FROM_HEAD := Vector3(59.0, 36.0, 0.0)
const REACH_SHOULDER := Vector3(-53.0, 185.0, 0.0)
const GUARD_SHOULDER := Vector3(47.0, 168.0, 0.0)
const REACH_REST_DEGREES := -109.0
const SPARK_TEXTURE := preload("res://assets/sprites/enemies/firefly/firefly_spark_mote.png")
const EYES_FROM_HEAD: Array[Vector3] = [Vector3(37.0, 78.0, 0.0), Vector3(63.0, 72.0, 0.0)]
const EYE_GLOW_COLOR := Color(1.0, 0.20, 0.14)
const EYE_GLOW_SIZE := 0.24
const EYE_FLICKER_RADIANS_PER_SECOND := 34.0
const EYE_RENDER_PRIORITY := 9

const FACE_ART: Array[String] = [
	"face_watch.png", "face_blink.png", "face_worried.png", "face_hiss.png",
	"face_aim.png", "face_hurt.png", "face_protect.png",
]
# Each pose stores the angles of the spine, head, reaching arm and arm protecting the key.
const REST := Vector4(0.0, 0.0, REACH_REST_DEGREES, -3.0)
const TUCK := Vector4(17.0, -13.0, -146.0, -17.0)
const REACH := Vector4(-29.0, 9.0, -23.0, 12.0)
const IMPACT := Vector4(-34.0, -16.0, -39.0, -3.0)
const PROTECT := Vector4(12.0, -18.0, -159.0, -20.0)
const HURT := Vector4(-15.0, 19.0, -128.0, -11.0)
const LAST_REACH := Vector4(-34.0, 14.0, -30.0, -8.0)
const FALLEN := Vector4(-72.0, -22.0, -62.0, 14.0)
const READY_TO_SPIT := Vector4(12.0, 4.0, -121.0, 2.0)
const SPITTING := Vector4(-13.0, -2.0, -87.0, 7.0)

## How far the gaze has charged. The eyes light up with it.
var eye_charge := 0.0
var eye_glow_color := EYE_GLOW_COLOR

var _spine := Node3D.new()
var _head := Node3D.new()
var _reach_arm: Sprite3D
var _guard_arm: Sprite3D
var _face_sprite: Sprite3D
var _mouth: Marker3D
var _eyes: Array[Sprite3D] = []
var _hair: Array[Sprite3D] = []
var _materials: Array[ShaderMaterial] = []
var _faces: Array[Texture2D] = []
var _face := Face.WATCH
var _angles := REST
var _stretch := Vector2.ONE
var _spit_seconds_left := 0.0


func _ready() -> void:
	_spine.name = "Spine"
	_head.name = "Head"
	add_child(_spine)
	_spine.add_child(_head)
	_head.position = HEAD_JOINT
	for path: String in FACE_ART:
		_faces.append(load(ART + path) as Texture2D)
	var snake := load(ART + "hair_lock.png") as Texture2D
	_add_hair(snake, Vector3(-32.0, 100.0, 0.0), 140.0, 0.82)
	_add_hair(snake, Vector3(-40.0, 60.0, 0.0), 186.0, 0.75)
	_add_hair(snake, Vector3(0.0, 111.0, 0.0), 66.0, 0.66)
	_add_hair(snake, Vector3(41.0, 106.0, 0.0), 19.0, 0.60)
	_add_part(_spine, "Tunic", load(ART + "tunic.png"), Vector2(107.0, 220.0), 5)
	_face_sprite = _add_part(_head, "Face", _faces[_face], HEAD_PIVOT, 6)
	var face_material := _face_sprite.material_override as ShaderMaterial
	face_material.set_shader_parameter(&"is_face", true)
	_reach_arm = _add_part(_spine, "ReachArm", load(ART + "reach_arm.png"), Vector2(34, 33), 4)
	_reach_arm.position = REACH_SHOULDER
	_guard_arm = _add_part(_spine, "GuardArm", load(ART + "guard_arm.png"), Vector2(128, 44), 7)
	_guard_arm.position = GUARD_SHOULDER
	_guard_arm.scale = Vector3(0.83, 0.83, 1.0)
	_mouth = Marker3D.new()
	_mouth.position = MOUTH_FROM_HEAD
	_head.add_child(_mouth)
	for at: Vector3 in EYES_FROM_HEAD:
		_eyes.append(_add_eye_glow(at))
	_apply_angles(REST)


func pose(
	motion: Motion, progress: float, seconds: float, state_seconds: float, delta: float
) -> void:
	var eased := smoothstep(0.0, 1.0, progress)
	# Nothing sways once she has let go.
	var life := 1.0
	if motion == Motion.FALL:
		life = 1.0 - smoothstep(LET_GO_SECONDS, LET_GO_SECONDS + FALL_LIMP_SECONDS, state_seconds)
	var sway := sin(seconds * 3.6) * life
	var target := _sample_angles(motion, eased, state_seconds)
	target += Vector4(2.0, -3.0, 6.0, -2.0) * sway
	var flex := _sample_stretch(motion, eased)
	if motion == Motion.SPIT:
		var kick := smoothstep(0.0, SPIT_RECOIL_SECONDS, _spit_seconds_left)
		target += Vector4(-10.0, 7.0, -9.0, 5.0) * kick
		flex += Vector2(0.11, -0.12) * kick
	_spit_seconds_left = maxf(_spit_seconds_left - delta, 0.0)
	var blend := 1.0 if Engine.is_editor_hint() else 1.0 - exp(-delta * POSE_RESPONSE_PER_SECOND)
	_angles = _angles.lerp(target, blend)
	_stretch = _stretch.lerp(flex, blend)
	_spine.scale = Vector3(_stretch.x, _stretch.y, 1.0)
	_apply_angles(_angles)
	_update_face(_sample_face(motion, progress, seconds, state_seconds))
	_light_eyes(seconds)
	for index: int in range(_hair.size()):
		var wave := sin(seconds * 4.9 - float(index) * 1.4) * life
		var drag := (_angles.x - target.x) * 0.68
		_hair[index].rotation_degrees.z = wave * 11.0 + drag


func eye_position() -> Vector3:
	return (_eyes[0].global_position + _eyes[1].global_position) * 0.5


func spit_origin() -> Vector3:
	_spit_seconds_left = SPIT_RECOIL_SECONDS
	return _mouth.global_position


func set_ink_parameter(parameter: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(parameter, value)


func _sample_angles(motion: Motion, progress: float, state_seconds: float) -> Vector4:
	var angles := REST
	match motion:
		Motion.COILED:
			angles = PROTECT.lerp(REST, progress)
		Motion.WINDUP:
			angles = REST.lerp(TUCK, progress)
		Motion.STRIKE:
			angles = TUCK.lerp(REACH, smoothstep(0.0, 0.68, progress)).lerp(
				IMPACT, smoothstep(0.75, 1.0, progress)
			)
		Motion.DASH:
			angles = TUCK.lerp(REACH, smoothstep(0.0, 0.38, progress)).lerp(
				REST, smoothstep(0.77, 1.0, progress)
			)
		Motion.REBOUND:
			angles = IMPACT.lerp(TUCK, progress)
		Motion.LOWER:
			angles = TUCK.lerp(REST, progress)
		Motion.FLIGHT:
			angles = REACH.lerp(IMPACT, progress)
		Motion.LAND:
			angles = IMPACT.lerp(PROTECT, progress)
		Motion.VENOM_READY:
			angles = REST.lerp(READY_TO_SPIT, progress)
		Motion.SPIT:
			angles = SPITTING
		Motion.WHIP:
			angles = PROTECT.lerp(REACH, sin(progress * PI))
		Motion.GUARD:
			angles = PROTECT
		Motion.STAGGER:
			var settle := smoothstep(0.0, STAGGER_SETTLE_SECONDS, state_seconds)
			angles = HURT.lerp(PROTECT, settle)
		Motion.GAZE:
			angles = REST.lerp(Vector4(11.0, 11.0, -67.0, -12.0), progress)
		Motion.ERUPT:
			angles = REACH
		Motion.FALL:
			angles = HURT.lerp(
				LAST_REACH, smoothstep(LAST_REACH_SECONDS, LET_GO_SECONDS * 0.8, state_seconds)
			).lerp(
				FALLEN,
				smoothstep(LET_GO_SECONDS, LET_GO_SECONDS + FALL_LIMP_SECONDS, state_seconds)
			)
	return angles


func _sample_stretch(motion: Motion, progress: float) -> Vector2:
	match motion:
		Motion.WINDUP, Motion.VENOM_READY:
			return Vector2.ONE.lerp(Vector2(1.10, 0.88), progress)
		Motion.STRIKE:
			return Vector2(0.94, 1.09).lerp(Vector2(1.15, 0.86), progress)
		Motion.DASH:
			return Vector2.ONE.lerp(Vector2(1.18, 0.92), sin(progress * PI))
		Motion.FLIGHT, Motion.ERUPT:
			return Vector2(0.92, 1.15)
		Motion.LAND:
			return Vector2(1.16, 0.83).lerp(Vector2.ONE, progress)
		Motion.COILED, Motion.GUARD, Motion.STAGGER:
			return Vector2(1.07, 0.88)
	return Vector2.ONE


func _sample_face(motion: Motion, progress: float, seconds: float, state_seconds: float) -> Face:
	match motion:
		Motion.STRIKE, Motion.DASH, Motion.ERUPT, Motion.SPIT, Motion.GAZE:
			return Face.HISS
		Motion.FLIGHT, Motion.VENOM_READY:
			return Face.AIM
		Motion.LAND:
			return Face.HURT if progress < 0.38 else Face.PROTECT
		Motion.COILED, Motion.GUARD, Motion.LOWER:
			return Face.PROTECT
		Motion.WINDUP:
			return Face.AIM if progress > 0.42 else Face.WORRIED
		Motion.REBOUND, Motion.WHIP:
			return Face.HISS if progress > 0.35 and progress < 0.75 else Face.WORRIED
		Motion.STAGGER:
			return Face.HURT if state_seconds < STAGGER_SETTLE_SECONDS else Face.WORRIED
		Motion.FALL:
			if state_seconds >= LET_GO_SECONDS:
				return Face.BLINK
			return Face.HURT if state_seconds < LAST_REACH_SECONDS else Face.WORRIED
	if not Engine.is_editor_hint() and fposmod(seconds, BLINK_INTERVAL_SECONDS) < BLINK_SECONDS:
		return Face.BLINK
	return Face.WATCH


func _apply_angles(angles: Vector4) -> void:
	_spine.rotation_degrees.z = angles.x
	_head.rotation_degrees.z = angles.y
	_reach_arm.rotation_degrees.z = angles.z
	_guard_arm.rotation_degrees.z = angles.w


func _light_eyes(seconds: float) -> void:
	var flicker := 1.0 + 0.12 * sin(seconds * EYE_FLICKER_RADIANS_PER_SECOND)
	for eye: Sprite3D in _eyes:
		eye.visible = eye_charge > 0.0
		eye.scale = Vector3.ONE * lerpf(0.25, 1.0, eye_charge) * EYE_GLOW_SIZE * flicker
		eye.modulate = Color(eye_glow_color, minf(1.0, eye_charge * 1.6))


func _add_eye_glow(at: Vector3) -> Sprite3D:
	var eye := Sprite3D.new()
	eye.name = "EyeGlow"
	eye.texture = SPARK_TEXTURE
	eye.pixel_size = 1.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = SPARK_TEXTURE
	material.render_priority = EYE_RENDER_PRIORITY
	eye.material_override = material
	eye.position = at
	eye.visible = false
	_head.add_child(eye)
	return eye


func _update_face(next_face: Face) -> void:
	if next_face == _face:
		return
	_face = next_face
	_face_sprite.texture = _faces[_face]
	var material := _face_sprite.material_override as ShaderMaterial
	material.set_shader_parameter(&"albedo_texture", _face_sprite.texture)


func _add_hair(texture: Texture2D, root: Vector3, angle: float, size: float) -> void:
	var joint := Node3D.new()
	joint.position = root
	joint.rotation_degrees.z = angle
	joint.scale = Vector3(size, size, 1.0)
	_head.add_child(joint)
	_hair.append(_add_part(joint, "SnakeLock", texture, Vector2(13.0, 61.0), 3))


func _add_part(
	parent: Node3D, part_name: String, texture: Texture2D, pivot: Vector2, priority: int
) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = part_name
	sprite.texture = texture
	sprite.pixel_size = 1.0
	sprite.centered = false
	# Art pivots are measured from the top left. Sprite3D offsets use the bottom left.
	sprite.offset = Vector2(-pivot.x, pivot.y - texture.get_height())
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var material := ShaderMaterial.new()
	material.shader = INK_SHADER
	material.render_priority = priority
	material.set_shader_parameter(&"albedo_texture", texture)
	sprite.material_override = material
	_materials.append(material)
	parent.add_child(sprite)
	return sprite
