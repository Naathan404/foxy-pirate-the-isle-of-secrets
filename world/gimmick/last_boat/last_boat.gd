class_name LastBoat
extends Node3D
## The skiff of the lost crew on the shore of Misty room 11. Looking at it brings Pico down with
## the errand (PicoMistyErrands), so it has to wait until no monster is left. Whoever Foxy has
## found waits beside it. Once all three are back and she walks up, they haul it out into the
## mist, which sets LAUNCHED_FLAG and earns the chest left on the shore.

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const SOUND_VOLUME_DB := -8.0
const GATHER_SECONDS := 0.8
const SWAP_SECONDS := 0.6
const HAUL_METERS := 8.0
const HAUL_SECONDS := 6.0
const FADE_SECONDS := 2.0

## In the order of LostCrew.Member.
@export var sailors: Array[Sprite3D] = []
@export var skiff: Sprite3D
## All three hauling the skiff, in one picture.
@export var haul: Sprite3D
@export var approach_area: Area3D

@onready var _session: Node = get_node("/root/GameManager")
@onready var _cue := $Cue as GimmickCue
@onready var _interaction := $InteractionArea as NpcInteractionArea


func _ready() -> void:
	add_to_group(LostCrew.BOAT_GROUP)
	haul.hide()
	var is_gone: bool = _session.has_story_flag(LostCrew.LAUNCHED_FLAG)
	skiff.visible = not is_gone
	for member: int in sailors.size():
		sailors[member].visible = not is_gone and LostCrew.is_found(_session, member)
	set_physics_process(not is_gone)
	_interaction.interaction_requested.connect(_on_interaction_requested)
	_interaction.set_interaction_enabled(
		(
			not is_gone
			and not LostCrew.has_all(_session)
			and not _session.has_story_flag(LostCrew.PLACE_FLAG)
		)
	)


func _physics_process(_delta: float) -> void:
	var foxy := _session.player as Player
	if _session.state != _session.State.PLAYING or not is_instance_valid(foxy):
		return
	if foxy.dead or not approach_area.overlaps_body(foxy):
		return
	if LostCrew.has_all(_session):
		set_physics_process(false)
		_launch()


func _on_interaction_requested(_interactor: Player) -> void:
	if not MistyMonsters.is_room_quiet(get_tree()):
		_cue.announce("MISTY_11_BOAT_WAIT")
		return
	_interaction.set_interaction_enabled(false)
	_session.set_story_flag(LostCrew.PLACE_FLAG)


func _launch() -> void:
	var alpha := haul.modulate.a
	haul.modulate.a = 0.0
	haul.show()
	var scene := create_tween()
	scene.tween_interval(GATHER_SECONDS)
	scene.tween_callback(_set_off)
	scene.tween_property(haul, "modulate:a", alpha, SWAP_SECONDS)
	for figure: Sprite3D in sailors + [skiff]:
		scene.parallel().tween_property(figure, "modulate:a", 0.0, SWAP_SECONDS)
	scene.tween_property(haul, "position:x", haul.position.x + HAUL_METERS, HAUL_SECONDS).set_ease(
		Tween.EASE_IN
	)
	scene.parallel().tween_property(haul, "modulate:a", 0.0, FADE_SECONDS).set_delay(
		HAUL_SECONDS - FADE_SECONDS
	)
	scene.tween_callback(haul.hide)


func _set_off() -> void:
	_session.set_story_flag(LostCrew.LAUNCHED_FLAG)
	_session.story_quests.refresh()
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_AWAKEN, SOUND_VOLUME_DB)
	_cue.announce("MISTY_CREW_LAUNCHED")
