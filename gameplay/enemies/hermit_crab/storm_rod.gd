class_name StormRod
extends Node3D
## The broken lightning rod of a Stormshell: draws the crackle on its tip and owns every bolt
## its creature calls. Bolts are withdrawn if the owner dies.

const STORM_ARC_SOUND_DB := -14.0
const STORM_ARC_SOUND := preload("res://assets/audio/enemies/storm_arc.wav")
const CRACKLE := preload("res://assets/spine/enemies/Enemy_HermitCarb/stormshell/rod_crackle.png")
## Rig bone the rod artwork hangs from.
const ROD_BONE := "coral"
const CRACKLE_RENDER_PRIORITY := 4
## Pulls the crackle in front of the artwork without moving it on screen noticeably.
const CRACKLE_DEPTH_METERS := 0.15
const CRACKLE_FRAMES_PER_SECOND := 14.0
const STRIKE_COUNT := 3

## Harmless bolt that lands on the owner the first time the player sees it, wherever and
## however often it appears.
@export var arrival_profile: StormStrikeProfile
## Bolt of the triangle called by `call_triangle`.
@export var strike_profile: StormStrikeProfile
## Distance from the owner to each corner's centre. Above the strike radius, it leaves a safe
## spot beside the owner.
@export_range(0.5, 12.0, 0.1, "suffix:m") var triangle_radius_meters: float = 3.0

@export_group("Crackle")
## Height of the orb above the rod's bone, on screen, before the owner's art is scaled.
@export_range(0.0, 3.0, 0.01, "suffix:m") var orb_height_meters: float = 0.55
@export_range(0.001, 0.05, 0.001) var crackle_pixel_size: float = 0.008
## Crackle size while the owner roams, and at the moment the bolts land.
@export_range(0.1, 3.0, 0.05) var idle_crackle_scale: float = 0.45
@export_range(0.1, 3.0, 0.05) var charged_crackle_scale: float = 1.5

var _strikes: Array[StormStrike] = []
var _crackle: Sprite3D
var _seconds: float = 0.0
var _charge_seconds: float = 0.0
var _charge_target_seconds: float = 1.0

@onready var _owner_enemy := get_parent() as EnemyBase


func _ready() -> void:
	_crackle = Sprite3D.new()
	_crackle.name = "Crackle"
	_crackle.texture = CRACKLE
	_crackle.pixel_size = crackle_pixel_size
	_crackle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_crackle.shaded = false
	_crackle.render_priority = CRACKLE_RENDER_PRIORITY
	_crackle.top_level = true
	add_child(_crackle)
	_owner_enemy.died.connect(_on_owner_died)
	# Watched from the tree, not _process: a raid keeps the enemy disabled while it climbs out.
	if arrival_profile != null:
		get_tree().process_frame.connect(_strike_on_arrival)


func _process(delta: float) -> void:
	if not _owner_enemy.dead:
		_update_crackle(delta)


## True while any called bolt is still on its way down.
func is_charging() -> bool:
	return not _strikes.is_empty()


## A triangle around the owner, one corner towards Foxy.
func call_triangle() -> void:
	if strike_profile == null:
		push_error("StormRod: assign a strike profile.")
		return
	var towards := _owner_enemy.last_facing_direction
	if _owner_enemy.has_target():
		towards = _owner_enemy.target.global_position - _owner_enemy.global_position
	towards.y = 0.0
	towards = Vector3.BACK if towards.is_zero_approx() else towards.normalized()
	var points: Array[Vector3] = []
	for index in STRIKE_COUNT:
		var offset := towards.rotated(Vector3.UP, TAU * index / STRIKE_COUNT)
		points.append(_owner_enemy.global_position + offset * triangle_radius_meters)
	strike_points(points, strike_profile)


## Bolts that land together: one of them carries the thunder, shake and flash for all.
func strike_points(points: Array[Vector3], profile: StormStrikeProfile) -> void:
	if _owner_enemy.dead or profile == null or points.is_empty():
		return
	var parent := _strike_parent()
	var quiet := profile.duplicate() as StormStrikeProfile
	quiet.sound = null
	quiet.shake_pixels = 0.0
	quiet.screen_flash_opacity = 0.0
	if _strikes.is_empty():
		_charge_seconds = 0.0
		_charge_target_seconds = profile.telegraph_seconds
		get_node("/root/AudioManager").play_sfx_3d(
			STORM_ARC_SOUND, _owner_enemy.global_position, STORM_ARC_SOUND_DB, 1.0
		)
	for index in points.size():
		var strike := StormStrike.spawn(parent, points[index], profile if index == 0 else quiet)
		strike.struck.connect(_on_struck.bind(strike))
		_strikes.append(strike)


## Waits out the loading screen and pauses, then strikes once the owner is on screen.
func _strike_on_arrival() -> void:
	var manager := get_node("/root/GameManager")
	var camera := get_viewport().get_camera_3d()
	if (
		camera == null
		or get_tree().paused
		or manager.state != manager.State.PLAYING
		or not camera.is_position_in_frustum(_owner_enemy.global_position)
	):
		return
	get_tree().process_frame.disconnect(_strike_on_arrival)
	if not _owner_enemy.dead:
		StormStrike.spawn(_strike_parent(), _owner_enemy.global_position, arrival_profile)


func _strike_parent() -> Node:
	var scene := get_tree().current_scene
	return scene if is_instance_valid(scene) else get_tree().root


func _update_crackle(delta: float) -> void:
	var visual := _owner_enemy.visual
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(visual):
		return
	var bone: Variant = visual.get_bone_position(ROD_BONE)
	if bone == null:
		return
	_seconds += delta
	var art_scale := visual.global_basis.get_scale().y
	var view := camera.global_basis.orthonormalized()
	_crackle.global_position = (
		(bone as Vector3)
		+ view.y * orb_height_meters * art_scale
		+ view.z * CRACKLE_DEPTH_METERS * art_scale
	)
	var size := idle_crackle_scale
	if is_charging():
		_charge_seconds += delta
		var progress := clampf(_charge_seconds / _charge_target_seconds, 0.0, 1.0)
		size = lerpf(idle_crackle_scale, charged_crackle_scale, progress)
	# Jumps between turns instead of spinning smoothly, so it reads as electricity.
	var step := floorf(_seconds * CRACKLE_FRAMES_PER_SECOND)
	_crackle.scale = Vector3.ONE * size * art_scale * (1.0 + 0.15 * sin(step * 2.4))
	_crackle.flip_h = int(step) % 2 == 0
	_crackle.flip_v = int(step) % 3 == 0


func _on_struck(_hit_player: bool, _hit_enemies: int, strike: StormStrike) -> void:
	_strikes.erase(strike)


func _on_owner_died() -> void:
	for strike in _strikes:
		if is_instance_valid(strike):
			strike.cancel()
	_strikes.clear()
	_crackle.visible = false
