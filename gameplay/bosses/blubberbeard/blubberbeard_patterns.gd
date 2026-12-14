class_name BlubberbeardPatterns
extends Node
## The captain's attacks that draw a shape on the arena: Thunder Rings, the Tidal Quake's geyser
## waves, the Powder Show's star of barrels and the Thunder Spiral. Only the rings keep him
## rooted; the rest run on their own, so he attacks on top of them.

const THUNDER_RINGS = preload("res://gameplay/bosses/blubberbeard/blubberbeard_thunder_rings.gd")
const QUAKE_PROFILE: StormStrikeProfile = preload(
	"res://world/gimmick/storm/profiles/blubberbeard_quake_geyser.tres"
)
const GEYSER_SOUND := preload("res://assets/audio/world/water_geyser.wav")
const BOSS_EFFECTS := preload("res://gameplay/bosses/boss_effects.gd")

## Geysers per wave, inner to outer. Each wave is turned half a gap from the one before.
const QUAKE_COUNTS: Array[int] = [6, 8, 11]
const QUAKE_RADII: Array[float] = [3.4, 6.8, 10.2]
const QUAKE_FIRST_WARNING_SECONDS := 0.75
const QUAKE_WAVE_GAP_SECONDS := 0.36

## Wide enough that no two blast circles of the show touch.
const SHOW_STAR_RADIUS_METERS := 5.8
const SHOW_CENTER_RADIUS_SCALE := 1.2
## Star points in the order they blow: the stroke of a five-pointed star.
const SHOW_ORDER: Array[int] = [0, 2, 4, 1, 3]
const SHOW_FIRST_BLAST_SECONDS := 1.15
const SHOW_BLAST_GAP_SECONDS := 0.22
const SHOW_CENTER_BLAST_SECONDS := 2.55
## Turns of the star tried to fit it onto the shore.
const SHOW_TURN_TRIES := 8

const ANCHOR_DISTANCE_METERS := 4.2
const ANCHOR_PLACEMENT_TURNS := 8
const ANCHOR_BREAK_STAGGER_SECONDS := 3.0

const REFLECTED_BARREL_DAMAGE_HP := 8.0
const REFLECTED_BARREL_STAGGER_SECONDS := 1.2
## Keeps returned barrels from pinning the captain down.
const REFLECTED_BARREL_STAGGER_COOLDOWN_SECONDS := 6.0

const BEAT_SHAKE_PIXELS := 13.0
const BEAT_SHAKE_SECONDS := 0.28
const BEAT_FLASH_OPACITY := 0.16
const BEAT_FLASH_SECONDS := 0.16
const BEAT_VOLUME_DB := -3.0
const BEAT_RING_COLOR := Color(0.55, 0.92, 1.0, 0.85)

var rings: BlubberbeardThunderRings

var _boss: BlubberbeardBoss
var _strikes: Array[StormStrike] = []
var _wheel: BlubberbeardLightningWheel
var _beats: Array[Tween] = []
var _busy_left := 0.0
var _reflect_stagger_cooldown_left := 0.0


## The existing pose each pattern borrows.
static func pose_kind(kind: int) -> int:
	match kind:
		BlubberbeardSkillData.Kind.TIDAL_QUAKE:
			return BlubberbeardSkillData.Kind.SKY_DIVE
		BlubberbeardSkillData.Kind.POWDER_SHOW:
			return BlubberbeardSkillData.Kind.POWDER_BARREL
		BlubberbeardSkillData.Kind.THUNDER_SPIRAL:
			return BlubberbeardSkillData.Kind.ANCHOR_SLAM
	return kind


func setup(owner_boss: BlubberbeardBoss) -> void:
	_boss = owner_boss
	rings = THUNDER_RINGS.new()
	rings.name = "ThunderRings"
	add_child(rings)
	rings.setup(owner_boss)


func _physics_process(delta: float) -> void:
	_busy_left = maxf(0.0, _busy_left - delta)
	_reflect_stagger_cooldown_left = maxf(0.0, _reflect_stagger_cooldown_left - delta)


## A barrel Foxy knocked back goes off against the captain's belly.
func take_reflected_barrel() -> void:
	if _boss.dead or not is_instance_valid(_boss.target):
		return
	var damage := DamageContext.new()
	damage.source = _boss.target
	damage.source_team = CombatTeams.PLAYER
	damage.base_amount_hp = REFLECTED_BARREL_DAMAGE_HP
	damage.amount_hp = REFLECTED_BARREL_DAMAGE_HP
	damage.tag = &"reflected_barrel"
	if _boss.receive_damage(damage) <= 0.0 or _reflect_stagger_cooldown_left > 0.0:
		return
	if _boss.stagger_from_pattern(REFLECTED_BARREL_STAGGER_SECONDS):
		_reflect_stagger_cooldown_left = REFLECTED_BARREL_STAGGER_COOLDOWN_SECONDS


## Seconds until everything set loose has finished.
func busy_seconds() -> float:
	if is_instance_valid(_wheel):
		return maxf(_busy_left, _wheel.remaining_seconds())
	return _busy_left


func is_wheel_active() -> bool:
	return is_instance_valid(_wheel) and not _wheel.is_queued_for_deletion()


## True while geysers or show barrels are still marked on the ground.
func has_ground_zones() -> bool:
	return _busy_left > 0.0


## Sets a pattern loose that needs no further tending.
func launch(skill: BlubberbeardSkillData) -> void:
	match skill.kind:
		BlubberbeardSkillData.Kind.POWDER_SHOW:
			_begin_show(skill)
		BlubberbeardSkillData.Kind.THUNDER_SPIRAL:
			_plant_wheel(skill)


## Stops the rings. `withdraw` also removes everything set loose: waves still on their way and
## the lightning wheel. Returns true when the rings were cut short.
func cancel(withdraw: bool) -> bool:
	var cut_rings := rings.is_running()
	if cut_rings:
		rings.cancel()
	if not withdraw:
		return cut_rings
	_busy_left = 0.0
	if is_wheel_active():
		_wheel.dismiss()
	for strike: Variant in _strikes:
		if is_instance_valid(strike):
			(strike as StormStrike).cancel()
	_strikes.clear()
	for beat: Tween in _beats:
		beat.kill()
	_beats.clear()
	return cut_rings


## Sends geyser waves out from where the boss landed.
func launch_quake(center: Vector3, skill: BlubberbeardSkillData) -> void:
	var profile := QUAKE_PROFILE.duplicate() as StormStrikeProfile
	profile.player_damage_hp = skill.damage
	var turn := randf() * TAU
	var warning := QUAKE_FIRST_WARNING_SECONDS
	for wave: int in QUAKE_COUNTS.size():
		var count := QUAKE_COUNTS[wave]
		turn += PI / float(count)
		for index: int in count:
			var angle := turn + TAU * float(index) / float(count)
			var at := center + Vector3(cos(angle), 0.0, sin(angle)) * QUAKE_RADII[wave]
			_strike(at, profile, warning)
		_add_beat(warning, center, QUAKE_RADII[wave], 1.0 - 0.1 * float(wave))
		warning += QUAKE_WAVE_GAP_SECONDS
	_busy_left = warning


func _begin_show(skill: BlubberbeardSkillData) -> void:
	if not is_instance_valid(_boss.target):
		return
	_busy_left = SHOW_CENTER_BLAST_SECONDS
	var center := _boss.target.global_position
	center.y = _boss.get_ground_y()
	var turn := _star_turn(center)
	for order: int in SHOW_ORDER.size():
		var at := _star_point(center, turn, SHOW_ORDER[order])
		# Points over the sea are left out, never squeezed in against the others.
		if _boss.crosses_boundary(at):
			continue
		var fuse := SHOW_FIRST_BLAST_SECONDS + SHOW_BLAST_GAP_SECONDS * float(order)
		_boss.barrage.spawn_barrel(at, false, fuse, skill.radius)
	var finale := _boss.barrage.spawn_barrel(
		center, false, SHOW_CENTER_BLAST_SECONDS, skill.radius * SHOW_CENTER_RADIUS_SCALE
	)
	if finale != null:
		finale.set("reflectable", false)
	_boss.visual.impact(0.14, 0.14)
	_boss.feedback.emit_skill_cue(&"barrel_launch", _boss.global_position)


func _plant_wheel(skill: BlubberbeardSkillData) -> void:
	var at := _anchor_spot(
		Vector3(_boss.global_position.x, _boss.get_ground_y(), _boss.global_position.z)
	)
	_wheel = BlubberbeardLightningWheel.new()
	_wheel.setup(_boss)
	_wheel.damage_hp = skill.damage
	_wheel.broken.connect(_on_anchor_broken, CONNECT_DEFERRED)
	# The room storm holds its fire while the wheel turns.
	_wheel.ended.connect(_boss.channel_ended.emit)
	_boss.get_parent().add_child(_wheel)
	_wheel.global_position = at
	_boss.channel_started.emit()
	_boss.feedback.anchor_slam(at, BlubberbeardLightningWheel.PULSE_RADIUS_METERS)


## The turn of the star that keeps the most of its points on the shore.
func _star_turn(center: Vector3) -> float:
	var best_turn := 0.0
	var best_points := -1
	for attempt: int in SHOW_TURN_TRIES:
		var turn := TAU / float(SHOW_ORDER.size()) * float(attempt) / float(SHOW_TURN_TRIES)
		var points := 0
		for point: int in SHOW_ORDER:
			if not _boss.crosses_boundary(_star_point(center, turn, point)):
				points += 1
		if points > best_points:
			best_turn = turn
			best_points = points
	return best_turn


func _star_point(center: Vector3, turn: float, point: int) -> Vector3:
	var angle := -PI * 0.5 + turn + TAU * float(point) / float(SHOW_ORDER.size())
	return center + Vector3(cos(angle), 0.0, sin(angle)) * SHOW_STAR_RADIUS_METERS


## Towards Foxy when there is shore enough, otherwise the first free side.
func _anchor_spot(feet: Vector3) -> Vector3:
	var toward := Vector3.BACK
	if is_instance_valid(_boss.target):
		var to_target := _boss.target.global_position - feet
		to_target.y = 0.0
		if not to_target.is_zero_approx():
			toward = to_target.normalized()
	for turn: int in ANCHOR_PLACEMENT_TURNS:
		var side := toward.rotated(Vector3.UP, TAU * float(turn) / float(ANCHOR_PLACEMENT_TURNS))
		var at := feet + side * ANCHOR_DISTANCE_METERS
		if not _boss.crosses_boundary(at):
			return at
	return feet + toward * ANCHOR_DISTANCE_METERS


## Points over the sea are left out: nobody can stand there to be hit.
func _strike(at: Vector3, profile: StormStrikeProfile, warning_seconds: float) -> void:
	if _boss.crosses_boundary(at):
		return
	_strikes = _strikes.filter(func(strike: Variant) -> bool: return is_instance_valid(strike))
	_strikes.append(StormStrike.spawn(_boss.get_parent(), at, profile, warning_seconds))


func _add_beat(after_seconds: float, at: Vector3, radius: float, pitch: float) -> void:
	var beat := create_tween()
	beat.tween_interval(after_seconds)
	beat.tween_callback(
		func() -> void:
			CharmFeel.sound(_boss, GEYSER_SOUND, at, BEAT_VOLUME_DB, pitch)
			CharmFeel.shake(_boss, BEAT_SHAKE_PIXELS, BEAT_SHAKE_SECONDS)
			CharmFeel.flash(_boss, BEAT_RING_COLOR, BEAT_FLASH_OPACITY, BEAT_FLASH_SECONDS)
			BOSS_EFFECTS.shockwave(_boss.get_parent(), at, radius + 1.0, BEAT_RING_COLOR)
	)
	_beats = _beats.filter(func(tween: Tween) -> bool: return tween.is_valid())
	_beats.append(beat)


func _on_anchor_broken() -> void:
	_boss.stagger_from_pattern(ANCHOR_BREAK_STAGGER_SECONDS)
