class_name MistLotus
extends Node3D
## The mist lotus Madame Croak asks for, on the water of Misty room 16. It is a bud until the
## fountain puzzle is solved. Once she has asked for it Foxy can pick it, and Pico flies it back
## to her (PicoMistyEncounter).

const UI_SOUNDS := preload("res://ui/shared/ui_sounds.gd")
const SOUND_VOLUME_DB := -8.0
const BLOOM_SECONDS := 0.8
const BUD_SCALE := 0.6

@export var solved_flag: StringName
@export var bud_region: Rect2
@export var bloom_region: Rect2

@onready var _session: Node = get_node("/root/GameManager")
@onready var _flower := $Flower as Sprite3D
@onready var _glow := $Flower/Glow as Sprite3D
@onready var _interaction := $InteractionArea as NpcInteractionArea


func _ready() -> void:
	var is_solved: bool = _session.has_story_flag(solved_flag)
	_flower.region_rect = bloom_region if is_solved else bud_region
	_interaction.interaction_requested.connect(_on_interaction_requested)
	_session.story_flag_set.connect(_on_story_flag_set)
	_refresh()


func _on_story_flag_set(flag: StringName) -> void:
	if flag == solved_flag:
		_flower.region_rect = bloom_region
		var size := _flower.scale
		_flower.scale = size * BUD_SCALE
		create_tween().tween_property(_flower, "scale", size, BLOOM_SECONDS).set_trans(
			Tween.TRANS_BACK
		)
	_refresh()


func _refresh() -> void:
	var is_picked: bool = _session.has_story_flag(CroakOrder.LOTUS_PICKED_FLAG)
	var can_pick: bool = (
		not is_picked
		and _session.has_story_flag(solved_flag)
		and _session.has_story_flag(CroakOrder.LOTUS_ASKED_FLAG)
	)
	_flower.visible = not is_picked
	_glow.visible = can_pick
	_interaction.set_interaction_enabled(can_pick)


func _on_interaction_requested(_player: Player) -> void:
	get_node("/root/AudioManager").play_ui(UI_SOUNDS.CHARM_REVEAL, SOUND_VOLUME_DB)
	_session.set_story_flag(CroakOrder.LOTUS_PICKED_FLAG)
