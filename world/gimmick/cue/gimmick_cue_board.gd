class_name GimmickCueBoard
extends CanvasLayer
## Draws the card of the GimmickCue closest to Foxy, in the same paper and key style as the
## talk prompt of an NPC, and animates every cue ring. The first cue of a room creates it.

const BOARD_META := &"gimmick_cue_board"
const PROMPT_SCENE := preload("res://gameplay/npcs/base/interaction_prompt.tscn")
const INPUT_ICONS := preload("res://ui/shared/input_icons.gd")
const ACTIONS := {
	GimmickCue.Press.ATTACK: &"normal_attack",
	GimmickCue.Press.INTERACT: &"interact",
}
const PLAYER_GROUP := &"player"
const CANVAS_LAYER := 1
const GAP_PIXELS := 8.0
const MARGIN_PIXELS := 12.0
const ICON_HEIGHT_PIXELS := 32.0
const FADE_PER_SECOND := 7.0
## The shown card keeps its place until another gimmick is clearly closer.
const SWITCH_MARGIN_METERS := 0.5
const ANNOUNCE_SECONDS := 2.6
## The space Foxy takes up on screen. The card rises above it instead of covering her face.
const FOXY_HEIGHT_METERS := 2.1
const FOXY_HALF_WIDTH_METERS := 0.7
const LIFT_PIXELS_PER_SECOND := 900.0

var _card: PanelContainer
var _text: Label
var _keycap: PanelContainer
var _key_label: Label
var _key_icon: TextureRect
var _shown: GimmickCue
var _shown_key := -1
var _announcer: GimmickCue
var _announced := ""
var _announce_left := 0.0
var _clock := 0.0
var _lift := 0.0


## The board of the room `node` stands in, created on first use.
static func ensure_for(node: Node) -> GimmickCueBoard:
	var room := node
	while not room is BaseRoom and room.get_parent() != node.get_tree().root:
		room = room.get_parent()
	if room.has_meta(BOARD_META):
		return room.get_meta(BOARD_META) as GimmickCueBoard
	var board := GimmickCueBoard.new()
	board.name = "GimmickCueBoard"
	room.set_meta(BOARD_META, board)
	# The room may still be adding its own children.
	room.add_child.call_deferred(board)
	return board


func _init() -> void:
	layer = CANVAS_LAYER


func _ready() -> void:
	_card = PROMPT_SCENE.instantiate() as PanelContainer
	add_child(_card)
	(_card.get_node("Copy/Name") as Label).hide()
	_text = _card.get_node("Copy/Action/Text") as Label
	_keycap = _card.get_node("Copy/Action/Keycap") as PanelContainer
	_key_label = _card.get_node("Copy/Action/Keycap/Key") as Label
	_key_icon = _card.get_node("Copy/Action/KeyIcon") as TextureRect
	_card.modulate.a = 0.0
	get_node("/root/GameSettings").bindings_changed.connect(func() -> void: _shown_key = -1)


func _process(delta: float) -> void:
	_clock += delta
	_announce_left = maxf(_announce_left - delta, 0.0)
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	var closest := _update_rings(player)
	if _announce_left > 0.0 and is_instance_valid(_announcer):
		_present(_announcer, _announced, GimmickCue.Press.NONE, delta)
	elif closest != null and (closest.shows_while_busy or not _is_busy(player)):
		_present(closest, closest.card_text(), closest.key, delta)
	else:
		_fade(0.0, delta)


func _notification(what: int) -> void:
	# A reward shot pauses the game: no card may hang over it.
	if what == NOTIFICATION_PAUSED and _card != null:
		_card.modulate.a = 0.0


## Shows `text_key` at `cue` for a moment, before any other card.
func announce(cue: GimmickCue, text_key: String, arguments: Array) -> void:
	_announcer = cue
	_announced = tr(text_key) % arguments if not arguments.is_empty() else tr(text_key)
	_announce_left = ANNOUNCE_SECONDS


## Animates every ring and returns the cue whose card should show, if any.
func _update_rings(player: Player) -> GimmickCue:
	var closest: GimmickCue = null
	var closest_meters := INF
	for node: Node in get_tree().get_nodes_in_group(GimmickCue.GROUP):
		var cue := node as GimmickCue
		var meters := INF
		if player != null:
			var offset := player.global_position - cue.global_position
			meters = Vector2(offset.x, offset.z).length()
		cue.animate(_clock, meters)
		if cue.aim != GimmickCue.Aim.NONE:
			var in_reach := meters <= cue.card_range_meters and not player.dead
			cue.point_arrow(player.build_attack_context().direction if in_reach else Vector3.ZERO)
		if meters > cue.card_range_meters or not cue.has_card():
			continue
		var weight := meters - (SWITCH_MARGIN_METERS if cue == _shown else 0.0)
		if weight < closest_meters:
			closest = cue
			closest_meters = weight
	return closest


## A conversation, a cutscene or a "talk" prompt already on screen comes first.
func _is_busy(player: Player) -> bool:
	if player.dead or player.blocked:
		return true
	for node: Node in get_tree().get_nodes_in_group(NpcInteractionArea.CURSOR_GROUP):
		if node.has_method("is_cursor_interaction_available") and node.call(
			"is_cursor_interaction_available"
		):
			return true
	return false


func _present(cue: GimmickCue, text: String, key: GimmickCue.Press, delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var anchor := cue.card_anchor()
	if camera == null or camera.is_position_behind(anchor):
		_fade(0.0, delta)
		return
	var is_new := cue != _shown
	if is_new:
		_card.modulate.a = 0.0
		_shown = cue
	if _text.text != text or _shown_key != key:
		_text.text = text
		_show_key(key)
	var screen_size := get_viewport().get_visible_rect().size
	var at := camera.unproject_position(anchor)
	var edge := Vector2.ONE * MARGIN_PIXELS
	var top_left := at - Vector2(_card.size.x * 0.5, _card.size.y + GAP_PIXELS)
	var lift := _lift_over_foxy(camera, Rect2(top_left, _card.size))
	_lift = lift if is_new else move_toward(_lift, lift, LIFT_PIXELS_PER_SECOND * delta)
	top_left.y -= _lift
	_card.position = top_left.clamp(edge, (screen_size - _card.size - edge).max(edge)).round()
	_fade(1.0, delta)


## How far up `card` has to move so Foxy, standing behind the gimmick, stays in view.
func _lift_over_foxy(camera: Camera3D, card: Rect2) -> float:
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as Player
	if player == null:
		return 0.0
	var feet := camera.unproject_position(player.global_position)
	var head := camera.unproject_position(player.global_position + Vector3.UP * FOXY_HEIGHT_METERS)
	var half_width := (feet.y - head.y) * FOXY_HALF_WIDTH_METERS / FOXY_HEIGHT_METERS
	var foxy := Rect2(head.x - half_width, head.y, half_width * 2.0, feet.y - head.y)
	if not card.grow(GAP_PIXELS).intersects(foxy):
		return 0.0
	return maxf(card.end.y + GAP_PIXELS - foxy.position.y, 0.0)


func _fade(target: float, delta: float) -> void:
	_card.modulate.a = move_toward(_card.modulate.a, target, FADE_PER_SECOND * delta)
	_card.visible = _card.modulate.a > 0.0
	if not _card.visible:
		_shown = null


func _show_key(key: GimmickCue.Press) -> void:
	_shown_key = key
	_key_icon.hide()
	_keycap.hide()
	if ACTIONS.has(key):
		var label := InventoryMenuFormat.action_key(ACTIONS[key])
		var icon := INPUT_ICONS.binding_image(label)
		_key_icon.visible = icon != null
		_keycap.visible = icon == null
		_key_label.text = label
		if icon != null:
			_key_icon.texture = icon
			_key_icon.custom_minimum_size = Vector2(
				ICON_HEIGHT_PIXELS * icon.get_width() / icon.get_height(), ICON_HEIGHT_PIXELS
			)
	_card.reset_size()
