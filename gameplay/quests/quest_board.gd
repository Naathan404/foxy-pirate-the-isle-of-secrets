extends Node3D

const TEXT := preload("res://ui/localization/game_text.gd")
const ART_SHADER: Shader = preload("res://world/effects/camera_facing_art.gdshader")
const REPAIR_MARKER := preload("res://gameplay/buildings/repair_marker.gd")
const NOTICE_DEPTH_OFFSET_METERS := 0.005

@export var show_repair_marker := false

var _repairing := false
var _player: Player
var _art_center: Vector3
var _repair_marker: REPAIR_MARKER

@onready var _interaction: NpcInteractionArea = $InteractionArea
@onready var _menu: QuestBoardMenu = $Menu
@onready var _board_art: Sprite3D = $BoardArt
@onready var _active_notice: Sprite3D = $BoardArt/ActiveNotice
@onready var _progress: QuestBoardProgress = get_node("/root/GameManager").quest_board
@onready var _fx: RepairEffect = $RepairEffect


func _ready() -> void:
	_art_center = _board_art.position
	for sprite: Sprite3D in [_board_art, _active_notice]:
		var material := ShaderMaterial.new()
		material.shader = ART_SHADER
		material.set_shader_parameter("sprite_texture", sprite.texture)
		material.set_shader_parameter("sort_at_foot", true)
		if sprite != _board_art:
			material.set_shader_parameter("depth_offset_meters", NOTICE_DEPTH_OFFSET_METERS)
		sprite.material_override = material
	_interaction.interaction_requested.connect(_inspect)
	_progress.board_changed.connect(_on_board_changed)
	_menu.repair_requested.connect(_repair)
	_menu.closed.connect(_interaction.set_interaction_enabled.bind(true))
	_menu.closed.connect(_update_repair_marker)
	if show_repair_marker:
		_repair_marker = REPAIR_MARKER.new()
		_repair_marker.configure(_board_art, _interaction)
		add_child(_repair_marker)
	_refresh()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	# Rotate the posting with the board, retaining the repair animation's scale.
	_board_art.quaternion = Quaternion(
		global_basis.inverse() * camera.global_basis.orthonormalized()
	)
	_board_art.position = _board_art.basis * _art_center
	for sprite: Sprite3D in [_board_art, _active_notice]:
		var material := sprite.material_override as ShaderMaterial
		material.set_shader_parameter("foot_local", sprite.to_local(global_position))


func _inspect(player: Player) -> void:
	if player.dead or player.is_gameplay_input_blocked() or player.is_charm_casting():
		return
	_player = player
	var manager := get_node("/root/GameManager")
	_menu.open(_progress, manager.gold_wallet, manager.inventory)
	if _menu.visible:
		_interaction.hide_prompt_immediately()
		if _repair_marker != null:
			_repair_marker.set_active(false)


func _refresh() -> void:
	var repaired := _progress.is_repaired()
	_update_repair_marker()
	_board_art.frame = 1 if repaired else 0
	_active_notice.visible = repaired and _progress.active != null
	var prompt := TEXT.text("GAME_TEXT_0633") if repaired else TEXT.text("GAME_TEXT_0657")
	_interaction.set_prompt_text(TEXT.text("GAME_TEXT_0224") if _progress.is_complete() else prompt)


func _update_repair_marker() -> void:
	if _repair_marker != null:
		_repair_marker.set_active(
			not _progress.is_repaired() and not _menu.visible and not _repairing
		)


func _on_board_changed() -> void:
	if not _repairing:
		_refresh()


func _repair() -> void:
	if _repairing:
		return
	_repairing = true
	var manager := get_node("/root/GameManager")
	if _progress.repair(manager.gold_wallet, manager.inventory):
		if _repair_marker != null:
			_repair_marker.set_active(false)
		_menu.hide_for_repair()
		await _fx.play(_board_art, _refresh, TEXT.text("GAME_TEXT_0631"), _player)
		# The repaired board is shown, not its menu: the player returns to the room.
		_repairing = false
		_menu.close()
		return
	_repairing = false
	_menu.show_after_repair()
