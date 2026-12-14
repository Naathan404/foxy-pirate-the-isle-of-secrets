extends Sprite3D
## Marks the enemy a BOUNTY step asks for: a sign over its head and a tougher body.

const ICON := preload("res://assets/ui/quests/quest_icon/quest_main.png")
const HEALTH_SOURCE := &"quest_bounty"
## Extra health as a multiple of the enemy's own.
const EXTRA_HEALTH_SHARE := 2.0
const ICON_HEIGHT_METERS := 1.8
const TINT := Color(1.0, 0.36, 0.3)
const LIFT_METERS := 0.9
const BOB_METERS := 0.12
const BOB_SECONDS := 0.7
const RENDER_PRIORITY := 100

var _step: BoardQuestStep


## Marks the first enemy in `room` that the current step asks for, if it asks for one here.
static func place(room: BaseRoom, board: QuestBoardProgress) -> void:
	var step := board.get_current_step()
	if step == null or step.kind != BoardQuestStep.Kind.BOUNTY or step.room != room.scene_file_path:
		return
	for node: Node in room.find_children("*", "", true, false):
		var enemy := node as EnemyBase
		if (
			enemy != null
			and not enemy.is_queued_for_deletion()
			and step.matches_enemy(enemy.journal_entry)
		):
			var script := load("res://gameplay/quests/bounty_mark.gd") as GDScript
			var mark := script.new() as Sprite3D
			mark._step = step
			enemy.add_child(mark)
			return


func _ready() -> void:
	var enemy := get_parent() as EnemyBase
	var bonus := enemy.hp.get_max_hp() * EXTRA_HEALTH_SHARE
	enemy.hp.set_max_hp_modifier(HEALTH_SOURCE, bonus)
	enemy.hp.set_current_hp(enemy.hp.get_max_hp())
	enemy.died.connect(_on_enemy_died)

	texture = ICON
	pixel_size = ICON_HEIGHT_METERS / ICON.get_height()
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	shaded = false
	modulate = TINT
	render_priority = RENDER_PRIORITY
	position.y = enemy.damage_popup_min_height + LIFT_METERS
	add_to_group(CinematicUiHider.WORLD_UI_GROUP)
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(self, "position:y", position.y + BOB_METERS, BOB_SECONDS)
	bob.tween_property(self, "position:y", position.y, BOB_SECONDS)


func _on_enemy_died() -> void:
	get_node("/root/GameManager").quest_board.record_bounty(_step)
	queue_free()
