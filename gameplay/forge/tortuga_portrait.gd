class_name TortugaPortrait
extends Control
## Live portrait from the same skeleton as the world NPC; remains animated during shop pause.

signal forge_finished

const SKELETON_PATH := "res://assets/spine/master_tortuga/tortuga_skeleton.tres"
const PORTRAIT_CLIP := "talk_idle"
const PREPARE_CLIP := "talk_to_forge"
const FORGE_CLIP := "forge"
const RETURN_CLIP := "put_down_talk"
## Tools and effects may leave the portrait crop; they must not shrink the character.
const FRAMING_EXCLUDED_SLOTS: Array[String] = [
	"anvil",
	"sword",
	"tongs_bottom",
	"tongs_top",
	"hammer",
	"spark_1",
	"spark_2",
	"spark_3",
	"spark_4",
	"spark_5",
	"spark_6",
	"fx_dust_L",
	"fx_dust_R",
	"fx_ring",
	"fx_flash",
]
const PORTRAIT_MARGIN := 0.92
const SPINE_PHYSICS_NONE := 0

@export_range(0.0, 0.5, 0.01, "suffix:s") var mix_seconds: float = 0.16

var _working := false
var _request_version := 0
var _spine: Node2D
var _bounds: Rect2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	if not ClassDB.class_exists("SpineSprite"):
		push_error("Tortuga portrait requires the spine-godot extension")
		return
	_spine = ClassDB.instantiate("SpineSprite") as Node2D
	_spine.name = "Spine"
	_spine.set("skeleton_data_res", load(SKELETON_PATH))
	add_child(_spine)
	_measure_body_bounds()
	_spine.animation_completed.connect(_on_animation_completed)
	resized.connect(_fit_portrait)
	visibility_changed.connect(_update_playback)
	_fit_portrait()
	_update_playback()


func _draw() -> void:
	if size.y <= 0.0:
		return
	# Follow the oval avatar frame instead of cutting the anvil off at a square edge.
	draw_set_transform(size * 0.5, 0.0, Vector2(size.x / size.y, 1.0))
	draw_circle(Vector2.ZERO, size.y * 0.5, Color.WHITE, true, -1.0, true)


func _fit_portrait() -> void:
	queue_redraw()
	if not is_instance_valid(_spine) or _bounds.size.x <= 0.0 or _bounds.size.y <= 0.0:
		return
	var fit_scale := minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * PORTRAIT_MARGIN
	_spine.scale = Vector2.ONE * fit_scale
	_spine.position = size * 0.5 - _bounds.get_center() * fit_scale


func _update_playback() -> void:
	if is_instance_valid(_spine):
		_spine.process_mode = (
			Node.PROCESS_MODE_ALWAYS if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED
		)


## Starts one hammer cycle. Payment and result presentation belong to the panel afterwards.
func play_forge() -> bool:
	if _working or not is_instance_valid(_spine):
		return false
	_request_version += 1
	_working = true
	var entry = _play_clip(PREPARE_CLIP, false)
	if entry == null:
		_working = false
		return false
	# Native queuing preserves the authored timing and mixes without a deferred-frame gap.
	var state = _spine.get_animation_state()
	for clip in [FORGE_CLIP, RETURN_CLIP, PORTRAIT_CLIP]:
		var queued = state.add_animation(clip, 0.0, clip == PORTRAIT_CLIP, 0)
		queued.set_mix_duration(mix_seconds)
	return true


func cancel_forge() -> void:
	_request_version += 1
	_working = false
	if is_instance_valid(_spine):
		_play_clip(PORTRAIT_CLIP, true)


func _play_clip(clip: String, loop: bool) -> RefCounted:
	var entry = _spine.get_animation_state().set_animation(clip, loop, 0)
	if entry == null:
		push_error("TortugaPortrait: missing animation %s" % clip)
	else:
		entry.set_mix_duration(mix_seconds)
	return entry


func _on_animation_completed(_sprite: Node, _state: RefCounted, entry: RefCounted) -> void:
	if _working:
		_advance_forge.call_deferred(entry.get_animation().get_name(), _request_version)


func _advance_forge(clip: String, request_version: int) -> void:
	if not _working or request_version != _request_version:
		return
	if clip == FORGE_CLIP:
		_working = false
		# The queued return continues while the panel presents the transaction result.
		forge_finished.emit()


func _measure_body_bounds() -> void:
	# Fit one reference pose of the body, keeping its scale and anchor identical in every clip.
	var entry = _play_clip(PORTRAIT_CLIP, true)
	if entry == null:
		return
	entry.set_mix_duration(0.0)
	var skeleton = _spine.get_skeleton()
	_spine.get_animation_state().apply(skeleton)
	skeleton.update_world_transform(SPINE_PHYSICS_NONE)
	var attachments: Dictionary = {}
	for slot_name in FRAMING_EXCLUDED_SLOTS:
		var pose = skeleton.find_slot(slot_name).get_pose()
		attachments[slot_name] = pose.get_attachment()
		pose.set_attachment(null)
	skeleton.update_world_transform(SPINE_PHYSICS_NONE)
	_bounds = skeleton.get_bounds()
	for slot_name in attachments:
		skeleton.find_slot(slot_name).get_pose().set_attachment(attachments[slot_name])
	skeleton.update_world_transform(SPINE_PHYSICS_NONE)
