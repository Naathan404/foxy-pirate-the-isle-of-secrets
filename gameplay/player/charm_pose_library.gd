extends RefCounted
## Key poses of Foxy's Charm casts, in Spine units and degrees, drawn facing right.
##
## Charms share these moves: CHARM_CLIPS names the clip each cast phase of a Charm plays.
## A clip starts from whatever pose Foxy is in, so its keys only describe where to go. A held
## clip keeps its last pose until the next phase; the others finish by returning to idle.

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
	## Arm on the facing side: x angle (0 forward, 90 up), y reach as a share of the arm;
	## above 1 the arm stretches, which keeps the paws visible beside Foxy's big head.
	ARM_FRONT,
	## Other arm, with 180 pointing backward; keep it in 0..360 so it swings outside the body.
	ARM_BACK,
	## How far each arm has left the idle clip, 0..1: x front, y back.
	ARM_WEIGHT,
	## x: height of a hop, y: ears pinned back (negative) or perked up.
	LIFT,
}

const PART_COUNT := 8
const SNAP_OVERSHOOT := 1.4

const CHARM_CLIPS := {
	&"glacial_spikes": {&"windup": &"raise", &"slam": &"slam", &"recover": &"settle"},
	&"kraken_march": {&"windup": &"raise", &"slam": &"slam", &"recover": &"settle"},
	&"dead_mans_anchor": {&"cast": &"raise", &"land": &"slam_settle", &"recall": &"yank"},
	&"meteor_strike": {&"windup": &"call_sky", &"release": &"drop_sky", &"recover": &"settle"},
	&"arrow_rain": {&"volley": &"volley", &"finish": &"settle"},
	&"abyssal_whirlpool": {&"channel": &"gather", &"release": &"burst"},
	&"dead_mans_salute": {&"channel": &"gather", &"release": &"burst"},
	&"buckshot_salvo": {&"windup": &"gather", &"release": &"burst"},
	&"devil_contract": {&"windup": &"gather", &"release": &"burst"},
	&"crescent_cleave": {&"active": &"slash", &"recover": &"settle"},
	&"shadow_lunge": {&"active": &"lunge", &"recover": &"settle"},
	&"tide_grapple":
	{
		&"active": &"throw",
		&"latch": &"haul",
		&"miss": &"reel",
		&"retract": &"reel",
		&"recover": &"settle",
	},
}

static var _clips: Dictionary[StringName, Dictionary] = {}


static func get_clip_name(charm_id: StringName, phase: StringName) -> StringName:
	return CHARM_CLIPS.get(charm_id, {}).get(phase, &"")


## `seconds`: natural length. `held`: stays on the last key. `stretches`: a duration asked for
## by the Charm replaces the natural length. `tremble`: shake while the pose is held.
static func get_clip(clip: StringName) -> Dictionary:
	if _clips.is_empty():
		_build_clips()
	return _clips[clip]


static func rest_pose() -> PackedVector2Array:
	return _pose(_v(0, 0), _v(0, 0), _v(0, 0), _v(0, 0), _v(-70, 0.95), _v(250, 0.95))


## The pose at `progress` of a clip entered from the pose `from`.
static func sample(
	clip: StringName, from: PackedVector2Array, progress: float
) -> PackedVector2Array:
	var keys: Array = get_clip(clip).keys
	var previous := {"time": 0.0, "pose": from}
	var next: Dictionary = keys[0]
	for index in range(1, keys.size()):
		if progress <= float(next.time):
			break
		previous = next
		next = keys[index]
	var span := maxf(0.0001, float(next.time) - float(previous.time))
	var share := _ease(next.ease, clampf((progress - float(previous.time)) / span, 0.0, 1.0))
	var pose := PackedVector2Array()
	for part in PART_COUNT:
		pose.append((previous.pose[part] as Vector2).lerp(next.pose[part], share))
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


static func _v(x: float, y: float) -> Vector2:
	return Vector2(x, y)


static func _pose(
	hip: Vector2,
	tilt: Vector2,
	front_foot: Vector2,
	back_foot: Vector2,
	front_arm: Vector2,
	back_arm: Vector2,
	weight := Vector2.ZERO,
	lift := Vector2.ZERO
) -> PackedVector2Array:
	return PackedVector2Array([hip, tilt, front_foot, back_foot, front_arm, back_arm, weight, lift])


## A key that moves both arms.
static func _key(
	time: float,
	ease_kind: Ease,
	hip: Vector2,
	tilt: Vector2,
	feet: Vector2,
	front_arm: Vector2,
	back_arm: Vector2,
	lift := Vector2.ZERO
) -> Dictionary:
	# `feet` is the stance: x steps the front foot forward, y the back foot backward.
	var pose := _pose(
		hip, tilt, _v(feet.x, 0), _v(-feet.y, 0), front_arm, back_arm, Vector2.ONE, lift
	)
	return {"time": time, "ease": ease_kind, "pose": pose}


static func _add(
	clip: StringName,
	seconds: float,
	keys: Array,
	held: bool,
	stretches: bool = true,
	tremble: float = 0.0
) -> void:
	if not held:
		keys.append({"time": 1.0, "ease": Ease.SMOOTH, "pose": rest_pose()})
	_clips[clip] = {
		"seconds": seconds,
		"keys": keys,
		"held": held,
		"stretches": stretches,
		"tremble": tremble,
	}


static func _build_clips() -> void:
	_add(&"settle", 0.2, [], false)
	_build_slams()
	_build_sky_calls()
	_build_bursts()
	_build_strikes()
	_build_grapple()


## Heave both paws overhead, then bring them down hard: Glacial Spikes, Kraken, the anchor.
static func _build_slams() -> void:
	_add(
		&"raise",
		0.3,
		[
			_key(
				0.3,
				Ease.OUT,
				_v(0, -34),
				_v(8, 6),
				_v(20, 22),
				_v(-25, 0.8),
				_v(205, 0.8),
				_v(0, -8)
			),
			_key(
				1.0,
				Ease.SMOOTH,
				_v(-6, 14),
				_v(-10, -10),
				_v(18, 22),
				_v(24, 2.4),
				_v(158, 2.8),
				_v(10, 14)
			),
		],
		true,
		true,
		1.5
	)
	var hit := _key(
		1.0, Ease.SNAP, _v(12, -66), _v(17, 10), _v(40, 42), _v(-38, 1.6), _v(218, 1.6), _v(0, -24)
	)
	_add(&"slam", 0.16, [hit], true)
	_add(
		&"slam_settle",
		0.5,
		[
			_key(
				0.24,
				Ease.SNAP,
				_v(12, -66),
				_v(17, 10),
				_v(40, 42),
				_v(-38, 1.6),
				_v(218, 1.6),
				_v(0, -24)
			),
			_key(
				0.6,
				Ease.LINEAR,
				_v(12, -62),
				_v(15, 8),
				_v(40, 42),
				_v(-36, 1.6),
				_v(216, 1.6),
				_v(0, -16)
			),
		],
		false
	)


## One paw points at the sky to call something down: Meteor Strike, Arrow Rain.
static func _build_sky_calls() -> void:
	_add(
		&"call_sky",
		0.3,
		[
			_key(
				0.3,
				Ease.OUT,
				_v(-4, -30),
				_v(6, 5),
				_v(18, 20),
				_v(-35, 0.7),
				_v(200, 0.8),
				_v(0, -6)
			),
			_key(
				1.0,
				Ease.SNAP,
				_v(-10, 8),
				_v(-11, -14),
				_v(20, 24),
				_v(33, 2.6),
				_v(215, 0.85),
				_v(6, 16)
			),
		],
		true,
		true,
		1.5
	)
	_add(
		&"drop_sky",
		0.18,
		[
			_key(
				1.0,
				Ease.SNAP,
				_v(16, -40),
				_v(13, 8),
				_v(36, 34),
				_v(-18, 1.6),
				_v(160, 0.95),
				_v(0, -18)
			),
		],
		true,
		false
	)
	# Replayed for every arrow: a quick tug down and back up to the sky.
	_add(
		&"volley",
		0.16,
		[
			_key(
				0.4,
				Ease.OUT,
				_v(-4, -24),
				_v(0, -4),
				_v(20, 24),
				_v(20, 2.0),
				_v(212, 0.9),
				_v(0, -10)
			),
			_key(
				1.0,
				Ease.SNAP,
				_v(-10, 6),
				_v(-10, -13),
				_v(20, 24),
				_v(34, 2.6),
				_v(215, 0.85),
				_v(5, 12)
			),
		],
		true,
		false
	)


## Hug the power in, then fling it out: Salute, Buckshot, Whirlpool, Devil's Contract.
static func _build_bursts() -> void:
	_add(
		&"gather",
		0.22,
		[
			_key(
				0.45,
				Ease.OUT,
				_v(0, -26),
				_v(4, 2),
				_v(22, 26),
				_v(-5, 0.9),
				_v(185, 0.9),
				_v(0, 4)
			),
			_key(
				1.0,
				Ease.SMOOTH,
				_v(0, -52),
				_v(11, 9),
				_v(28, 32),
				_v(-48, 0.55),
				_v(228, 0.55),
				_v(0, -20)
			),
		],
		true,
		false,
		3.5
	)
	_add(
		&"burst",
		0.42,
		[
			_key(
				0.24,
				Ease.SNAP,
				_v(0, 18),
				_v(-12, -12),
				_v(30, 34),
				_v(16, 2.3),
				_v(164, 2.3),
				_v(22, 20)
			),
			_key(
				0.62,
				Ease.SMOOTH,
				_v(0, -8),
				_v(-6, -6),
				_v(30, 34),
				_v(8, 2.1),
				_v(172, 2.1),
				_v(0, 8)
			),
		],
		false
	)


static func _build_strikes() -> void:
	# Coil with the front paw behind, then sweep it across the whole front.
	_add(
		&"slash",
		0.16,
		[
			_key(
				0.3,
				Ease.OUT,
				_v(-34, -34),
				_v(-10, 4),
				_v(20, 30),
				_v(155, 0.9),
				_v(215, 0.85),
				_v(0, 8)
			),
			_key(
				1.0,
				Ease.SNAP,
				_v(40, -46),
				_v(20, 3),
				_v(70, 46),
				_v(-12, 1.6),
				_v(196, 1.6),
				_v(0, -20)
			),
		],
		true
	)
	_add(
		&"lunge",
		0.22,
		[
			_key(
				0.3,
				Ease.OUT,
				_v(34, -68),
				_v(24, -4),
				_v(84, 70),
				_v(2, 1.6),
				_v(188, 1.6),
				_v(0, -30)
			),
			_key(
				1.0,
				Ease.LINEAR,
				_v(44, -64),
				_v(28, -6),
				_v(92, 76),
				_v(6, 1.6),
				_v(182, 1.6),
				_v(10, -32)
			),
		],
		true
	)


static func _build_grapple() -> void:
	_add(
		&"throw",
		0.2,
		[
			_key(
				0.28,
				Ease.OUT,
				_v(-30, -28),
				_v(-10, 3),
				_v(24, 30),
				_v(140, 0.75),
				_v(200, 0.8),
				_v(0, 6)
			),
			_key(
				0.6,
				Ease.SNAP,
				_v(32, -32),
				_v(16, -4),
				_v(64, 42),
				_v(8, 1.6),
				_v(204, 0.95),
				_v(0, -14)
			),
			_key(
				1.0,
				Ease.LINEAR,
				_v(30, -32),
				_v(14, -4),
				_v(64, 42),
				_v(10, 1.6),
				_v(204, 0.95),
				_v(0, -14)
			),
		],
		true
	)
	var pulled := _key(
		1.0, Ease.OUT, _v(-34, -44), _v(-16, 5), _v(52, 30), _v(14, 0.6), _v(352, 0.45), _v(0, -26)
	)
	_add(&"haul", 0.14, [pulled], true, false, 2.0)
	_add(
		&"reel",
		0.16,
		[
			_key(
				1.0,
				Ease.SMOOTH,
				_v(-8, -26),
				_v(-4, 2),
				_v(30, 26),
				_v(-20, 0.6),
				_v(235, 0.8),
				_v(0, -4)
			),
		],
		true
	)
	_add(
		&"yank",
		0.34,
		[
			_key(
				0.3,
				Ease.OUT,
				_v(14, -38),
				_v(12, 4),
				_v(40, 36),
				_v(5, 1.6),
				_v(330, 0.9),
				_v(0, -8)
			),
			_key(
				0.62,
				Ease.SNAP,
				_v(-42, -34),
				_v(-18, -4),
				_v(44, 34),
				_v(120, 0.6),
				_v(195, 0.9),
				_v(8, -26)
			),
		],
		false
	)
