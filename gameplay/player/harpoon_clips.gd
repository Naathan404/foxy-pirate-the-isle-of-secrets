extends RefCounted
## Plays the artist's harpoon clips in step with a gameplay attack and turns them to the aim.
##
## The clips strike straight ahead at their own pace: a thrust, an upward sweep and a leap that ends
## in a slam. Gameplay owns timing and direction, so the clip time is read from the attack's
## progress, and the weapon turns with the arms around the chest.

const THRUST := "Harpoon_Attack_1"
const SWEEP := "Harpoon_Attack_2"
const SLAM := "Harpoon_Attack_3"
## Attack progress (0.5 = the hit starts, 0.75 = recovery starts) against clip seconds. The spear is
## fully out just before the hit, early enough for Spine to draw it a frame later. Recovery lets the
## streaks finish and starts bringing the spear back, so Foxy never freezes: a chained strike
## leaves from there, and only the last one plays the rest of the clip (`SETTLED_AT`). `time_at`
## runs a smooth curve through these points.
const TIMING := {
	"Harpoon_Attack_1": [
		Vector2(0.0, 0.0),
		Vector2(0.18, 0.1),
		Vector2(0.23, 0.133),
		Vector2(0.44, 0.167),
		Vector2(0.75, 0.3),
		Vector2(0.88, 0.367),
		Vector2(1.0, 0.56),
	],
	"Harpoon_Attack_2": [
		Vector2(0.0, 0.0),
		Vector2(0.25, 0.14),
		Vector2(0.4, 0.2),
		Vector2(0.75, 0.29),
		Vector2(0.9, 0.4),
		Vector2(1.0, 0.56),
	],
	"Harpoon_Attack_3": [
		Vector2(0.0, 0.0),
		Vector2(0.24, 0.3),
		Vector2(0.37, 0.5),
		Vector2(0.44, 0.633),
		Vector2(0.47, 0.667),
		Vector2(0.75, 0.8),
		Vector2(1.0, 1.0),
	],
}
const SETTLED_AT := {
	"Harpoon_Attack_1": 0.833,
	"Harpoon_Attack_2": 0.75,
	"Harpoon_Attack_3": 1.833,
}
## A chained strike has fully left the previous pose at this attack progress. The change is spread
## over the whole wind-up: hurried into a few frames it looks like a cut between two drawings.
const CHAINED_UNTIL := {
	"Harpoon_Attack_1": 0.45,
	"Harpoon_Attack_2": 0.45,
	"Harpoon_Attack_3": 0.26,
}
## The bones carried over from one strike into the next.
const CHAINED_BONES: Array[String] = [
	"harpoon", "center", "body", "Neck", "IK_leg_l", "IK_leg_r",
	"ear_l1", "ear_l2", "ear_r1", "ear_r2", "head2", "head3",
]
const WEAPON_BONE := "harpoon"
const ARM_BONES: Array[String] = ["Harpoon_arm_l", "Harpoon_arm_r"]
## Never keyed by the clips and at rest on the root, so its position is free to set.
const BURST_BONE := "harpoon_fx"
const BODY_BONE := "body"
## Height of the shoulders on the torso bone: the point the weapon and arms turn around.
const PIVOT := Vector2(75.0, 0.0)
## The spear tip on the weapon bone.
const TIP := Vector2(631.0, 41.0)
## The clips draw the spear small and thin. This makes it as large as during Thunder Star; the
## clips already stretch it lengthwise, so its thickness grows more.
const WEAPON_SCALE := Vector2(1.62, 2.47)
## Where the hands hold the shaft, the same in every strike and close to Thunder Star's grip.
const GRIPS := {"harpoon_grip_r": 45.0, "harpoon_grip_l": 160.0}
## The streaks grow around the thrust's axis until they reach as far as `HarpoonThrust` hits: the
## weapon's range (4.2 m) for a thrust, the path of the blade for a sweep.
const STREAK_SCALES := {"Harpoon_Attack_1": 1.55, "Harpoon_Attack_2": 2.1}
const STREAK_AXIS := Vector2(0.0, -165.0)
## The slam's ring: its centre in the art, and how far ahead of Foxy's feet it opens.
const IMPACT_CENTER := Vector2(703.0, 95.0)
const IMPACT_SCALE := Vector2(1.9, 2.4)
const IMPACT_DISTANCE := 967.0
## Ground depth looks this much shorter on screen (sine of the camera's 40 degree pitch).
const GROUND_FORESHORTENING := 0.643


static func clip_for(step: MeleeComboStep) -> String:
	if step != null and step.ground_slam:
		return SLAM
	return THRUST if step == null or step.straight_thrust else SWEEP


static func time_at(clip: String, progress: float) -> float:
	var keys: Array = TIMING[clip]
	for index in range(1, keys.size()):
		var before: Vector2 = keys[index - 1]
		var after: Vector2 = keys[index]
		if progress <= after.x:
			var width := after.x - before.x
			return bezier_interpolate(
				before.y,
				before.y + _speed_at(keys, index - 1) * width / 3.0,
				after.y - _speed_at(keys, index) * width / 3.0,
				after.y,
				inverse_lerp(before.x, after.x, progress)
			)
	return keys[-1].y


## Clip speed at a key. The harmonic mean of both sides keeps the curve from ever running backward.
static func _speed_at(keys: Array, index: int) -> float:
	var incoming := _slope(keys, maxi(index, 1))
	var outgoing := _slope(keys, mini(index + 1, keys.size() - 1))
	return 2.0 * incoming * outgoing / (incoming + outgoing)


static func _slope(keys: Array, index: int) -> float:
	var step: Vector2 = keys[index] - keys[index - 1]
	return step.y / step.x


## How much of the previous strike's pose still shows at this attack progress.
static func chain_share(clip: String, progress: float) -> float:
	return 1.0 - smoothstep(0.0, CHAINED_UNTIL[clip], progress)


## Eases the freshly applied clip out of `from`, the pose the previous strike ended in, and returns
## the pose now shown. An empty `from` only reads it.
static func chain(skeleton: Object, from: PackedFloat32Array, share: float) -> PackedFloat32Array:
	var shown := PackedFloat32Array()
	for index in CHAINED_BONES.size():
		var bone = skeleton.find_bone(CHAINED_BONES[index]).get_pose()
		if not from.is_empty() and share > 0.0:
			var at := index * 4
			var turn := angle_difference(
				deg_to_rad(bone.get_rotation()), deg_to_rad(from[at])
			)
			bone.set_rotation(bone.get_rotation() + rad_to_deg(turn) * share)
			bone.set_x(lerpf(bone.get_x(), from[at + 1], share))
			bone.set_y(lerpf(bone.get_y(), from[at + 2], share))
			bone.set_scale_x(lerpf(bone.get_scale_x(), from[at + 3], share))
		shown.append_array(
			[bone.get_rotation(), bone.get_x(), bone.get_y(), bone.get_scale_x()]
		)
	return shown


## Runs on the freshly applied clip, before the bones' world transforms are built. `reach` scales
## the streaks with a forged range.
static func pose(skeleton: Object, clip: String, aim: float, reach: float, physics: int) -> void:
	for bone_name in ARM_BONES:
		_return_to_shoulder(skeleton.find_bone(bone_name))
	skeleton.update_world_transform(physics)
	var pivot: Vector2 = skeleton.find_bone(BODY_BONE).get_applied_pose().local_to_world(PIVOT)
	_turn(skeleton.find_bone(WEAPON_BONE), pivot, aim)
	for bone_name in ARM_BONES:
		_turn(skeleton.find_bone(bone_name), pivot, aim)
	_enlarge_weapon(skeleton)
	_place_streaks(skeleton.find_bone(BURST_BONE), clip, pivot, aim, reach)


static func tip_position(skeleton: Object) -> Vector2:
	return skeleton.find_bone(WEAPON_BONE).get_applied_pose().local_to_world(TIP)


## Grows the spear around the right hand and puts both hands at their fixed place on it.
static func _enlarge_weapon(skeleton: Object) -> void:
	var weapon = skeleton.find_bone(WEAPON_BONE).get_pose()
	weapon.set_scale_x(weapon.get_scale_x() * WEAPON_SCALE.x)
	weapon.set_scale_y(weapon.get_scale_y() * WEAPON_SCALE.y)
	var slide: float = GRIPS.harpoon_grip_r * weapon.get_scale_x()
	var backward := Vector2.from_angle(deg_to_rad(weapon.get_rotation())) * slide
	weapon.set_x(weapon.get_x() - backward.x)
	weapon.set_y(weapon.get_y() - backward.y)
	for bone_name: String in GRIPS:
		skeleton.find_bone(bone_name).get_pose().set_x(GRIPS[bone_name])


## Lays the artist's streaks over the hit area: along the aim, or flat on the ground for the slam.
static func _place_streaks(
	bone: Object, clip: String, pivot: Vector2, aim: float, reach: float
) -> void:
	var forward := Vector2.from_angle(-aim)
	# The same distance on the ground covers less of the screen when it leads away from it.
	var shortened := 1.0 / Vector2(forward.x, forward.y / GROUND_FORESHORTENING).length()
	var origin: Vector2
	var scale: Vector2
	if clip == SLAM:
		scale = IMPACT_SCALE * reach
		origin = forward * IMPACT_DISTANCE * shortened * reach - IMPACT_CENTER * scale
	else:
		scale = Vector2.ONE * float(STREAK_SCALES[clip]) * reach
		if clip == THRUST:
			scale.x *= shortened
		var axis := pivot + (STREAK_AXIS - pivot).rotated(-aim)
		origin = axis - (STREAK_AXIS * scale).rotated(-aim)
	var local: Vector2 = bone.get_parent().get_applied_pose().world_to_local(origin)
	var streaks = bone.get_pose()
	streaks.set_x(local.x)
	streaks.set_y(local.y)
	streaks.set_scale_x(scale.x)
	streaks.set_scale_y(scale.y)
	streaks.set_rotation(0.0 if clip == SLAM else rad_to_deg(aim))


## The clips never key the arms, so Spine leaves them where the last frame's turn put them. Without
## this the turns add up and the arms circle around the chest.
static func _return_to_shoulder(bone: Object) -> void:
	var rest = bone.get_data().get_setup_pose()
	var bone_pose = bone.get_pose()
	bone_pose.set_x(rest.get_x())
	bone_pose.set_y(rest.get_y())
	bone_pose.set_rotation(rest.get_rotation())


## Swings one bone around `pivot` (skeleton world space, which points down) by `aim` upward.
static func _turn(bone: Object, pivot: Vector2, aim: float) -> void:
	var applied = bone.get_applied_pose()
	var origin := Vector2(applied.get_world_x(), applied.get_world_y())
	var turned := pivot + (origin - pivot).rotated(-aim)
	var parent = bone.get_parent().get_applied_pose()
	var local: Vector2 = parent.world_to_local(turned)
	var bone_pose = bone.get_pose()
	bone_pose.set_x(local.x)
	bone_pose.set_y(local.y)
	bone_pose.set_rotation(bone_pose.get_rotation() + rad_to_deg(aim))
