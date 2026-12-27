class_name LostStrawHat
extends Node3D
## Misty room 15: a scarecrow that stands far from any field, its hat on the ground beside it.
## Nothing happens until Foxy picks the hat up; then the scarecrow comes after her.

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const SOUND_VOLUME_DB := -8.0

@export_range(0.0, 5.0, 0.1, "suffix:s") var wake_seconds: float = 1.2

@onready var _session: Node = get_node("/root/GameManager")
@onready var _scarecrow := $Scarecrow as HatScarecrow
@onready var _hat := $Hat as Node3D
@onready var _interaction := $Hat/InteractionArea as NpcInteractionArea
@onready var _cue := $Hat/Cue as GimmickCue
@onready var _worn_hat := $WornHat as WornStrawHat


func _ready() -> void:
	StrawHatErrand.is_carried = false
	if _session.has_story_flag(StrawHatErrand.HUNG_FLAG):
		queue_free()
		return
	_interaction.interaction_requested.connect(_on_interaction_requested)


func _on_interaction_requested(_player: Player) -> void:
	_interaction.set_interaction_enabled(false)
	StrawHatErrand.is_carried = true
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_REVEAL, SOUND_VOLUME_DB)
	_cue.finish()
	_cue.announce("MISTY_HAT_WARNING")
	($Hat/Art as Node3D).hide()
	_worn_hat.put_on()
	_scarecrow.wake(wake_seconds)
