class_name RepairEffect
extends Node3D
## Frames the building, lifts its painted fragments and celebrates the completed repair.

const ROOM_BANNER := preload("res://ui/room_banner/room_banner.gd")
const FRAGMENTS_SCRIPT := preload("res://gameplay/buildings/repair_fragments.gd")
const HAMMER_SOUND := preload("res://assets/audio/world/construction_hammer.wav")
const COMPLETE_SOUND := preload("res://assets/audio/world/construction_completed.wav")
const HAMMER_VOLUME_DB := -10.0
const COMPLETE_VOLUME_DB := -12.0
const CAMERA_FIT_PADDING := 1.65
const MIN_FOCUS_FOV_DEGREES := 12.0
const COMPLETION_TITLE := "RESTORATION COMPLETE"
const COMPLETION_COLOR := Color(1.0, 0.78, 0.32)
const GLOW_PROGRESS_PARAMETER := &"progress"
const GLOW_FADED_PROGRESS := 1.0
const WARMUP_KEY := "repair_effect"

@export_group("Camera")
@export_range(0.1, 2.0, 0.05, "suffix:s") var focus_seconds := 0.7
@export_range(0.3, 1.0, 0.01) var zoom_ratio := 0.52
@export_range(0.1, 2.0, 0.05, "suffix:s") var return_seconds := 0.75
@export_group("Completion")
@export_range(0.1, 2.0, 0.05, "suffix:s") var burst_seconds := 0.8
@export_range(0.0, 10.0, 0.1) var maximum_light_energy := 3.0

var _camera: Camera3D
var _camera_mode: Node.ProcessMode
var _camera_transform := Transform3D.IDENTITY
var _camera_zoom := 0.0
var _art: Sprite3D
var _art_was_visible := true
var _reveal: Callable
var _motion: Tween
var _actor_animator: AnimationPlayer
var _actor_animator_mode := Node.PROCESS_MODE_INHERIT
var _actor_spine: Node
var _actor_spine_mode := Node.PROCESS_MODE_INHERIT
var _playing := false
var _ui_hider := CinematicUiHider.new()

@onready var _fragments: FRAGMENTS_SCRIPT = $Fragments
@onready var _chips: CPUParticles3D = $Chips
@onready var _sparks: CPUParticles3D = $Sparks
@onready var _sound: AudioStreamPlayer3D = $Sound
@onready var _light: OmniLight3D = $Light
@onready var _ring: MeshInstance3D = $CompletionRing
@onready var _pillar: MeshInstance3D = $LightPillar
@onready var _dust: CPUParticles3D = $Dust
@onready var _motes: CPUParticles3D = $Motes


func _ready() -> void:
	_fragments.row_assembled.connect(_play_hammer_beat)


func _exit_tree() -> void:
	if _motion != null and _motion.is_valid():
		_motion.kill()
	_restore_camera()
	_restore_art()
	_release_actor()
	_ui_hider.restore()


func play(
	art: Sprite3D, reveal: Callable, building_title: String = "Building", actor: Player = null
) -> void:
	if _playing or not is_instance_valid(art):
		return
	_playing = true
	_art = art
	_art_was_visible = art.visible
	_reveal = reveal
	_camera = get_viewport().get_camera_3d()
	if not is_instance_valid(_camera):
		_restore_art()
		_playing = false
		return
	_capture_camera()
	# The building alone is on screen: HUD, prompts, sign cards and guide arrows wait.
	_ui_hider.hide_all(get_tree())
	_hold_actor_idle(actor)
	# The glow shader is first drawn here, while the camera moves, not at the final hammer blow.
	_set_glow_progress(GLOW_FADED_PROGRESS)
	_set_glow_visible(true)
	await _focus_camera().finished
	_set_glow_visible(false)
	_fragments.prepare(art, _camera, mini(1, art.hframes * art.vframes - 1))
	art.hide()
	_chips.restart()
	_motion = _tween()
	_motion.tween_method(
		_fragments.sample, 0.0, _fragments.get_duration(), _fragments.get_duration()
	)
	await _motion.finished
	_restore_art()
	_fragments.clear()
	_play_completion()
	ROOM_BANNER.announce(self, COMPLETION_TITLE, building_title, COMPLETION_COLOR, true)
	_motion = _tween().set_parallel()
	_motion.tween_method(_sample_burst, 0.0, 1.0, burst_seconds)
	_motion.tween_property(_camera, "global_transform", _camera_transform, return_seconds)
	_motion.tween_property(_camera, NodePath(_zoom_property()), _camera_zoom, return_seconds)
	await _motion.finished
	_restore_camera()
	_ui_hider.restore()
	# The banner keeps playing on its own: control returns as soon as the card appears.
	_release_actor()
	_playing = false


func get_warmup_key() -> String:
	return WARMUP_KEY


## Every look of a repair first shows in the middle of play, so the loading screen draws one of
## each ahead of time, together with the lettering of the closing card.
func get_warmup_visuals() -> Array[Node]:
	var visuals: Array[Node] = [_fragments.build_warmup_visual()]
	for source: Node3D in [_ring, _pillar, _chips, _dust, _sparks, _motes]:
		visuals.append(source.duplicate(0))
	visuals.append(ROOM_BANNER.build_warmup_label(COMPLETION_TITLE))
	return visuals


## The game is paused while the menu owns the tree, which would freeze Foxy mid-pose. Her
## animation nodes keep running and she idles until the repair ends.
func _hold_actor_idle(actor: Player) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(actor.visual):
		return
	var visual := actor.visual
	if is_instance_valid(visual.animation_player):
		_actor_animator = visual.animation_player
		_actor_animator_mode = _actor_animator.process_mode
		_actor_animator.process_mode = Node.PROCESS_MODE_ALWAYS
	_actor_spine = visual.get_node_or_null("SpineIdlePreview")
	if is_instance_valid(_actor_spine):
		_actor_spine_mode = _actor_spine.process_mode
		_actor_spine.process_mode = Node.PROCESS_MODE_ALWAYS
	visual.play_cinematic_idle_down(_camera)


func _release_actor() -> void:
	if is_instance_valid(_actor_animator):
		_actor_animator.process_mode = _actor_animator_mode
	if is_instance_valid(_actor_spine):
		_actor_spine.process_mode = _actor_spine_mode
	_actor_animator = null
	_actor_spine = null


func _capture_camera() -> void:
	_camera_transform = _camera.global_transform
	_camera_mode = _camera.process_mode
	_camera_zoom = (
		_camera.size if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL else _camera.fov
	)
	# Menus already pause gameplay. Freeze the follow script while our tween owns framing.
	_camera.process_mode = Node.PROCESS_MODE_DISABLED


func _focus_camera() -> Tween:
	var size_pixels := Vector2(_art.texture.get_size()) / Vector2(_art.hframes, _art.vframes)
	var scale_xy := Vector2(_art.global_basis.get_scale().x, _art.global_basis.get_scale().y)
	var size_meters := size_pixels * _art.pixel_size * scale_xy
	var center := (
		_art.global_position
		+ _camera.global_basis.x * _art.offset.x * _art.pixel_size * scale_xy.x
		+ _camera.global_basis.y * _art.offset.y * _art.pixel_size * scale_xy.y
	)
	var local_target := _camera.to_local(center)
	var focus := (
		_camera.global_position
		+ _camera.global_basis.x * local_target.x
		+ _camera.global_basis.y * local_target.y
	)
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(1.0, viewport_size.y)
	var fit_height := maxf(size_meters.y, size_meters.x / aspect) * CAMERA_FIT_PADDING
	var zoom := maxf(_camera_zoom * zoom_ratio, fit_height)
	if _camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		var fit_fov := rad_to_deg(2.0 * atan(fit_height * 0.5 / maxf(0.1, absf(local_target.z))))
		zoom = maxf(_camera_zoom * zoom_ratio, maxf(MIN_FOCUS_FOV_DEGREES, fit_fov))
	_motion = _tween().set_parallel()
	_motion.tween_property(_camera, "global_position", focus, focus_seconds)
	_motion.tween_property(_camera, NodePath(_zoom_property()), zoom, focus_seconds)
	return _motion


func _restore_camera() -> void:
	if not is_instance_valid(_camera):
		return
	_camera.global_transform = _camera_transform
	_camera.set(_zoom_property(), _camera_zoom)
	_camera.process_mode = _camera_mode
	_camera = null


func _restore_art() -> void:
	if not is_instance_valid(_art):
		return
	if _reveal.is_valid():
		_reveal.call()
		_reveal = Callable()
	_art.visible = _art_was_visible
	_art = null


func _zoom_property() -> StringName:
	return &"size" if _camera.projection == Camera3D.PROJECTION_ORTHOGONAL else &"fov"


func _tween() -> Tween:
	return (
		create_tween()
		. set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		. set_ignore_time_scale(true)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN_OUT)
	)


func _play_hammer_beat() -> void:
	_chips.restart()
	_dust.restart()
	_play_sound(HAMMER_SOUND, HAMMER_VOLUME_DB, randf_range(0.97, 1.04))


func _play_completion() -> void:
	_sparks.restart()
	_motes.restart()
	_sample_burst(0.0)
	_play_sound(COMPLETE_SOUND, COMPLETE_VOLUME_DB)


func _sample_burst(progress: float) -> void:
	_set_glow_progress(progress)
	_light.light_energy = maximum_light_energy * (1.0 - progress) * (1.0 - progress)
	_set_glow_visible(progress < 1.0)


## Both quads carry their own instance uniform, so one shader program serves ring and pillar.
func _set_glow_progress(progress: float) -> void:
	_ring.set_instance_shader_parameter(GLOW_PROGRESS_PARAMETER, progress)
	_pillar.set_instance_shader_parameter(GLOW_PROGRESS_PARAMETER, progress)


## Shown fully faded (invisible, additive) to compile the shader before the burst needs it.
func _set_glow_visible(glow_visible: bool) -> void:
	_ring.visible = glow_visible
	_pillar.visible = glow_visible


func _play_sound(stream: AudioStream, volume_db: float, pitch_scale: float = 1.0) -> void:
	_sound.stream = stream
	_sound.volume_db = volume_db
	_sound.pitch_scale = pitch_scale
	_sound.play()
