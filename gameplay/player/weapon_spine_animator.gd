extends RefCounted
## Poses Foxy's whole body and the held weapon over the G1 idle clip during weapon attacks.
##
## Attack progress picks a pose from the key pose library; this script blends it in and out,
## carries the last pose into the next attack, and adds aim, tremble and ear motion.

const HELD_WEAPON_DEPTH := preload("res://gameplay/player/held_weapon_depth.gdshader")
const HARPOON_CLIPS := preload("res://gameplay/player/harpoon_clips.gd")
const POSES := preload("res://gameplay/player/weapon_pose_library.gd")
const BOW_STRING := preload("res://gameplay/player/held_bow_string.gd")
const SWING_TRAIL := preload("res://gameplay/player/held_weapon_trail.gd")
## grip: normalized point of the art held by the rear hand (the front hand for the bow).
## tip: normalized business end, followed by swing trails and charge effects.
const WEAPONS := {
	&"bow":
	{
		"texture": preload("res://assets/sprites/items/equipment/bow.png"),
		"grip": Vector2(0.53, 0.55),
		"tip": Vector2(0.53, 0.55),
		"size": 650.0,
		"rotation": 35.0,
		"aim_limit": 50.0,
	},
	&"shotgun":
	{
		"texture": preload("res://assets/sprites/items/equipment/Shotgun.png"),
		"grip": Vector2(0.43, 0.60),
		"tip": Vector2(0.9, 0.24),
		"size": 800.0,
		"rotation": -31.0,
		"aim_limit": 42.0,
		# Any steeper and the barrel hides behind Foxy's head.
		"aim_up_limit": 18.0,
	},
	&"harpoon":
	{
		"texture": preload("res://assets/sprites/items/equipment/Harpoon.png"),
		"grip": Vector2(0.23, 0.79),
		"tip": Vector2(0.97, 0.03),
		"size": 1500.0,
		"rotation": -49.0,
		"aim_limit": 70.0,
	},
	&"meteor_staff":
	{
		"texture": preload("res://assets/sprites/items/equipment/Meteor_Staff.png"),
		"grip": Vector2(0.29, 0.78),
		"tip": Vector2(0.73, 0.28),
		"size": 820.0,
		"rotation": -47.0,
		"aim_limit": 12.0,
	},
}
const RELEASE_PROGRESS := 0.5
const PHYSICS_NONE := 0
const ELBOW_BEND_SIGN := {"l": -1.0, "r": 1.0}
## Weapon depth in Spine node space: behind the head and the rear hand, before the body.
const WEAPON_DEPTH := 0.085
## The front arm normally draws behind the body. While a weapon is held its mesh moves to a
## slot that is empty in the G1 skin and drawn over the weapon, so the hand closes on it.
const FRONT_ARM_SLOT := "HandL_back"
const FRONT_ARM_HELD_SLOT := "EarR_back"
const OPEN_EYES_SLOT := "Eye_1"
const CLOSED_EYES_SLOT := "Eye_3"
const EYE_BONE := "eye_root"
## The grip is measured from this height on the torso bone.
const CHEST_HEIGHT := 75.0
const NECK_OFFSET := Vector2(-8.6, 120.3)
## Share of the torso lean the head keeps, so Foxy still looks at the target.
const HEAD_LEAN_SHARE := 0.45

const DRAW_SECONDS := 0.05
## After an attack the weapon stays in hand this long, then is put away.
const HOLD_SECONDS := 0.14
const STOW_SECONDS := 0.16
## Differences from the previous pose fade over this time when a new attack starts.
const CARRY_SECONDS := 0.09
const AIM_FOLLOW_RATE := 30.0
## Shortest time the poses after the release may take; skills with almost no recovery finish
## their swing while the weapon is still held.
const MIN_FOLLOW_THROUGH_SECONDS := 0.3
const TREMBLE_RADIANS_PER_SECOND := 58.0
const SKILL_TREMBLE := 3.2
const FULL_TREMBLE_SECONDS := 0.6

## The ears swing behind the head's movement as a damped spring, in degrees.
const EAR_STIFFNESS := 260.0
const EAR_DAMPING := 17.0
const EAR_DRAG := 0.45
const EAR_LIMIT := 32.0
const MAX_STEP_SECONDS := 1.0 / 30.0
## How long a chained harpoon strike takes to leave the pose of the one before it.
const CHAIN_SECONDS := 0.055

## True while any of the pose is applied, including the moment after an attack.
var active: bool = false
var attacking: bool = false
var attack_direction: Vector3 = Vector3.RIGHT
## World height the held weapon may not sink below.
var ground_height: float = -INF
var _weapon_id: StringName
var _secondary: bool = false
var _clip: StringName = &"bow"
## The harpoon's ordinary attacks play this Spine clip instead of a pose over the idle one.
var _spine_clip: String = ""
## The next harpoon attack is the combo finisher and uses its own heavy clip.
var _combo_step: MeleeComboStep
## Forged reach against the weapon's own; the clip's streaks grow with it.
var _reach_scale := 1.0
var _clip_progress: float = 0.0
## Clip time played past the end of the attack, while Foxy brings the spear back.
var _settle_seconds: float = 0.0
var _clip_pose := PackedFloat32Array()
var _chain_from := PackedFloat32Array()
var _chain_remaining: float = 0.0
var _spine: Node3D
var _weapon: Sprite3D
var _string: BOW_STRING
var _trail: SWING_TRAIL
var _material := ShaderMaterial.new()
## Progress reported by gameplay on the physics clock, and the one drawn between its ticks.
var _progress: float = 0.0
var _shown: float = 0.0
var _progress_rate: float = 0.0
var _weight: float = 0.0
var _hold_remaining: float = 0.0
var _pose := PackedVector2Array()
var _carry := PackedVector2Array()
var _carry_remaining: float = 0.0
var _aim: float = 0.0
var _aim_ready: bool = false
var _brace_seconds: float = 0.0
var _ear_angle: float = 0.0
var _ear_speed: float = 0.0
var _head_position := Vector2.ZERO
var _previous_head := Vector2.INF
var _arm_moved: bool = false


func configure(spine: Node3D) -> void:
	_spine = spine
	_material.shader = HELD_WEAPON_DEPTH
	_weapon = Sprite3D.new()
	_weapon.name = "EquippedWeapon"
	_weapon.shaded = false
	_weapon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Placed from the bones every frame; physics interpolation would drag it behind the hand.
	_weapon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_weapon.material_override = _material
	_weapon.hide()
	_spine.add_child(_weapon)
	_string = BOW_STRING.new()
	_spine.add_child(_string)
	_trail = SWING_TRAIL.new()
	_spine.add_child(_trail)


func set_attack(weapon_id: StringName, secondary: bool, is_attacking: bool, restart: bool) -> void:
	var next := is_attacking and WEAPONS.has(weapon_id)
	if not next:
		if attacking:
			attacking = false
			_hold_remaining = HOLD_SECONDS
		return
	var same_weapon := _weapon_id == weapon_id
	if attacking and same_weapon and _secondary == secondary and not restart:
		return
	# Releasing a held shot restarts the gameplay clip but continues the same draw.
	var released := (
		attacking and same_weapon and _secondary == secondary and _progress < RELEASE_PROGRESS
	)
	if active and not same_weapon:
		drop()
	_weapon_id = weapon_id
	_secondary = secondary
	attacking = true
	active = true
	if released:
		return
	_start_clip()


func set_combo_step(step: MeleeComboStep, reach_scale: float) -> void:
	_combo_step = step
	_reach_scale = reach_scale


func set_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	# The gap is crossed over one physics tick, which keeps motion even on faster displays.
	_progress_rate = maxf(0.0, _progress - _shown) * float(Engine.physics_ticks_per_second)


## Puts the weapon away at once, when another action takes over the body.
func drop() -> void:
	active = false
	attacking = false
	_weight = 0.0
	_carry_remaining = 0.0
	_pose.clear()
	_spine_clip = ""
	_clip_pose.clear()
	_chain_remaining = 0.0
	_aim_ready = false
	_previous_head = Vector2.INF
	_ear_angle = 0.0
	_ear_speed = 0.0
	if not is_instance_valid(_weapon):
		return
	_weapon.hide()
	_string.hide()
	_trail.clear()
	_restore_front_arm()


## The Spine clip that carries the current attack, or empty while poses bend the idle clip.
func get_spine_clip() -> String:
	return _spine_clip if active else ""


## Advances blending and secondary motion; call once per drawn frame while time runs.
func tick(delta: float) -> void:
	if not active:
		return
	_advance_progress(delta)
	if attacking:
		_weight = minf(1.0, _weight + delta / DRAW_SECONDS)
	elif _shown >= 1.0 and not _is_settling():
		_hold_remaining -= delta
		if _hold_remaining <= 0.0:
			_weight -= delta / STOW_SECONDS
	if _weight <= 0.0 and not attacking:
		drop()
		return
	if not _spine_clip.is_empty():
		_sync_spine_clip(delta)
	_carry_remaining = maxf(0.0, _carry_remaining - delta)
	_aim = lerp_angle(_aim, _target_aim(), 1.0 - exp(-AIM_FOLLOW_RATE * delta))
	var bracing := _secondary and _shown > 0.0 and _shown <= RELEASE_PROGRESS
	_brace_seconds = _brace_seconds + delta if bracing else 0.0
	_string.tick(delta, _shown >= RELEASE_PROGRESS)
	_swing_ears(minf(delta, MAX_STEP_SECONDS))


## Art-space position of the weapon's business end in the world; false while nothing is held.
func get_tip_position() -> Variant:
	if active and not _spine_clip.is_empty():
		var tip: Vector2 = HARPOON_CLIPS.tip_position(_spine.get_skeleton())
		return _spine.global_transform * _to_art(tip, _spine.get("pixel_size"))
	if not active or not is_instance_valid(_weapon) or not _weapon.visible:
		return null
	return _spine.global_transform * _image_point(WEAPONS[_weapon_id].tip)


## A still, see-through copy of the held weapon for afterimages; null while nothing is held.
func create_weapon_ghost(tint: Color) -> Sprite3D:
	if not active or not is_instance_valid(_weapon) or not _weapon.visible:
		return null
	var ghost := Sprite3D.new()
	ghost.texture = _weapon.texture
	ghost.pixel_size = _weapon.pixel_size
	ghost.offset = _weapon.offset
	ghost.modulate = tint
	ghost.no_depth_test = true
	ghost.top_level = true
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ghost.transform = _weapon.global_transform
	return ghost


## Runs on freshly applied idle bones, before their world transforms are built.
func apply_pose() -> void:
	if not active:
		return
	if not _spine_clip.is_empty():
		if not _aim_ready:
			_aim_ready = true
			_aim = _target_aim()
		var share := smoothstep(0.0, 1.0, _chain_remaining / CHAIN_SECONDS)
		_clip_pose = HARPOON_CLIPS.chain(_spine.get_skeleton(), _chain_from, share)
		HARPOON_CLIPS.pose(
			_spine.get_skeleton(), _spine_clip, _aim, _reach_scale, PHYSICS_NONE
		)
		return
	_pose = _current_pose()
	var blend := smoothstep(0.0, 1.0, _weight)
	var skeleton = _spine.get_skeleton()
	_show_front_arm_over_weapon(skeleton)
	_keep_eyes_open(skeleton)
	var lean: float = _pose[POSES.Part.TILT].x
	_pose_body(skeleton, lean, blend)
	skeleton.update_world_transform(PHYSICS_NONE)
	var chest = skeleton.find_bone("body").get_applied_pose()
	var origin := Vector2(chest.get_world_x(), chest.get_world_y())
	origin += Vector2(sin(deg_to_rad(lean)), -cos(deg_to_rad(lean))) * CHEST_HEIGHT
	# Skeleton world space points down; poses are authored upward.
	var axis := Vector2(cos(_aim), -sin(_aim))
	var across := Vector2(-sin(_aim), -cos(_aim))
	var grip_offset: Vector2 = _pose[POSES.Part.GRIP]
	var grip := origin + axis * grip_offset.x + across * grip_offset.y
	var weapon_axis := Vector2.from_angle(-_weapon_angle())
	var other := grip + weapon_axis * _pose[POSES.Part.HAND].x
	if _weapon_id == &"bow":
		solve_arm(skeleton, "l", grip, blend)
		solve_arm(skeleton, "r", other, blend)
	else:
		solve_arm(skeleton, "l", other, blend)
		solve_arm(skeleton, "r", grip, blend)


## Runs once the bones are in their final place, so the weapon never trails the hands.
func update_art() -> void:
	if not active or not _spine_clip.is_empty():
		return
	var skeleton = _spine.get_skeleton()
	var head = skeleton.find_bone("head").get_applied_pose()
	_head_position = Vector2(head.get_world_x(), head.get_world_y())
	var pixel_size: float = _spine.get("pixel_size")
	var settings: Dictionary = WEAPONS[_weapon_id]
	var texture: Texture2D = settings.texture
	var dimensions := Vector2(texture.get_size())
	if _weapon.texture != texture:
		_weapon.texture = texture
		_material.set_shader_parameter("weapon_texture", texture)
	_material.set_shader_parameter("ground_height", ground_height)
	_string.set_ground_height(ground_height)
	_weapon.pixel_size = pixel_size * float(settings.size) / maxf(dimensions.x, dimensions.y)
	_weapon.offset = Vector2(
		(0.5 - settings.grip.x) * dimensions.x, (settings.grip.y - 0.5) * dimensions.y
	)
	var grip := _hand_position(skeleton, "l" if _weapon_id == &"bow" else "r")
	_weapon.position = _to_art(grip, pixel_size)
	_weapon.rotation.z = deg_to_rad(settings.rotation) + _weapon_angle()
	_weapon.modulate.a = smoothstep(0.0, 0.7, _weight)
	_weapon.visible = _weight > 0.0
	_string.visible = _weapon.visible and _weapon_id == &"bow"
	if _string.visible:
		var hand := _to_art(_hand_position(skeleton, "r"), pixel_size)
		_string.draw(_weapon, _image_point, hand, _shown, _secondary, pixel_size)
	_trail.follow(_image_point(settings.tip), _weapon.position, _swings_staff() and _weapon.visible)


func _start_clip() -> void:
	var previous := _pose
	_clip = _weapon_id
	_spine_clip = ""
	if _secondary:
		_clip = StringName(String(_weapon_id) + "_skill")
	elif _weapon_id == &"harpoon":
		_spine_clip = HARPOON_CLIPS.clip_for(_combo_step)
	_progress = 0.0
	_shown = 0.0
	_clip_progress = 0.0
	_settle_seconds = 0.0
	_progress_rate = 0.0
	_brace_seconds = 0.0
	_carry_remaining = 0.0
	if not _spine_clip.is_empty():
		_hide_pose_art()
		_chain_from = _clip_pose.duplicate()
		_chain_remaining = CHAIN_SECONDS
		return
	_clip_pose.clear()
	if previous.is_empty():
		return
	var first := POSES.sample(_clip, 0.0)
	_carry.clear()
	for part in first.size():
		_carry.append(previous[part] - first[part])
	_carry_remaining = CARRY_SECONDS


## A pose attack (Thunder Star) may have left its weapon out and the front arm in another slot.
func _hide_pose_art() -> void:
	_pose.clear()
	_weapon.hide()
	_string.hide()
	_trail.clear()
	_restore_front_arm()


## Spine draws this time on the next frame, so the clip is set one frame ahead of the attack.
func _sync_spine_clip(delta: float) -> void:
	var ahead := minf(1.0, _shown + _progress_rate * delta) if attacking else _shown
	# An uneven frame can look too far ahead; the clip then waits instead of stepping back.
	_clip_progress = maxf(_clip_progress, ahead)
	var track = _spine.get_animation_state().get_track(0)
	if track != null:
		track.set_track_time(HARPOON_CLIPS.time_at(_spine_clip, _clip_progress) + _settle_seconds)
	_chain_remaining = maxf(0.0, _chain_remaining - delta)
	if _is_settling():
		_settle_seconds += delta


## True after the last strike of a chain until its clip has brought the spear back.
func _is_settling() -> bool:
	if attacking or _spine_clip.is_empty() or _shown < 1.0:
		return false
	var ends_at := HARPOON_CLIPS.time_at(_spine_clip, 1.0) + _settle_seconds
	return ends_at < HARPOON_CLIPS.SETTLED_AT[_spine_clip]


func _advance_progress(delta: float) -> void:
	var target := _progress if attacking else 1.0
	var slowest := (1.0 - RELEASE_PROGRESS) / MIN_FOLLOW_THROUGH_SECONDS
	var rate := _progress_rate
	if not attacking:
		rate = slowest
	elif _secondary and _weapon_id == &"meteor_staff" and _shown >= RELEASE_PROGRESS:
		rate = minf(rate, slowest)
	_shown = move_toward(_shown, target, rate * delta)


func _current_pose() -> PackedVector2Array:
	var pose := POSES.sample(_clip, _shown)
	if _carry_remaining > 0.0:
		var share := smoothstep(0.0, 1.0, _carry_remaining / CARRY_SECONDS)
		for part in pose.size():
			pose[part] += _carry[part] * share
	if _brace_seconds > 0.0:
		var strength := SKILL_TREMBLE * minf(1.0, _brace_seconds / FULL_TREMBLE_SECONDS)
		var phase := _brace_seconds * TREMBLE_RADIANS_PER_SECOND
		pose[POSES.Part.HIP].x += sin(phase) * strength
		pose[POSES.Part.GRIP] += Vector2(sin(phase * 1.3), cos(phase)) * strength
	return pose


func _pose_body(skeleton: Object, lean: float, blend: float) -> void:
	var hip: Vector2 = _pose[POSES.Part.HIP] * blend
	_move_bone(skeleton, "center", hip)
	_move_bone(skeleton, "IK_leg_l", _pose[POSES.Part.FRONT_FOOT] * blend)
	_move_bone(skeleton, "IK_leg_r", _pose[POSES.Part.BACK_FOOT] * blend)
	var body = skeleton.find_bone("body").get_pose()
	body.set_rotation(lerpf(body.get_rotation(), 90.0 - lean, blend))
	# Neck and torso are siblings in this rig: carry the neck along with the lean.
	var turned := NECK_OFFSET.rotated(-deg_to_rad(lean)) - NECK_OFFSET
	_move_bone(skeleton, "Neck", turned * blend)
	var head_tilt: float = lean * HEAD_LEAN_SHARE + _pose[POSES.Part.TILT].y
	# Turn the neck, not the head: the neck is stretched, so turning its child shears the face.
	var neck = skeleton.find_bone("Neck").get_pose()
	neck.set_rotation(neck.get_rotation() - head_tilt * blend)
	for ear_name: String in ["ear_l1", "ear_r1"]:
		var ear = skeleton.find_bone(ear_name).get_pose()
		ear.set_rotation(ear.get_rotation() + _ear_angle * blend)


func _move_bone(skeleton: Object, bone_name: String, offset: Vector2) -> void:
	var pose = skeleton.find_bone(bone_name).get_pose()
	pose.set_x(pose.get_x() + offset.x)
	pose.set_y(pose.get_y() + offset.y)


## The ears lag behind the head: driven by its speed, pulled back by a spring.
func _swing_ears(delta: float) -> void:
	if delta <= 0.0:
		return
	if _previous_head != Vector2.INF:
		var travelled := _head_position.x - _previous_head.x
		_ear_speed += travelled * EAR_DRAG / delta * EAR_DAMPING * delta
	_previous_head = _head_position
	_ear_speed += (-_ear_angle * EAR_STIFFNESS - _ear_speed * EAR_DAMPING) * delta
	_ear_angle = clampf(_ear_angle + _ear_speed * delta, -EAR_LIMIT, EAR_LIMIT)


func _show_front_arm_over_weapon(skeleton: Object) -> void:
	var arm_slot = skeleton.find_slot(FRONT_ARM_SLOT).get_pose()
	var attachment = arm_slot.get_attachment()
	# The setup pose may have put the arm back; move it again whenever it is there.
	if attachment == null:
		return
	skeleton.find_slot(FRONT_ARM_HELD_SLOT).get_pose().set_attachment(attachment)
	arm_slot.set_attachment(null)
	_arm_moved = true


## The idle clip blinks; Foxy does not while armed. The clip keys the eyes on every frame.
func _keep_eyes_open(skeleton: Object) -> void:
	# The blink first squeezes the eye bone, then swaps in the closed eyes.
	var eyes = skeleton.find_bone(EYE_BONE)
	eyes.get_pose().set_scale_x(eyes.get_data().get_setup_pose().get_scale_x())
	var open_eyes = skeleton.get_attachment_by_slot_name(OPEN_EYES_SLOT, OPEN_EYES_SLOT)
	skeleton.find_slot(OPEN_EYES_SLOT).get_pose().set_attachment(open_eyes)
	skeleton.find_slot(CLOSED_EYES_SLOT).get_pose().set_attachment(null)


func _restore_front_arm() -> void:
	if not _arm_moved:
		return
	_arm_moved = false
	var skeleton = _spine.get_skeleton()
	var held_slot = skeleton.find_slot(FRONT_ARM_HELD_SLOT).get_pose()
	var arm_slot = skeleton.find_slot(FRONT_ARM_SLOT).get_pose()
	if arm_slot.get_attachment() != null or held_slot.get_attachment() == null:
		return
	arm_slot.set_attachment(held_slot.get_attachment())
	held_slot.set_attachment(null)


## Angle of the attack above the horizontal in the mirrored rig, limited per weapon.
func _target_aim() -> float:
	var local_direction := _spine.global_basis.inverse() * attack_direction
	var settings: Dictionary = WEAPONS[_weapon_id]
	var lowest := -deg_to_rad(settings.aim_limit)
	var highest := deg_to_rad(settings.get("aim_up_limit", settings.aim_limit))
	return clampf(atan2(local_direction.y, absf(local_direction.x)), lowest, highest)


func _weapon_angle() -> float:
	if not _aim_ready:
		_aim_ready = true
		_aim = _target_aim()
	return _aim + deg_to_rad(_pose[POSES.Part.HAND].y)


func _swings_staff() -> bool:
	return _weapon_id == &"meteor_staff" and _shown > RELEASE_PROGRESS and _shown < 0.75


static func solve_arm(
	skeleton: Object, side: String, target: Vector2, blend: float, suffix: String = ""
) -> void:
	var upper = skeleton.find_bone("arm_" + side + suffix)
	var lower = skeleton.find_bone("forearm_" + side + suffix)
	var upper_pose = upper.get_pose()
	var lower_pose = lower.get_pose()
	var body = skeleton.find_bone("body" + suffix).get_applied_pose()
	var local_target: Vector2 = body.world_to_local(target)
	local_target -= Vector2(upper_pose.get_x(), upper_pose.get_y())
	var elbow_offset := Vector2(lower_pose.get_x(), lower_pose.get_y())
	var upper_length := elbow_offset.length()
	var lower_length: float = lower.get_data().get_length()
	var reach_squared := local_target.length_squared()
	var arm_squared := upper_length * upper_length + lower_length * lower_length
	var cosine := clampf((reach_squared - arm_squared) / (2.0 * upper_length * lower_length), -1, 1)
	var bend := acos(cosine) * float(ELBOW_BEND_SIGN[side])
	var angle := (
		local_target.angle()
		- atan2(lower_length * sin(bend), upper_length + lower_length * cos(bend))
		- elbow_offset.angle()
	)
	upper_pose.set_rotation(
		rad_to_deg(lerp_angle(deg_to_rad(upper_pose.get_rotation()), angle, blend))
	)
	lower_pose.set_rotation(
		rad_to_deg(
			lerp_angle(deg_to_rad(lower_pose.get_rotation()), bend + elbow_offset.angle(), blend)
		)
	)


func _hand_position(skeleton: Object, side: String) -> Vector2:
	var bone = skeleton.find_bone("forearm_" + side)
	return bone.get_applied_pose().local_to_world(Vector2(bone.get_data().get_length(), 0.0))


func _to_art(point: Vector2, pixel_size: float) -> Vector3:
	return Vector3(point.x * pixel_size, -point.y * pixel_size, WEAPON_DEPTH)


## Spine node-space position of a normalized point of the weapon art.
func _image_point(point: Vector2) -> Vector3:
	var settings: Dictionary = WEAPONS[_weapon_id]
	var dimensions := Vector2(_weapon.texture.get_size())
	var offset: Vector2 = (point - settings.grip) * dimensions * _weapon.pixel_size
	return _weapon.transform * Vector3(offset.x, -offset.y, 0.0)
