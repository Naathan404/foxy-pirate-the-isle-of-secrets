extends Node3D
## Pico's Spine artwork: standing, flying, landing and talking in the mood of each line.
## The rig's origin is between the feet, so the root stays planted where Pico stands.

## The wings pull down once per loop of the flying clip.
signal wings_flapped

const PICO_MOODS := preload("res://gameplay/npcs/pico/pico_moods.gd")
## Loaded at run time: autoloads preload Pico's scene, and a clean checkout parses them before the
## Spine importers exist, so a direct reference would fail the first import (and CI).
const SKELETON_PATH := "res://assets/spine/pico/pico_skeleton.tres"
const IDLE_CLIP := &"idle"
const FLY_CLIP := &"fly"
const LAND_CLIP := &"land"
const TALK_CLIPS: Dictionary[PICO_MOODS.Mood, StringName] = {
	PICO_MOODS.Mood.NORMAL: &"talk",
	PICO_MOODS.Mood.BORED: &"talk_bored",
	PICO_MOODS.Mood.SAD: &"talk_sad",
	PICO_MOODS.Mood.SURPRISED: &"talk_surprised",
}
## Into the landing clip: when the feet reach the ground, and when Pico stands up again.
const TOUCHDOWN_SECONDS := 0.4
const LANDING_SETTLED_SECONDS := 0.72
## Into the flying clip: when the raised wings start to push down.
const DOWNSTROKE_SECONDS := 0.27
const MIX_SECONDS := 0.16
const LANDING_MIX_SECONDS := 0.08
## One- or two-word lines still get a whole gesture instead of a twitch.
const MIN_TALK_SECONDS := 0.8
## From the feet to the crown of the hat, without its feathers, in rig units.
const STANDING_HEIGHT_UNITS := 805.0
const SPINE_SHADOW_OFF := 0

## Kept across rooms, so only the first Pico of the session reads it from disk.
static var _skeleton_data: Resource

var body_height_meters := 1.6:
	set(value):
		body_height_meters = value
		if is_instance_valid(_spine):
			_spine.set("pixel_size", value / STANDING_HEIGHT_UNITS)
var facing_right := false
var opacity := 1.0:
	set(value):
		opacity = value
		if is_instance_valid(_spine):
			_spine.get_skeleton().set_color(Color(1.0, 1.0, 1.0, value))

var _spine: Node3D
var _clip: StringName
var _entry: RefCounted
var _clip_seconds := 0.0


func _ready() -> void:
	_spine = build_spine()
	if _spine == null:
		return
	add_child(_spine)
	body_height_meters = body_height_meters
	_play(IDLE_CLIP, true, 0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(_spine):
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		# The artist drew Pico facing right.
		var mirror := Basis.from_scale(Vector3(1.0 if facing_right else -1.0, 1.0, 1.0))
		_spine.global_basis = camera.global_basis.orthonormalized() * mirror
	if _entry == null:
		return
	var seconds: float = _entry.get_animation_time()
	if _clip == FLY_CLIP and _clip_seconds < DOWNSTROKE_SECONDS and seconds >= DOWNSTROKE_SECONDS:
		wings_flapped.emit()
	_clip_seconds = seconds


## A detached copy of the artwork; the effect warm-up draws one before Pico first appears.
func build_spine() -> Node3D:
	if not ClassDB.class_exists("SpineSprite3D"):
		push_error("Pico's artwork requires the spine-godot extension")
		return null
	if _skeleton_data == null:
		_skeleton_data = load(SKELETON_PATH)
	var spine := ClassDB.instantiate("SpineSprite3D") as Node3D
	spine.name = "Spine"
	spine.set("skeleton_data_res", _skeleton_data)
	# The soft ground shadow in Pico's scene follows her height; a cast one would double it.
	spine.set("shadow_casting", SPINE_SHADOW_OFF)
	spine.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	SpineGroundDepth.apply_to(spine)
	return spine


func fly() -> void:
	_play(FLY_CLIP, true)


## Start this `TOUCHDOWN_SECONDS` before the root reaches the ground.
func land() -> void:
	_play(LAND_CLIP, false, LANDING_MIX_SECONDS)


func rest() -> void:
	if _entry == null:
		return
	if _clip == LAND_CLIP and not _entry.is_complete():
		return
	if _clip in TALK_CLIPS.values() and _entry.get_track_time() < MIN_TALK_SECONDS:
		return
	_play(IDLE_CLIP, true)


func talk(mood: PICO_MOODS.Mood) -> void:
	if _clip == LAND_CLIP and _clip_seconds < LANDING_SETTLED_SECONDS:
		return
	_play(TALK_CLIPS[mood], true)


func _play(clip: StringName, looping: bool, mix_seconds: float = MIX_SECONDS) -> void:
	if clip == _clip or not is_instance_valid(_spine):
		return
	_clip = clip
	_clip_seconds = 0.0
	_entry = _spine.get_animation_state().set_animation(clip, looping, 0)
	if _entry == null:
		push_error("Pico's artwork has no clip named %s" % clip)
		return
	_entry.set_mix_duration(mix_seconds)
