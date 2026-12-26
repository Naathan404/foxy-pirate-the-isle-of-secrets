class_name BlubberbeardVisual
extends Node3D
## Draws Captain Blubberbeard with his Spine skeleton and keeps it in step with the fight.
## The boss owns every timing: wind-ups are posed from `windup_progress` and the other clips from
## the time spent in them, so retuning a skill never desynchronises the artwork.
## Phase one uses the `p1` art, phase two the `p2` art and the final phase the `p3` skins on the
## `p2` clips.

enum Pose { IDLE, WINDUP, ACTIVE, STAGGERED, RECOVERY }
enum Clip {
	IDLE,
	MOVE,
	BARREL_THROW,
	INFLATE_WINDUP,
	INFLATE_BURST,
	INFLATE_RECOVER,
	ANCHOR_WINDUP,
	ANCHOR_SLAM,
	SKYDIVE_LAUNCH,
	SKYDIVE_ASCEND,
	SKYDIVE_GLIDE,
	SKYDIVE_LOCK,
	SKYDIVE_DIVE,
	SKYDIVE_IMPACT,
	WHIRLWIND_WINDUP,
	WHIRLWIND_SPIN,
	WHIRLWIND_BRAKE,
	VENOM_SPIT,
	VENOM_RECOVER,
	THUNDER_WINDUP,
	THUNDER_CHANNEL,
	THUNDER_RECOVER,
	POWER_UP,
	PHASE_SHIFT,
	COUNTER_SHOCK,
	STAGGERED,
	HIT,
	DEATH,
}
enum View { FRONT, SIDE, BACK }

const THROW_RELEASE_PROGRESS := 0.35
## The throw is over here; the body already returns to its stance for the rest of the step.
const THROW_SETTLE_PROGRESS := 0.96
const RECOVERY_ANIMATION_TIME := 0.45
const HURT_DURATION := 0.65
const HURT_FLASH_DURATION := 0.22
const ENRAGED_SCALE := 1.1
## Growth of the collision body while the spikes are held. The artwork swells on its own.
const SPIKY_HOLD_SCALE := 1.32

const UPDATE_MANUAL := 2
const PHYSICS_NONE := 0
const SHADOW_DOUBLE_SIDED := 2
const BODY_TRACK := 0
const AURA_TRACK := 1
const AURA_ACTION := "phase3_fx_loop"
const SHIFT_SKIN := "p1_to_p2_front"
const SHIFT_ANIMATION := "transition/phase1_to_phase2"
## Second of the shift clip at which the body swaps from the first form to the second.
const SHIFT_SWAP_SECONDS := 0.9
const VIEW_NAMES: Dictionary[View, String] = {
	View.FRONT: "front", View.SIDE: "side", View.BACK: "back"
}
## Bones and slots carry the view they belong to, such as `p1f_barrel`.
const VIEW_LETTERS: Dictionary[View, String] = {View.FRONT: "f", View.SIDE: "s", View.BACK: "b"}
const ACTIONS: Dictionary[Clip, String] = {
	Clip.IDLE: "idle",
	Clip.MOVE: "move",
	Clip.BARREL_THROW: "barrel_throw",
	Clip.INFLATE_WINDUP: "inflate_windup",
	Clip.INFLATE_BURST: "inflate_burst",
	Clip.INFLATE_RECOVER: "inflate_burst",
	Clip.ANCHOR_WINDUP: "anchor_windup",
	Clip.ANCHOR_SLAM: "anchor_slam",
	Clip.SKYDIVE_LAUNCH: "skydive_launch",
	Clip.SKYDIVE_ASCEND: "skydive_launch",
	Clip.SKYDIVE_GLIDE: "skydive_glide",
	Clip.SKYDIVE_LOCK: "skydive_lock",
	Clip.SKYDIVE_DIVE: "skydive_dive",
	Clip.SKYDIVE_IMPACT: "skydive_impact",
	Clip.WHIRLWIND_WINDUP: "whirlwind_windup",
	Clip.WHIRLWIND_SPIN: "whirlwind_spin",
	Clip.WHIRLWIND_BRAKE: "whirlwind_brake",
	Clip.VENOM_SPIT: "venom_spit",
	Clip.VENOM_RECOVER: "venom_spit",
	Clip.THUNDER_WINDUP: "thunder",
	Clip.THUNDER_CHANNEL: "thunder",
	Clip.THUNDER_RECOVER: "thunder",
	Clip.COUNTER_SHOCK: "counter_shock",
	Clip.STAGGERED: "stagger",
	Clip.HIT: "hit",
	Clip.DEATH: "death",
}
## Clips that play a slice of their animation over the wind-up: Vector2(from, to) in seconds.
const WINDUP_SLICES: Dictionary[Clip, Vector2] = {
	Clip.INFLATE_WINDUP: Vector2(0.0, 1.05),
	Clip.ANCHOR_WINDUP: Vector2(0.0, 0.76),
	Clip.SKYDIVE_LAUNCH: Vector2(0.0, 0.55),
	Clip.WHIRLWIND_WINDUP: Vector2(0.0, 1.205),
	Clip.VENOM_SPIT: Vector2(0.0, 0.84),
	Clip.THUNDER_WINDUP: Vector2(0.0, 0.8),
}
## Clips that stretch a slice of their animation over the whole recovery.
const RECOVERY_SLICES: Dictionary[Clip, Vector2] = {
	Clip.INFLATE_RECOVER: Vector2(0.9, 1.75),
	Clip.ANCHOR_SLAM: Vector2(0.0, 0.55),
	Clip.SKYDIVE_IMPACT: Vector2(0.0, 1.45),
	Clip.WHIRLWIND_BRAKE: Vector2(0.0, 2.0),
	Clip.VENOM_RECOVER: Vector2(0.84, 1.89),
	Clip.THUNDER_RECOVER: Vector2(3.1, 4.7),
}
const THROW_START_SECONDS := 0.2
const THROW_RELEASE_SECONDS := 0.646
const THROW_END_SECONDS := 1.01
const ASCEND_START_SECONDS := 0.57
const INFLATE_HOLD := Vector2(0.3, 0.9)
const THUNDER_CHANNEL_LOOP := Vector2(0.8, 2.6)
const THUNDER_PULSE := Vector2(2.6, 3.1)
const STAGGER_LOOP := Vector2(0.65, 1.85)
const STAGGER_END_SECONDS := 2.7
const INTRO_ANIMATION := "p1_front/intro"
const INTRO_SECONDS := 3.3
const TEMPEST_ANIMATION := "p2_front/phase3_enter"
const TEMPEST_SECONDS := 2.6
const SHIFT_SLICE := Vector2(0.5, 2.1)
const SHIFT_SECONDS := 1.15
## Length of the whole shift clip, which a cutscene plays from start to end.
const SHIFT_FULL_SECONDS := 2.85
const DEATH_SPEED := 1.15
const DEATH_HOLD_SECONDS := 2.05
const DEATH_FADE_SECONDS := 0.45
const DEATH_FADE_COLOR := Color(1.0, 0.85, 0.35, 0.0)

## Ground one walk cycle (two steps) covers, in Spine units, before the stride is widened.
const STRIDE_UNITS := 192.0
## Longer steps than authored, so the feet keep up with the boss without a hurried shuffle.
const STRIDE_WIDENING := 1.35
## Walk cycles a second. The lower end keeps a heavy tread, the upper end stops the legs blurring.
const CADENCE_RANGE := Vector2(1.2, 2.3)
## Share of the speed that must point away from the facing before the walk plays backwards.
const BACKPEDAL_RATIO := 0.25
const STRIDE_BONES: Array[String] = ["ik_leg_left", "ik_leg_right"]
## Soft patch under the soles; the sun's shadow falls aside and leaves the feet looking afloat.
const CONTACT_SHADOW_METERS := Vector2(2.3, 1.1)
const CONTACT_SHADOW_PIXELS := 64
const CONTACT_SHADOW_COLOR := Color(0.05, 0.02, 0.08, 0.55)
const CONTACT_SHADOW_LIFT_METERS := 0.03
## Height at which a leap has faded the patch away.
const CONTACT_SHADOW_FADE_HEIGHT := 4.0
const MIX_SECONDS := 0.12
## Blows land at once; only a sliver of blending hides the pose jump.
const IMPACT_MIX_SECONDS := 0.03
const IMPACT_CLIPS: Array[Clip] = [Clip.INFLATE_BURST, Clip.ANCHOR_SLAM, Clip.SKYDIVE_IMPACT]
const HIT_FLASH_COLOR := Color(0.75, 0.62, 0.55)
const SHAKE_RADIANS_PER_SECOND := 40.0
const IMPACT_TILT_RATIO := 0.35
## Screen-sideways share of the facing needed to turn the artwork around.
const MIRROR_THRESHOLD := 0.15
## A new view must win by this much, so circling near a diagonal does not flicker.
const VIEW_SWITCH_RATIO := 1.2
## Drawn by the whirlwind rig instead, where the anchor really hits.
const RIG_OWNED_PARTS: Array[String] = ["anchor", "anchor_glow", "chain", "whirl_trail"]
## Mouth of the venom globs, in metres at a boss size of 1.
const VENOM_FORWARD_METERS := 0.717
const VENOM_HEIGHT_METERS := 1.275
## Where a barrel leaves when a form has no barrel bone.
const FALLBACK_HAND_HEIGHT_METERS := 4.0

@export var skeleton_data: Resource
## World units per Spine unit. The second form is drawn larger, so each has its own size; both
## keep the height the fight was tuned for.
@export_range(0.0005, 0.02, 0.00001) var first_form_pixel_size: float = 0.00453
@export_range(0.0005, 0.02, 0.00001) var second_form_pixel_size: float = 0.00305
## Raises the artwork so the soles meet the sand.
@export_range(-1.0, 1.0, 0.01, "suffix:m") var lift_meters: float = 0.05
## Depth gap between slots. Too small and the face loses the depth test against the head.
@export_range(0.0005, 0.02, 0.0005) var slot_depth_offset: float = 0.002

var pose: Pose = Pose.IDLE
var clip: Clip = Clip.IDLE
var view: View = View.FRONT
var mirrored: bool = false
var moving: bool = false:
	set(value):
		if value:
			# Physics owns recovery's end. A walk cannot retain a planted-foot pose.
			if _dying or _is_shifting():
				moving = false
				return
			_hit_clip_left = 0.0
			_burst_left = 0.0
			pose = Pose.IDLE
		moving = value
		if pose == Pose.IDLE and not _is_shifting() and not _dying:
			_set_clip(_rest_clip())
var windup_progress: float = 0.0:
	set(value):
		windup_progress = value
		if (
			pose == Pose.WINDUP
			and not _dying
			and clip == Clip.BARREL_THROW
			and windup_progress >= THROW_SETTLE_PROGRESS
		):
			_set_clip(_rest_clip())
var airborne_height: float = 0.0
var enraged: bool = false
## Storm-charged look of the final phase.
var final_form: bool = false
## Which half of the walk cycle is playing, so dust can rise as each foot lands.
var step_index: int = 0

var _spine: Node3D
var _contact_shadow: Sprite3D
var _skin: String = ""
var _animation: String = ""
var _entry: Object
var _form_slots: Dictionary[String, Array] = {}
var _kind: int = 0
var _clip_time: float = 0.0
## Progress through the walk cycle, driven by the ground covered.
var _stride_phase: float = 0.0
## A cutscene is driving the phase shift through `windup_progress`.
var _shift_scripted: bool = false
var _clock: float = 0.0
var _hit_flash: float = 0.0
var _flash_applied: bool = false
var _hit_clip_left: float = 0.0
var _hit_clip_duration: float = HURT_DURATION
var _burst_left: float = 0.0
var _pulse_left: float = 0.0
var _recovery_duration: float = RECOVERY_ANIMATION_TIME
var _stagger_duration: float = 1.25
var _spin_angle_rad: float = 0.0
var _tempest_revealed: bool = false
var _facing: Vector3 = Vector3.BACK
var _size_scale: float = 1.0
var _tint: Color = Color.WHITE
var _dying: bool = false
var _impact_left: float = 0.0
var _impact_duration: float = 0.0
var _impact_power: float = 0.0


func _ready() -> void:
	_create_spine()
	_create_contact_shadow()
	_apply_pose(0.0)


func _process(delta: float) -> void:
	var step := maxf(0.0, delta)
	if not _dying:
		var hitstop := get_node_or_null("/root/HitstopController")
		if hitstop != null and hitstop.is_frozen(get_parent() as BossBase):
			return
		_advance_state(step)
		_advance_stride(step)
	else:
		_clip_time += step
	_apply_pose(step)


func set_base_size_scale(size_scale: float) -> void:
	_size_scale = clampf(size_scale, 0.4, 2.5)


func get_active_size_multiplier() -> float:
	var mult := ENRAGED_SCALE if enraged else 1.0
	if pose == Pose.ACTIVE and clip == Clip.INFLATE_BURST:
		mult *= SPIKY_HOLD_SCALE
	return mult


## Name of the Spine animation on the body, such as `p2_side/move`.
func get_spine_animation() -> String:
	return _animation


func begin_windup(kind: int) -> void:
	_kind = kind
	windup_progress = 0.0
	_burst_left = 0.0
	_hit_clip_left = 0.0
	_tempest_revealed = _tempest_revealed or final_form
	pose = Pose.WINDUP
	match kind:
		BlubberbeardSkillData.Kind.POWDER_BARREL:
			_set_clip(Clip.BARREL_THROW)
		BlubberbeardSkillData.Kind.SKY_DIVE:
			_set_clip(Clip.SKYDIVE_LAUNCH)
		BlubberbeardSkillData.Kind.SPIKY_INFLATION:
			_set_clip(Clip.INFLATE_WINDUP)
		BlubberbeardSkillData.Kind.ANCHOR_SLAM:
			_set_clip(Clip.ANCHOR_WINDUP)
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
			_set_clip(Clip.WHIRLWIND_WINDUP)
		BlubberbeardSkillData.Kind.VENOM_SPIT:
			_set_clip(Clip.VENOM_SPIT)
		BlubberbeardSkillData.Kind.THUNDER_RINGS:
			_set_clip(Clip.THUNDER_WINDUP)
		_:
			_set_clip(Clip.IDLE)


## Starts a clip the boss holds while its attack runs.
func begin_active(next_clip: Clip) -> void:
	pose = Pose.ACTIVE
	_burst_left = 0.0
	_pulse_left = 0.0
	_set_clip(next_clip)


## `angle_rad` is the anchor arm's heading; the hauling body turns with it.
func set_spin_angle(angle_rad: float) -> void:
	_spin_angle_rad = angle_rad


## The body jolts as one band of the Thunder Rings strikes.
func pulse_thunder() -> void:
	_pulse_left = THUNDER_PULSE.y - THUNDER_PULSE.x


## Cutscene pose of the captain gathering power; `progress` goes from 0 to 1.
func show_power_up(progress: float) -> void:
	# The second form arrives with the shift clip; the other forms gather power.
	if enraged and not final_form:
		_drive_phase_shift(progress)
		return
	if clip != Clip.POWER_UP:
		begin_windup(BlubberbeardSkillData.Kind.SPIKY_INFLATION)
		_set_clip(Clip.POWER_UP)
	windup_progress = progress


func _drive_phase_shift(progress: float) -> void:
	if clip != Clip.PHASE_SHIFT:
		pose = Pose.IDLE
		_set_clip(Clip.PHASE_SHIFT)
	_shift_scripted = progress < 1.0
	windup_progress = progress
	# The shift ends with the cutscene, not with its own clock.
	_clip_time = 0.0 if _shift_scripted else SHIFT_SECONDS


func begin_counter_shock() -> void:
	_burst_left = 0.0
	pose = Pose.WINDUP
	_set_clip(Clip.COUNTER_SHOCK)


func begin_spike_burst(hold_duration: float = 1.25) -> void:
	_hit_clip_left = 0.0
	begin_active(Clip.INFLATE_BURST)
	_burst_left = maxf(0.4, hold_duration)


func face_direction(direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if not flat.is_zero_approx():
		_facing = flat.normalized()
	_update_view()


func begin_recovery(kind: int, duration: float = RECOVERY_ANIMATION_TIME) -> void:
	airborne_height = 0.0
	_hit_clip_left = 0.0
	_burst_left = 0.0
	_recovery_duration = maxf(RECOVERY_ANIMATION_TIME, duration)
	pose = Pose.RECOVERY
	match kind:
		BlubberbeardSkillData.Kind.SKY_DIVE:
			_set_clip(Clip.SKYDIVE_IMPACT)
		BlubberbeardSkillData.Kind.SPIKY_INFLATION:
			_set_clip(Clip.INFLATE_RECOVER)
		BlubberbeardSkillData.Kind.ANCHOR_SLAM:
			_set_clip(Clip.ANCHOR_SLAM)
		BlubberbeardSkillData.Kind.ANCHOR_WHIRLWIND:
			_set_clip(Clip.WHIRLWIND_BRAKE)
		BlubberbeardSkillData.Kind.VENOM_SPIT:
			_set_clip(Clip.VENOM_RECOVER)
		BlubberbeardSkillData.Kind.THUNDER_RINGS:
			_set_clip(Clip.THUNDER_RECOVER)
		_:
			_rest()


## The change of form only shows its clip when no attack is running; otherwise the body swaps
## under the phase flash and the attack goes on.
func set_enraged(value: bool) -> void:
	var transforms := value and not enraged
	enraged = value
	_hit_flash = HURT_FLASH_DURATION
	if not transforms or final_form or not pose in [Pose.IDLE, Pose.RECOVERY]:
		return
	pose = Pose.IDLE
	_set_clip(Clip.PHASE_SHIFT)


func flash_hit() -> void:
	_hit_flash = HURT_FLASH_DURATION
	impact(0.1, 0.3)
	_hit_clip_duration = (
		HURT_FLASH_DURATION if pose in [Pose.WINDUP, Pose.ACTIVE] else HURT_DURATION
	)
	_hit_clip_left = _hit_clip_duration


func begin_staggered(duration_seconds: float) -> void:
	airborne_height = 0.0
	_hit_clip_left = 0.0
	_burst_left = 0.0
	_stagger_duration = maxf(0.2, duration_seconds)
	pose = Pose.STAGGERED
	_set_clip(Clip.STAGGERED)
	impact(0.18, 0.32)


func impact(power: float, duration: float) -> void:
	_impact_power = clampf(power, 0.0, 0.5)
	_impact_duration = maxf(duration, 0.01)
	_impact_left = _impact_duration


func play_death(finished: Callable) -> void:
	_dying = true
	_hit_flash = 0.0
	_hit_clip_left = 0.0
	_impact_left = 0.0
	airborne_height = 0.0
	_set_clip(Clip.DEATH)
	_clip_time = 0.0
	_apply_pose(0.0)
	var tween := create_tween()
	tween.tween_interval(DEATH_HOLD_SECONDS)
	tween.tween_property(self, "_tint", DEATH_FADE_COLOR, DEATH_FADE_SECONDS).set_ease(
		Tween.EASE_IN
	)
	tween.tween_callback(finished)


func get_barrel_release_world_position() -> Vector3:
	return _get_bone_position("barrel")


## Hand that swings the anchor chain.
func get_anchor_hand_world_position() -> Vector3:
	return _get_bone_position("arm_anchor_hand")


func get_venom_release_world_position() -> Vector3:
	var root_position := (
		(get_parent() as Node3D).global_position if get_parent() is Node3D else global_position
	)
	return (
		root_position
		+ _facing * (VENOM_FORWARD_METERS * _size_scale)
		+ Vector3.UP * (VENOM_HEIGHT_METERS * _size_scale)
	)


func _rest() -> void:
	pose = Pose.IDLE
	if not _is_shifting():
		_set_clip(_rest_clip())


func _rest_clip() -> Clip:
	return Clip.MOVE if moving else Clip.IDLE


func _is_shifting() -> bool:
	return clip == Clip.PHASE_SHIFT and _clip_time < SHIFT_SECONDS


func _set_clip(next_clip: Clip) -> void:
	if clip == next_clip:
		return
	clip = next_clip
	_clip_time = 0.0
	_update_view()


func _advance_state(step: float) -> void:
	_clock += step
	_clip_time += step
	_hit_flash = maxf(0.0, _hit_flash - step)
	_hit_clip_left = maxf(0.0, _hit_clip_left - step)
	_impact_left = maxf(0.0, _impact_left - step)
	_pulse_left = maxf(0.0, _pulse_left - step)
	if _burst_left > 0.0:
		_burst_left = maxf(0.0, _burst_left - step)
		if _burst_left <= 0.0:
			pose = Pose.RECOVERY
			_recovery_duration = RECOVERY_ANIMATION_TIME
			_set_clip(Clip.INFLATE_RECOVER)
	elif pose == Pose.RECOVERY and _clip_time >= _recovery_duration:
		_rest()
	elif pose == Pose.STAGGERED and _clip_time >= _stagger_duration:
		_rest()
	elif pose == Pose.IDLE:
		_rest()


func _create_spine() -> void:
	_spine = ClassDB.instantiate("SpineSprite3D") as Node3D
	if _spine == null:
		push_error("BlubberbeardVisual: the spine-godot extension is missing.")
		return
	_spine.name = "Spine"
	_spine.set("skeleton_data_res", skeleton_data)
	_spine.set("update_mode", UPDATE_MANUAL)
	_spine.set("shadow_casting", SHADOW_DOUBLE_SIDED)
	_spine.set("slot_depth_offset", slot_depth_offset)
	add_child(_spine)
	_spine.connect("before_world_transforms_change", _widen_stride)
	_spine.connect("world_transforms_changed", _apply_slot_overrides)


func _create_contact_shadow() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.45, 1.0])
	gradient.colors = PackedColorArray([CONTACT_SHADOW_COLOR, Color(CONTACT_SHADOW_COLOR, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = CONTACT_SHADOW_PIXELS
	texture.height = CONTACT_SHADOW_PIXELS
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	_contact_shadow = Sprite3D.new()
	_contact_shadow.name = "ContactShadow"
	_contact_shadow.texture = texture
	_contact_shadow.axis = Vector3.AXIS_Y
	_contact_shadow.pixel_size = 1.0 / CONTACT_SHADOW_PIXELS
	_contact_shadow.position.y = CONTACT_SHADOW_LIFT_METERS
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


## Lies flat under the boss, shrinking away as he leaps.
func _place_contact_shadow() -> void:
	var grounded := clampf(1.0 - airborne_height / CONTACT_SHADOW_FADE_HEIGHT, 0.0, 1.0)
	_contact_shadow.visible = grounded > 0.0 and not _dying
	_contact_shadow.scale = (
		Vector3(CONTACT_SHADOW_METERS.x, 1.0, CONTACT_SHADOW_METERS.y)
		* Vector3(_size_scale * grounded, 1.0, _size_scale * grounded)
	)


func _apply_pose(step: float) -> void:
	if not is_instance_valid(_spine):
		return
	_update_view()
	var shown := clip
	if _hit_clip_left > 0.0 and pose in [Pose.IDLE, Pose.RECOVERY] and not _is_shifting():
		shown = Clip.HIT
	_apply_animation(shown)
	if _entry != null:
		_entry.set_track_time(_resolve_clip_seconds(shown))
	_apply_transform()
	_spine.get_skeleton().set_color(_tint)
	_spine.call("update_skeleton", step)


func _apply_animation(shown: Clip) -> void:
	var animation := _resolve_animation(shown)
	var skin := _resolve_skin(shown)
	var changes_skin := skin != _skin
	if changes_skin:
		_skin = skin
		_spine.get_skeleton().set_skin_by_name(skin)
		_spine.get_animation_state().clear_tracks()
	elif animation == _animation:
		return
	# Parts hidden or recoloured by the last clip return to their authored state.
	_spine.get_skeleton().set_to_setup_pose()
	_animation = animation
	_entry = _spine.get_animation_state().set_animation(animation, false, BODY_TRACK)
	if _entry == null:
		push_warning("BlubberbeardVisual: no Spine clip '%s'." % animation)
		return
	# The track time is set every frame, so the state itself only advances the blends.
	_entry.set_time_scale(0.0)
	var mix := IMPACT_MIX_SECONDS if shown in IMPACT_CLIPS else MIX_SECONDS
	_entry.set_mix_duration(0.0 if changes_skin else mix)
	if changes_skin and skin.begins_with("p3"):
		_spine.get_animation_state().set_animation(
			"p2_%s/%s" % [VIEW_NAMES[view], AURA_ACTION], true, AURA_TRACK
		)


## Turns the legs as fast as the sand passes underneath, so the feet do not glide.
func _advance_stride(delta: float) -> void:
	var body := get_parent() as CharacterBody3D
	if clip != Clip.MOVE or body == null:
		return
	var velocity := Vector3(body.velocity.x, 0.0, body.velocity.z)
	var speed := velocity.length()
	var stride := STRIDE_UNITS * STRIDE_WIDENING * _resolve_pixel_size() * _size_scale
	var cadence := clampf(speed / stride, CADENCE_RANGE.x, CADENCE_RANGE.y)
	if velocity.dot(_facing) < -BACKPEDAL_RATIO * speed:
		cadence = -cadence
	_stride_phase = fposmod(_stride_phase + cadence * delta, 1.0)
	step_index = int(_stride_phase * 2.0)


## Runs after the clip is keyed and before the legs are solved.
func _widen_stride(_sprite: Node) -> void:
	if clip != Clip.MOVE:
		return
	for part in STRIDE_BONES:
		var bone = _spine.get_skeleton().find_bone(_part_name(part))
		if bone == null:
			continue
		var rest: float = bone.get_data().get_setup_pose().get_x()
		var pose = bone.get_pose()
		pose.set_x(rest + (pose.get_x() - rest) * STRIDE_WIDENING)


func _resolve_animation(shown: Clip) -> String:
	match shown:
		Clip.PHASE_SHIFT:
			return SHIFT_ANIMATION
		Clip.POWER_UP:
			return TEMPEST_ANIMATION if enraged else INTRO_ANIMATION
	var animation := "%s_%s/%s" % [_form(), VIEW_NAMES[view], ACTIONS[shown]]
	if _has_animation(animation):
		return animation
	# The first form has no clip for skills it never uses.
	return "%s_%s/idle" % [_form(), VIEW_NAMES[view]]


func _resolve_skin(shown: Clip) -> String:
	if shown == Clip.PHASE_SHIFT:
		return SHIFT_SKIN
	var prefix := "p3" if final_form and _tempest_revealed else _form()
	return "%s_%s" % [prefix, VIEW_NAMES[view]]


func _form() -> String:
	return "p2" if enraged else "p1"


func _has_animation(animation: String) -> bool:
	return skeleton_data != null and skeleton_data.find_animation(animation) != null


## Second of the Spine animation to show for the time spent in the clip.
func _resolve_clip_seconds(shown: Clip) -> float:
	if WINDUP_SLICES.has(shown):
		var slice := WINDUP_SLICES[shown]
		return lerpf(slice.x, slice.y, clampf(windup_progress, 0.0, 1.0))
	if RECOVERY_SLICES.has(shown):
		var slice := RECOVERY_SLICES[shown]
		return lerpf(slice.x, slice.y, clampf(_clip_time / _recovery_duration, 0.0, 1.0))
	var seconds := _clip_time
	match shown:
		Clip.BARREL_THROW:
			seconds = _throw_seconds()
		Clip.SKYDIVE_ASCEND:
			seconds = ASCEND_START_SECONDS + _clip_time
		Clip.WHIRLWIND_SPIN:
			# The clip opens with the anchor on screen left, half a turn from the arm's zero.
			seconds = wrapf(_spin_angle_rad / TAU - 0.5, 0.0, 1.0) * _animation_seconds()
		Clip.INFLATE_BURST:
			seconds = _loop_within(_clip_time, INFLATE_HOLD)
		Clip.THUNDER_CHANNEL:
			seconds = _loop_within(THUNDER_CHANNEL_LOOP.x + _clip_time, THUNDER_CHANNEL_LOOP)
			if _pulse_left > 0.0:
				seconds = THUNDER_PULSE.y - _pulse_left
		Clip.STAGGERED:
			var exit_seconds := STAGGER_END_SECONDS - STAGGER_LOOP.y
			var until_end := _stagger_duration - _clip_time
			seconds = _loop_within(_clip_time, STAGGER_LOOP)
			if until_end < exit_seconds:
				seconds = STAGGER_END_SECONDS - maxf(0.0, until_end)
		Clip.POWER_UP:
			seconds = windup_progress * (TEMPEST_SECONDS if enraged else INTRO_SECONDS)
		Clip.PHASE_SHIFT:
			seconds = lerpf(SHIFT_SLICE.x, SHIFT_SLICE.y, minf(_clip_time / SHIFT_SECONDS, 1.0))
			if _shift_scripted:
				seconds = windup_progress * SHIFT_FULL_SECONDS
		Clip.HIT:
			seconds = (1.0 - _hit_clip_left / _hit_clip_duration) * _animation_seconds()
		Clip.DEATH:
			seconds = _clip_time * DEATH_SPEED
		Clip.MOVE:
			seconds = _stride_phase * _animation_seconds()
		Clip.IDLE:
			seconds = fmod(_clock, _animation_seconds())
	return seconds


func _throw_seconds() -> float:
	if windup_progress < THROW_RELEASE_PROGRESS:
		return lerpf(
			THROW_START_SECONDS, THROW_RELEASE_SECONDS, windup_progress / THROW_RELEASE_PROGRESS
		)
	return remap(
		minf(windup_progress, 1.0),
		THROW_RELEASE_PROGRESS,
		1.0,
		THROW_RELEASE_SECONDS,
		THROW_END_SECONDS
	)


func _animation_seconds() -> float:
	return maxf(_entry.get_animation_end(), 0.01) if _entry != null else 1.0


## Plays up to `span.y` once, then repeats the span.
func _loop_within(seconds: float, span: Vector2) -> float:
	return seconds if seconds < span.y else span.x + fmod(seconds - span.x, span.y - span.x)


## Faces the camera like a billboard, standing on the boss's feet.
func _apply_transform() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var facing := (
		camera.global_basis.orthonormalized() if is_instance_valid(camera) else Basis.IDENTITY
	)
	var squash := 0.0
	if _impact_left > 0.0:
		squash = _impact_power * _impact_left / _impact_duration
		facing = facing.rotated(
			facing.z, sin(_clock * SHAKE_RADIANS_PER_SECOND) * squash * IMPACT_TILT_RATIO
		)
	var body_scale := _size_scale * Vector3(1.0 + squash, 1.0 - squash, 1.0)
	_spine.set("pixel_size", _resolve_pixel_size())
	if mirrored:
		body_scale.x = -body_scale.x
	_spine.position = Vector3.UP * (lift_meters * _size_scale + airborne_height)
	_spine.global_basis = facing * Basis.from_scale(body_scale)
	_place_contact_shadow()


func _resolve_pixel_size() -> float:
	var shows_first_form := not enraged
	if clip == Clip.PHASE_SHIFT and _is_shifting():
		shows_first_form = _resolve_clip_seconds(clip) < SHIFT_SWAP_SECONDS
	return first_form_pixel_size if shows_first_form else second_form_pixel_size * ENRAGED_SCALE


## Runs after the clip is posed and before its mesh is built.
func _apply_slot_overrides(_sprite: Node) -> void:
	if clip == Clip.WHIRLWIND_SPIN and enraged:
		for part in RIG_OWNED_PARTS:
			var slot = _spine.get_skeleton().find_slot(_part_name(part))
			if slot != null:
				slot.get_applied_pose().set_color(Color.TRANSPARENT)
	if _hit_flash <= 0.0 and not _flash_applied:
		return
	_flash_applied = _hit_flash > 0.0
	var flash := HIT_FLASH_COLOR * (_hit_flash / HURT_FLASH_DURATION)
	for slot in _get_form_slots():
		var slot_pose = slot.get_applied_pose()
		slot_pose.set_has_dark_color(_flash_applied)
		slot_pose.set_dark_color(Color(flash.r, flash.g, flash.b))


## Body slots of the form on show, so a hit flash touches a fifth of the skeleton.
func _get_form_slots() -> Array:
	var prefix := _part_name("")
	if _form_slots.has(prefix):
		return _form_slots[prefix]
	var slots := []
	for slot in _spine.get_skeleton().get_slots():
		var slot_name: String = slot.get_data().get_name()
		if slot_name.begins_with(prefix) and not "_fx_" in slot_name:
			slots.append(slot)
	_form_slots[prefix] = slots
	return slots


func _part_name(part: String) -> String:
	return "%s%s_%s" % [_form(), VIEW_LETTERS[view], part]


func _get_bone_position(part: String) -> Vector3:
	var bone = (
		_spine.get_skeleton().find_bone(_part_name(part)) if is_instance_valid(_spine) else null
	)
	if bone == null:
		return global_position + Vector3.UP * (FALLBACK_HAND_HEIGHT_METERS * _size_scale)
	var bone_pose = bone.get_applied_pose()
	# Spine's y axis points down.
	var local := Vector3(bone_pose.get_world_x(), -bone_pose.get_world_y(), 0.0)
	return _spine.to_global(local * float(_spine.get("pixel_size")))


func _update_view() -> void:
	var direction := _get_screen_direction()
	var side := absf(direction.x)
	var depth := absf(direction.z)
	if view == View.SIDE:
		side *= VIEW_SWITCH_RATIO
	else:
		depth *= VIEW_SWITCH_RATIO
	var wanted := View.SIDE if side > depth else (View.BACK if direction.z < 0.0 else View.FRONT)
	if not _has_view(wanted):
		wanted = View.FRONT
	view = wanted
	if absf(direction.x) > MIRROR_THRESHOLD:
		# The front and side art look left, the back art looks right.
		mirrored = direction.x > 0.0


func _has_view(wanted: View) -> bool:
	if clip in [Clip.PHASE_SHIFT, Clip.POWER_UP]:
		return wanted == View.FRONT
	if _hit_clip_left > 0.0 and pose in [Pose.IDLE, Pose.RECOVERY]:
		return wanted == View.FRONT
	return _has_animation("%s_%s/%s" % [_form(), VIEW_NAMES[wanted], ACTIONS[clip]])


func _get_screen_direction() -> Vector3:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if not is_instance_valid(camera):
		return _facing
	var camera_right := camera.global_basis.x
	var camera_back := camera.global_basis.z
	camera_right.y = 0.0
	camera_back.y = 0.0
	if camera_right.is_zero_approx() or camera_back.is_zero_approx():
		return _facing
	return Vector3(
		_facing.dot(camera_right.normalized()), 0.0, _facing.dot(camera_back.normalized())
	)
