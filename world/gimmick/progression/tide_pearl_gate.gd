class_name TidePearlGate
extends ExitSeal
## The Pearl Gate: a shrine beside a sealed exit with one socket per pearl. On Foxy's first
## visit a cutscene takes over so the shrine cannot be walked past: the camera finds it, Foxy
## walks up, reads the carving, and the quest for the pearls begins. From then on its prompt
## shows how many pearls Foxy carries; with enough of them, interacting sets the pearls into
## the sockets one by one, takes them from the inventory and opens the exit for good.

## Set once Foxy has examined the shrine; the pearl objective and its rumors wait for it.
const TEXT := preload("res://ui/localization/game_text.gd")
const SEEN_FLAG := &"coral_valley_pearl_gate_seen"
## Pico's first talk by the shrine sends Foxy to rest at the campfire. Once she has read the
## carving, the pearls cannot be set until that rest and Pico's talk after it are done.
const PICO_TALK_FLAG := &"pico_p06a_heard"
const REST_DONE_FLAG := &"pico_p06_heard"
const CUTSCENE_STAGE := preload("res://world/biomes/coral_valley/boss_arena/boss_cutscene_stage.gd")
const INSPECT_DIRECTORY := "res://dialog/world/tide_gate/"
const INSPECT_TIMELINE := "tide_gate_inspect.dtl"
const INSPECT_PROMPT := "Inspect"
const INSPECT_CAMERA_SECONDS := 1.0
const RELEASE_CAMERA_SECONDS := 0.7
## Where the close-up centres, from the shrine (0) to Foxy (1).
const INSPECT_FOXY_BIAS := 0.35
const SOCKET_POP_SCALE := 1.6
const REFUSE_SHAKE_PIXELS := 2.0
const REFUSE_SHAKE_SECONDS := 0.15
const OPEN_SHAKE_PIXELS := 6.0
const OPEN_SHAKE_SECONDS := 0.4
## Free control after arriving, so Foxy is seen in the room before the cutscene takes her.
const ARRIVAL_SETTLE_SECONDS := 0.6
const REVEAL_CAMERA_SECONDS := 1.4
const REVEAL_HOLD_SECONDS := 0.5
const REVEAL_FOV_SCALE := 0.86
const CUT_FADE_SECONDS := 0.25
const CUT_FADE_LAYER := 11
const WALK_TIMEOUT_SECONDS := 3.0

@export var pearl_item: BaseItem
@export_range(1, 9, 1) var pearls_required: int = 5
@export var interaction: NpcInteractionArea
## One node per pearl; each is hidden until its pearl is set.
@export var socket_pearls: Array[Node3D] = []
@export_range(0.05, 2.0, 0.05, "suffix:s") var socket_fill_seconds: float = 0.4
## Field of view of the first close look, as a share of the usual one.
@export_range(0.4, 1.0, 0.01) var inspect_fov_scale: float = 0.72
## Where the first-visit walk ends, in world metres from the shrine.
@export var approach_end_offset := Vector3(-0.9, 0.0, 3.2)
## Where that walk starts when Foxy arrived farther away: the screen blinks and she is there,
## so no entrance needs a path around the room's props.
@export var approach_start_offset := Vector3(-4.8, 0.0, 5.4)

var _placing: bool = false
var _inspecting: bool = false
var _stage: CUTSCENE_STAGE
var _settled_seconds: float = 0.0


func _ready() -> void:
	set_physics_process(false)
	super()
	if pearl_item == null or interaction == null or socket_pearls.size() != pearls_required:
		push_error("TidePearlGate: assign the pearl item, interaction and one socket per pearl.")
		return
	var open_now := is_open()
	for socket in socket_pearls:
		socket.visible = open_now
	interaction.set_interaction_enabled(not open_now and not _must_rest_first())
	interaction.body_entered.connect(_on_body_entered)
	interaction.interaction_requested.connect(_on_interaction_requested)
	get_node("/root/GameManager").story_flag_set.connect(_on_story_flag_set)
	if not open_now:
		# The stage warms the dialogue box as it enters the tree, during the room load.
		_ensure_stage()
	if not open_now and not is_examined():
		interaction.set_prompt_text(TEXT.text(INSPECT_PROMPT))
		set_physics_process(true)


func _physics_process(delta: float) -> void:
	if is_examined() or is_open():
		set_physics_process(false)
		return
	var player := get_node("/root/GameManager").player as Player
	if _inspecting or not _can_take_over(player):
		_settled_seconds = 0.0
		return
	_settled_seconds += delta
	if _settled_seconds >= ARRIVAL_SETTLE_SECONDS:
		set_physics_process(false)
		_approach(player)


func is_examined() -> bool:
	return get_node("/root/GameManager").has_story_flag(SEEN_FLAG)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_refresh_prompt(body as Player)


func _refresh_prompt(player: Player) -> void:
	if not is_examined():
		interaction.set_prompt_text(TEXT.text(INSPECT_PROMPT))
		return
	var carried := mini(_count_pearls(player), pearls_required)
	if carried >= pearls_required:
		interaction.set_prompt_text(TEXT.text("GAME_TEXT_0608"))
	else:
		interaction.set_prompt_text(TEXT.text("GAME_TEXT_0838") % [carried, pearls_required])


func _on_story_flag_set(flag: StringName) -> void:
	var player := get_node("/root/GameManager").player as Player
	if flag == REST_DONE_FLAG and not is_open():
		interaction.set_interaction_enabled(true)
		if is_instance_valid(player):
			_refresh_prompt(player)


func _on_interaction_requested(player: Player) -> void:
	if _placing or _inspecting or is_open():
		return
	if not is_examined():
		_inspect(player)
		return
	if _must_rest_first() or _count_pearls(player) < pearls_required:
		get_node("/root/ScreenShakeController").request(REFUSE_SHAKE_PIXELS, REFUSE_SHAKE_SECONDS)
		_refresh_prompt(player)
		return
	var inventory := player.get_node("Inventory") as Inventory
	if inventory.remove_item(StringName(pearl_item.item_id), pearls_required) < pearls_required:
		return
	_placing = true
	interaction.set_interaction_enabled(false)
	_place_pearls()


func _place_pearls() -> void:
	var tween := create_tween()
	for socket in socket_pearls:
		var rest_scale := socket.scale
		tween.tween_callback(socket.show)
		tween.tween_property(
			socket, "scale", rest_scale * SOCKET_POP_SCALE, socket_fill_seconds * 0.4
		)
		tween.tween_property(socket, "scale", rest_scale, socket_fill_seconds * 0.6)
	tween.tween_callback(
		get_node("/root/ScreenShakeController").request.bind(OPEN_SHAKE_PIXELS, OPEN_SHAKE_SECONDS)
	)
	tween.tween_callback(open)


# Waits out the arrival fade, menus, void falls and any dialogue already on screen.
func _can_take_over(player: Player) -> bool:
	if not is_instance_valid(player) or not room.is_ancestor_of(player):
		return false
	if player.dead or player.is_gameplay_input_blocked() or not player.is_on_floor():
		return false
	var session := get_node("/root/GameManager")
	if session.state != session.State.PLAYING:
		return false
	var dialogic := get_node_or_null("/root/Dialogic")
	return dialogic == null or dialogic.get("current_timeline") == null


func _approach(player: Player) -> void:
	_begin_look(player)
	var focus := Vector3(global_position.x, player.global_position.y, global_position.z)
	_stage.frame_camera(focus, REVEAL_FOV_SCALE, REVEAL_CAMERA_SECONDS)
	var reveal := create_tween()
	reveal.tween_interval(REVEAL_CAMERA_SECONDS + REVEAL_HOLD_SECONDS)
	reveal.tween_callback(_walk_up.bind(player))


func _walk_up(player: Player) -> void:
	var end_point := _approach_point(player, approach_end_offset)
	var start_point := _approach_point(player, approach_start_offset)
	var walk_length := start_point.distance_to(end_point)
	if player.global_position.distance_to(end_point) <= walk_length:
		_start_walk(end_point, player)
		return
	var layer := CanvasLayer.new()
	layer.layer = CUT_FADE_LAYER
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(Color.BLACK, 0.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var cut := create_tween()
	cut.tween_property(shade, "color:a", 1.0, CUT_FADE_SECONDS)
	cut.tween_callback(_place_for_walk.bind(player, start_point))
	cut.tween_property(shade, "color:a", 0.0, CUT_FADE_SECONDS)
	cut.tween_callback(layer.queue_free)
	cut.tween_callback(_start_walk.bind(end_point, player))


func _approach_point(player: Player, offset: Vector3) -> Vector3:
	var point := global_position + offset
	point.y = player.global_position.y
	return point


func _place_for_walk(player: Player, point: Vector3) -> void:
	player.global_position = point
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _start_walk(point: Vector3, player: Player) -> void:
	_stage.walk_finished.connect(_read_carving.bind(player), CONNECT_ONE_SHOT)
	_stage.walk_player_to(point, WALK_TIMEOUT_SECONDS)


func _inspect(player: Player) -> void:
	_begin_look(player)
	_read_carving(player)


func _begin_look(player: Player) -> void:
	_inspecting = true
	interaction.set_interaction_enabled(false)
	_ensure_stage()
	_stage.begin(player)


func _ensure_stage() -> void:
	if _stage == null:
		_stage = CUTSCENE_STAGE.new()
		add_child(_stage)


func _read_carving(player: Player) -> void:
	var shot := global_position.lerp(player.global_position, INSPECT_FOXY_BIAS)
	shot.y = player.global_position.y
	_stage.frame_camera(shot, inspect_fov_scale, INSPECT_CAMERA_SECONDS)
	_stage.dialogue_finished.connect(_finish_inspect.bind(player), CONNECT_ONE_SHOT)
	# Without a dialogue (another one running) the look still counts.
	if not _stage.play_dialogue(INSPECT_DIRECTORY + INSPECT_TIMELINE):
		_stage.dialogue_finished.disconnect(_finish_inspect)
		_finish_inspect(player)


func _finish_inspect(player: Player) -> void:
	_inspecting = false
	_stage.finish(RELEASE_CAMERA_SECONDS)
	var session := get_node("/root/GameManager")
	session.set_story_flag(SEEN_FLAG)
	session.story_quests.refresh()
	interaction.set_interaction_enabled(not _must_rest_first())
	_refresh_prompt(player)


## Foxy has read the carving but Pico has not yet talked to her after her rest at the campfire:
## until then the pillar does nothing, not even show a prompt.
func _must_rest_first() -> bool:
	return is_examined() and not get_node("/root/GameManager").has_story_flag(REST_DONE_FLAG)


func _count_pearls(player: Player) -> int:
	var inventory := player.get_node_or_null("Inventory") as Inventory
	return inventory.count_item(StringName(pearl_item.item_id)) if inventory != null else 0
