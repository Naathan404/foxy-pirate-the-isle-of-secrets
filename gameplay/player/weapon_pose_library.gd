extends RefCounted
## Key poses of Foxy's weapon attacks, in Spine units and degrees, drawn facing right.
##
## Times follow PlayerVisual's attack progress: 0-0.5 windup, 0.5-0.75 active, 0.75-1 recovery.
## Every clip of a weapon starts and ends on the same ready pose, so chained attacks connect.

## How a key is reached from the one before it.
enum Ease { LINEAR, IN, OUT, SMOOTH, SNAP }

## Entries of a pose.
enum Part {
	## Hip offset; negative y bends the knees.
	HIP,
	## x: forward lean of the torso, y: extra forward tilt of the head.
	TILT,
	## Foot offsets from the idle stance.
	FRONT_FOOT,
	BACK_FOOT,
	## Rear grip from the chest: x along the aim, y upward across it.
	GRIP,
	## x: the other hand, measured from the grip along the weapon; y: weapon angle above the aim.
	HAND,
}

const PART_COUNT := 6
const SNAP_OVERSHOOT := 1.4

static var _clips: Dictionary[StringName, Array] = {}


## The pose of a clip at `progress`, as one Vector2 per Part.
static func sample(clip: StringName, progress: float) -> PackedVector2Array:
	if _clips.is_empty():
		_build_clips()
	var keys: Array = _clips[clip]
	var next := 1
	while next < keys.size() - 1 and progress > float(keys[next].time):
		next += 1
	var from: Dictionary = keys[next - 1]
	var to: Dictionary = keys[next]
	var span := float(to.time) - float(from.time)
	var share := _ease(to.ease, clampf((progress - float(from.time)) / span, 0.0, 1.0))
	var pose := PackedVector2Array()
	for part in PART_COUNT:
		pose.append((from.pose[part] as Vector2).lerp(to.pose[part], share))
	return pose


static func _ease(kind: Ease, share: float) -> float:
	match kind:
		Ease.IN:
			return share * share
		Ease.OUT:
			return 1.0 - pow(1.0 - share, 3.0)
		Ease.SMOOTH:
			return smoothstep(0.0, 1.0, share)
		Ease.SNAP:
			var left := share - 1.0
			return 1.0 + left * left * ((SNAP_OVERSHOOT + 1.0) * left + SNAP_OVERSHOOT)
	return share


static func _key(
	time: float,
	ease_kind: Ease,
	hip: Vector2,
	tilt: Vector2,
	front_foot: Vector2,
	back_foot: Vector2,
	grip: Vector2,
	hand: Vector2
) -> Dictionary:
	var pose := PackedVector2Array([hip, tilt, front_foot, back_foot, grip, hand])
	return {"time": time, "ease": ease_kind, "pose": pose}


static func _v(x: float, y: float) -> Vector2:
	return Vector2(x, y)


static func _add_clip(clip: StringName, ready: Dictionary, keys: Array[Dictionary]) -> void:
	var last := ready.duplicate()
	last.time = 1.0
	last.ease = Ease.SMOOTH
	_clips[clip] = [ready] + keys + [last]


static func _build_clips() -> void:
	_build_bow()
	_build_shotgun()
	_build_harpoon()
	_build_staff()


static func _build_bow() -> void:
	var ready := _key(
		0.0, Ease.LINEAR, _v(4, -14), _v(3, 0), _v(14, 0), _v(-20, 0), _v(206, -34), _v(-62, -26)
	)
	_add_clip(
		&"bow",
		ready,
		[
			_key(
				0.44,
				Ease.OUT,
				_v(-12, -24),
				_v(-8, 5),
				_v(34, 0),
				_v(-36, 0),
				_v(222, 8),
				_v(-178, -16)
			),
			_key(
				0.5,
				Ease.LINEAR,
				_v(-13, -25),
				_v(-9, 5),
				_v(34, 0),
				_v(-36, 0),
				_v(222, 8),
				_v(-182, -16)
			),
			_key(
				0.62,
				Ease.OUT,
				_v(6, -16),
				_v(7, -5),
				_v(34, 0),
				_v(-36, 0),
				_v(226, 16),
				_v(-232, -2)
			),
			_key(
				0.78,
				Ease.OUT,
				_v(8, -15),
				_v(6, -2),
				_v(34, 0),
				_v(-36, 0),
				_v(224, 4),
				_v(-214, -20)
			),
		]
	)
	_add_clip(
		&"bow_skill",
		ready,
		[
			_key(
				0.3,
				Ease.OUT,
				_v(-10, -40),
				_v(-6, 5),
				_v(48, 0),
				_v(-54, 0),
				_v(218, 2),
				_v(-128, -18)
			),
			_key(
				0.5,
				Ease.SMOOTH,
				_v(-30, -56),
				_v(-15, 10),
				_v(62, 0),
				_v(-72, 0),
				_v(222, 18),
				_v(-196, -14)
			),
			_key(
				0.6,
				Ease.OUT,
				_v(-40, -20),
				_v(-16, -8),
				_v(50, 0),
				_v(-86, 0),
				_v(226, 34),
				_v(-240, 14)
			),
			_key(
				0.78,
				Ease.OUT,
				_v(-28, -26),
				_v(-8, -4),
				_v(50, 0),
				_v(-86, 0),
				_v(222, 14),
				_v(-224, -10)
			),
		]
	)


static func _build_shotgun() -> void:
	var ready := _key(
		0.0, Ease.LINEAR, _v(0, -14), _v(2, 0), _v(14, 0), _v(-20, 0), _v(52, -46), _v(122, -8)
	)
	_add_clip(
		&"shotgun",
		ready,
		[
			_key(
				0.4, Ease.OUT, _v(8, -24), _v(8, 2), _v(24, 0), _v(-30, 0), _v(64, -24), _v(122, 0)
			),
			_key(
				0.5,
				Ease.LINEAR,
				_v(9, -25),
				_v(9, 3),
				_v(24, 0),
				_v(-30, 0),
				_v(64, -24),
				_v(122, 0)
			),
			_key(
				0.6,
				Ease.OUT,
				_v(-30, -16),
				_v(-13, -7),
				_v(20, 0),
				_v(-36, 0),
				_v(12, -20),
				_v(126, 17)
			),
			_key(
				0.76,
				Ease.SMOOTH,
				_v(-20, -22),
				_v(-7, -2),
				_v(20, 0),
				_v(-36, 0),
				_v(26, -24),
				_v(124, 11)
			),
			# Works the breech: the front hand pulls back, then pushes home.
			_key(
				0.86, Ease.OUT, _v(-6, -28), _v(4, 5), _v(18, 0), _v(-30, 0), _v(40, -34), _v(78, 6)
			),
			_key(
				0.91,
				Ease.OUT,
				_v(4, -22),
				_v(6, 2),
				_v(16, 0),
				_v(-26, 0),
				_v(54, -42),
				_v(128, -10)
			),
		]
	)
	_add_clip(
		&"shotgun_skill",
		ready,
		[
			_key(
				0.16,
				Ease.OUT,
				_v(-4, -30),
				_v(-4, 3),
				_v(26, 0),
				_v(-34, 0),
				_v(30, -30),
				_v(122, 16)
			),
			_key(
				0.36,
				Ease.SMOOTH,
				_v(8, -48),
				_v(13, 5),
				_v(42, 0),
				_v(-56, 0),
				_v(60, -26),
				_v(122, 0)
			),
			_key(
				0.5,
				Ease.SMOOTH,
				_v(2, -54),
				_v(14, 7),
				_v(46, 0),
				_v(-62, 0),
				_v(50, -26),
				_v(122, -2)
			),
			_key(
				0.57,
				Ease.OUT,
				_v(-70, -20),
				_v(-28, -14),
				_v(30, 0),
				_v(-84, 0),
				_v(6, -22),
				_v(128, 27)
			),
			_key(
				0.76,
				Ease.OUT,
				_v(-58, -36),
				_v(-20, -6),
				_v(24, 0),
				_v(-84, 0),
				_v(14, -22),
				_v(126, 20)
			),
			_key(
				0.88,
				Ease.SMOOTH,
				_v(-22, -34),
				_v(2, 6),
				_v(20, 0),
				_v(-48, 0),
				_v(36, -38),
				_v(122, -6)
			),
		]
	)


static func _build_harpoon() -> void:
	var ready := _key(
		0.0, Ease.LINEAR, _v(0, -20), _v(4, 0), _v(22, 0), _v(-30, 0), _v(-18, -34), _v(126, 0)
	)
	# Three quick jabs: straight from the hip, rising from below, then down from the shoulder.
	_add_clip(
		&"harpoon_0",
		ready,
		[
			_key(
				0.42,
				Ease.OUT,
				_v(-30, -30),
				_v(-11, 4),
				_v(16, 0),
				_v(-38, 0),
				_v(-104, -22),
				_v(126, 0)
			),
			_key(
				0.5,
				Ease.LINEAR,
				_v(-28, -32),
				_v(-10, 4),
				_v(20, 0),
				_v(-38, 0),
				_v(-106, -22),
				_v(126, 0)
			),
			_key(
				0.6,
				Ease.OUT,
				_v(62, -46),
				_v(22, -8),
				_v(84, 0),
				_v(-64, 0),
				_v(72, -4),
				_v(118, 0)
			),
			_key(
				0.78,
				Ease.LINEAR,
				_v(66, -46),
				_v(22, -8),
				_v(84, 0),
				_v(-64, 0),
				_v(64, -4),
				_v(118, 0)
			),
		]
	)
	_add_clip(
		&"harpoon_1",
		ready,
		[
			_key(
				0.42,
				Ease.OUT,
				_v(-22, -48),
				_v(4, 2),
				_v(18, 0),
				_v(-44, 0),
				_v(-96, -66),
				_v(126, 7)
			),
			_key(
				0.5,
				Ease.LINEAR,
				_v(-20, -50),
				_v(5, 2),
				_v(22, 0),
				_v(-44, 0),
				_v(-98, -66),
				_v(126, 7)
			),
			_key(
				0.6,
				Ease.OUT,
				_v(66, -26),
				_v(16, -10),
				_v(80, 0),
				_v(-72, 4),
				_v(74, 14),
				_v(118, 3)
			),
			_key(
				0.78,
				Ease.LINEAR,
				_v(68, -28),
				_v(16, -10),
				_v(80, 0),
				_v(-72, 2),
				_v(66, 12),
				_v(118, 3)
			),
		]
	)
	_add_clip(
		&"harpoon_2",
		ready,
		[
			_key(
				0.42,
				Ease.OUT,
				_v(-36, -16),
				_v(-18, 6),
				_v(10, 4),
				_v(-40, 0),
				_v(-84, 44),
				_v(126, -7)
			),
			_key(
				0.5,
				Ease.LINEAR,
				_v(-34, -16),
				_v(-17, 6),
				_v(16, 6),
				_v(-40, 0),
				_v(-86, 44),
				_v(126, -7)
			),
			_key(
				0.6,
				Ease.OUT,
				_v(76, -58),
				_v(28, -14),
				_v(100, 0),
				_v(-66, 0),
				_v(78, 0),
				_v(116, -3)
			),
			_key(
				0.78,
				Ease.LINEAR,
				_v(80, -58),
				_v(28, -14),
				_v(100, 0),
				_v(-66, 0),
				_v(70, 0),
				_v(116, -3)
			),
		]
	)
	# Fifth thrust: a deep coil to the hip, then one long drive with the whole body behind it.
	_add_clip(
		&"harpoon_finisher",
		ready,
		[
			_key(
				0.4,
				Ease.OUT,
				_v(-44, -34),
				_v(-16, 6),
				_v(12, 0),
				_v(-44, 0),
				_v(-122, -26),
				_v(126, 0)
			),
			_key(
				0.5,
				Ease.LINEAR,
				_v(-42, -36),
				_v(-15, 6),
				_v(16, 0),
				_v(-44, 0),
				_v(-124, -26),
				_v(126, 0)
			),
			_key(
				0.6,
				Ease.OUT,
				_v(80, -50),
				_v(26, -10),
				_v(98, 0),
				_v(-72, 0),
				_v(86, -4),
				_v(120, 0)
			),
			_key(
				0.82,
				Ease.LINEAR,
				_v(84, -50),
				_v(26, -10),
				_v(98, 0),
				_v(-72, 0),
				_v(78, -4),
				_v(120, 0)
			),
		]
	)
	# Thunder Star: coil, hold the lance out through every slash, then plant it for the burst.
	_add_clip(
		&"harpoon_skill",
		ready,
		[
			_key(
				0.2,
				Ease.OUT,
				_v(-20, -44),
				_v(6, 2),
				_v(26, 0),
				_v(-50, 0),
				_v(-84, -30),
				_v(126, 5)
			),
			_key(
				0.5,
				Ease.SMOOTH,
				_v(-42, -70),
				_v(18, -6),
				_v(34, 0),
				_v(-76, 0),
				_v(-112, -16),
				_v(126, 0)
			),
			_key(
				0.512,
				Ease.OUT,
				_v(54, -50),
				_v(34, -18),
				_v(64, 10),
				_v(-128, 30),
				_v(74, 4),
				_v(116, 0)
			),
			_key(
				0.685,
				Ease.LINEAR,
				_v(54, -50),
				_v(34, -18),
				_v(64, 10),
				_v(-128, 30),
				_v(74, 4),
				_v(116, 0)
			),
			# The held breath before the burst: lance drawn back overhead.
			_key(
				0.7,
				Ease.OUT,
				_v(-22, -30),
				_v(-12, -6),
				_v(30, 0),
				_v(-56, 0),
				_v(-40, 40),
				_v(124, 14)
			),
			_key(
				0.728,
				Ease.LINEAR,
				_v(-28, -26),
				_v(-16, -8),
				_v(30, 0),
				_v(-56, 0),
				_v(-46, 46),
				_v(124, 16)
			),
			_key(
				0.742,
				Ease.OUT,
				_v(40, -72),
				_v(26, 2),
				_v(80, 0),
				_v(-76, 0),
				_v(62, -10),
				_v(118, -24)
			),
			_key(
				0.8,
				Ease.LINEAR,
				_v(38, -68),
				_v(24, 2),
				_v(80, 0),
				_v(-76, 0),
				_v(58, -10),
				_v(118, -22)
			),
		]
	)


static func _build_staff() -> void:
	var ready := _key(
		0.0, Ease.LINEAR, _v(0, -12), _v(0, 0), _v(12, 0), _v(-18, 0), _v(34, -62), _v(112, 34)
	)
	_add_clip(
		&"meteor_staff",
		ready,
		[
			_key(
				0.14,
				Ease.OUT,
				_v(8, -36),
				_v(12, 3),
				_v(18, 0),
				_v(-28, 0),
				_v(30, -84),
				_v(112, 6)
			),
			_key(
				0.4,
				Ease.SMOOTH,
				_v(-18, -8),
				_v(-10, -4),
				_v(20, 0),
				_v(-34, 0),
				_v(52, 26),
				_v(108, 70)
			),
			_key(
				0.5,
				Ease.OUT,
				_v(-28, -4),
				_v(-15, -6),
				_v(22, 4),
				_v(-36, 0),
				_v(34, 40),
				_v(104, 92)
			),
			_key(
				0.66,
				Ease.OUT,
				_v(44, -48),
				_v(22, -6),
				_v(62, 0),
				_v(-48, 0),
				_v(76, -30),
				_v(104, -14)
			),
			_key(
				0.8,
				Ease.SMOOTH,
				_v(42, -44),
				_v(19, -5),
				_v(62, 0),
				_v(-48, 0),
				_v(74, -30),
				_v(104, -10)
			),
		]
	)
	_add_clip(
		&"meteor_staff_skill",
		ready,
		[
			_key(
				0.14,
				Ease.OUT,
				_v(4, -62),
				_v(18, 5),
				_v(34, 0),
				_v(-44, 0),
				_v(22, -92),
				_v(112, -8)
			),
			_key(
				0.34,
				Ease.OUT,
				_v(-10, 12),
				_v(-12, -8),
				_v(26, 6),
				_v(-36, 6),
				_v(50, 52),
				_v(104, 80)
			),
			_key(
				0.5,
				Ease.SMOOTH,
				_v(-22, 16),
				_v(-18, -10),
				_v(26, 10),
				_v(-36, 8),
				_v(36, 62),
				_v(102, 98)
			),
			_key(
				0.66,
				Ease.OUT,
				_v(56, -76),
				_v(32, -8),
				_v(84, 0),
				_v(-66, 0),
				_v(78, -44),
				_v(104, -30)
			),
			_key(
				0.82,
				Ease.SMOOTH,
				_v(52, -70),
				_v(28, -6),
				_v(84, 0),
				_v(-66, 0),
				_v(76, -44),
				_v(104, -26)
			),
		]
	)
