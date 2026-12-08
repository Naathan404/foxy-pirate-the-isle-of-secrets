class_name SkullCrackerMark
extends Panel
## Holds one enemy's hit count and projects it beside that enemy in screen space.

const TEXT := preload("res://ui/localization/game_text.gd")
const PROGRESS_TEXT := "CHARM_SKULL_CRACKER_PROGRESS"
const MARK_OFFSET_PIXELS := Vector2(32.0, -44.0)
const MIN_ANCHOR_HEIGHT_METERS := 1.5
const HIT_POP_SCALE := Vector2(1.15, 1.15)
const HIT_POP_SECONDS := 0.18

var _enemy: EnemyBase
var _source: Node
var _hit_threshold: int
var _stack_timeout_seconds: float
var _hits := 0
var _hit_tween: Tween

@onready var _count: Label = $Count
@onready var _expiry: Timer = $Expiry


func _ready() -> void:
	_enemy.damage_received.connect(_on_damage_received)
	_enemy.died.connect(clear)
	_expiry.timeout.connect(clear)
	pivot_offset = size * 0.5


func _process(_delta: float) -> void:
	_update_screen_position()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_count()


func configure(enemy: EnemyBase, source: Node, hit_threshold: int, timeout_seconds: float) -> void:
	_enemy = enemy
	_source = source
	_hit_threshold = hit_threshold
	_stack_timeout_seconds = timeout_seconds


## Returns true when the hit consumes the mark and triggers the stun.
func record_hit() -> bool:
	_hits += 1
	if _hits >= _hit_threshold:
		clear()
		return true
	_expiry.start(_stack_timeout_seconds)
	_update_count()
	_update_screen_position()
	if _hit_tween != null:
		_hit_tween.kill()
	scale = HIT_POP_SCALE
	_hit_tween = create_tween().set_ignore_time_scale(true)
	(
		_hit_tween
		. tween_property(self, "scale", Vector2.ONE, HIT_POP_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	return false


func clear() -> void:
	hide()
	set_process(false)
	queue_free()


func _on_damage_received(damage: DamageContext) -> void:
	if damage.source == _source and not is_queued_for_deletion():
		_expiry.start(_stack_timeout_seconds)


func _update_count() -> void:
	_count.text = TEXT.text(PROGRESS_TEXT) % [_hits, _hit_threshold]


func _update_screen_position() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _enemy.is_visible_in_tree():
		hide()
		return
	var anchor := _enemy.global_position
	anchor.y += MIN_ANCHOR_HEIGHT_METERS
	if is_instance_valid(_enemy.visual):
		var top := _enemy.visual.get_top_y()
		if is_finite(top):
			anchor.y = maxf(anchor.y, top)
	if camera.is_position_behind(anchor):
		hide()
		return
	position = camera.unproject_position(anchor) + MARK_OFFSET_PIXELS
	visible = get_viewport_rect().intersects(Rect2(position, size))
