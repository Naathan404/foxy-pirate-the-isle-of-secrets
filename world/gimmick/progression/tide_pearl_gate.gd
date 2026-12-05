class_name TidePearlGate
extends ExitSeal
## The Pearl Gate: a shrine beside a sealed exit with one socket per pearl. The first
## interaction is a close look: the camera leans in, Foxy reads the carving, and the quest for
## the pearls begins. From then on its prompt shows how many pearls Foxy carries; with enough
## of them, interacting sets the pearls into the sockets one by one, takes them from the
## inventory and opens the exit for good.

## Set once Foxy has examined the shrine; the pearl objective and its rumors wait for it.
const SEEN_FLAG := &"coral_valley_pearl_gate_seen"
const CUTSCENE_STAGE := preload(
	"res://world/biomes/coral_valley/boss_arena/boss_cutscene_stage.gd"
)
const INSPECT_DIRECTORY := "res://dialog/world/tide_gate/"
const INSPECT_TIMELINE := "tide_gate_inspect.dtl"
const INSPECT_TIMELINE_WITH_PEARLS := "tide_gate_inspect_with_pearls.dtl"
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

@export var pearl_item: BaseItem
@export_range(1, 9, 1) var pearls_required: int = 5
@export var interaction: NpcInteractionArea
## One node per pearl; each is hidden until its pearl is set.
@export var socket_pearls: Array[Node3D] = []
@export_range(0.05, 2.0, 0.05, "suffix:s") var socket_fill_seconds: float = 0.4
## Field of view of the first close look, as a share of the usual one.
@export_range(0.4, 1.0, 0.01) var inspect_fov_scale: float = 0.72

var _placing: bool = false
var _inspecting: bool = false
var _stage: CUTSCENE_STAGE


func _ready() -> void:
	super()
	if pearl_item == null or interaction == null or socket_pearls.size() != pearls_required:
		push_error("TidePearlGate: assign the pearl item, interaction and one socket per pearl.")
		return
	var open_now := is_open()
	for socket in socket_pearls:
		socket.visible = open_now
	interaction.set_interaction_enabled(not open_now)
	interaction.body_entered.connect(_on_body_entered)
	interaction.interaction_requested.connect(_on_interaction_requested)
	if not open_now and not is_examined():
		interaction.set_prompt_text(INSPECT_PROMPT)


func is_examined() -> bool:
	return get_node("/root/GameManager").has_story_flag(SEEN_FLAG)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_refresh_prompt(body as Player)


func _refresh_prompt(player: Player) -> void:
	if not is_examined():
		interaction.set_prompt_text(INSPECT_PROMPT)
		return
	var carried := mini(_count_pearls(player), pearls_required)
	if carried >= pearls_required:
		interaction.set_prompt_text("Place the Tide Pearls")
	else:
		interaction.set_prompt_text("Tide Pearls %d/%d" % [carried, pearls_required])


func _on_interaction_requested(player: Player) -> void:
	if _placing or _inspecting or is_open():
		return
	if not is_examined():
		_inspect(player)
		return
	if _count_pearls(player) < pearls_required:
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


func _inspect(player: Player) -> void:
	_inspecting = true
	interaction.set_interaction_enabled(false)
	if _stage == null:
		_stage = CUTSCENE_STAGE.new()
		add_child(_stage)
	_stage.begin(player)
	var shot := global_position.lerp(player.global_position, INSPECT_FOXY_BIAS)
	shot.y = player.global_position.y
	_stage.frame_camera(shot, inspect_fov_scale, INSPECT_CAMERA_SECONDS)
	var timeline := INSPECT_TIMELINE
	if _count_pearls(player) > 0:
		timeline = INSPECT_TIMELINE_WITH_PEARLS
	_stage.dialogue_finished.connect(_finish_inspect.bind(player), CONNECT_ONE_SHOT)
	# Without a dialogue (another one running) the look still counts.
	if not _stage.play_dialogue(INSPECT_DIRECTORY + timeline):
		_stage.dialogue_finished.disconnect(_finish_inspect)
		_finish_inspect(player)


func _finish_inspect(player: Player) -> void:
	_inspecting = false
	_stage.finish(RELEASE_CAMERA_SECONDS)
	var session := get_node("/root/GameManager")
	session.set_story_flag(SEEN_FLAG)
	session.story_quests.refresh()
	interaction.set_interaction_enabled(true)
	_refresh_prompt(player)


func _count_pearls(player: Player) -> int:
	var inventory := player.get_node_or_null("Inventory") as Inventory
	return inventory.count_item(StringName(pearl_item.item_id)) if inventory != null else 0
