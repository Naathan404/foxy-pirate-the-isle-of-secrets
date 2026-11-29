extends Node3D

const BROKEN_TILT_RADIANS := -0.24

@onready var _interaction: NpcInteractionArea = $InteractionArea
@onready var _menu: QuestBoardMenu = $Menu
@onready var _board_art: Sprite3D = $BoardArt
@onready var _first_notice: Sprite3D = $BoardArt/FirstNotice
@onready var _second_notice: Sprite3D = $BoardArt/SecondNotice
@onready var _progress: QuestBoardProgress = get_node("/root/GameManager").quest_board


func _ready() -> void:
	_interaction.interaction_requested.connect(_inspect)
	_progress.board_changed.connect(_refresh)
	_menu.closed.connect(_interaction.set_interaction_enabled.bind(true))
	_refresh()


func _inspect(player: Player) -> void:
	if player.dead or player.is_gameplay_input_blocked() or player.is_charm_casting():
		return
	var manager := get_node("/root/GameManager")
	_menu.open(_progress, manager.gold_wallet, manager.inventory)
	if _menu.visible:
		_interaction.set_interaction_enabled(false)


func _refresh() -> void:
	var repaired := _progress.is_repaired()
	_board_art.rotation.z = 0.0 if repaired else BROKEN_TILT_RADIANS
	_first_notice.visible = repaired
	_second_notice.visible = repaired and _progress.active == null
	var prompt := "Quest board" if repaired else "Repair quest board"
	_interaction.set_prompt_text("Claim quest reward" if _progress.is_complete() else prompt)
